import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/theme.dart';
import '../services/nexus_service.dart';
import '../services/speech_service.dart';
import '../widgets/wavy_border.dart';

const _floatingTabOffset = 96.0;
const _lowerZoneHeightExtra = 100.0;

enum MessageRole { user, assistant }

class Message {
  Message({required this.id, required this.role, required this.content});

  final String id;
  final MessageRole role;
  final String content;
}

Message _initialMessage(bool isWeb) => Message(
  id: '1',
  role: MessageRole.assistant,
  content: isWeb
      ? 'Hi. Hold Space to speak, then release to stop.'
      : 'Hi. Hold the button below for a moment to speak, then release to stop.',
);

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.showBackButton = false});

  final bool showBackButton;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _speech = SpeechService.instance;
  final _scrollController = ScrollController();
  final _keyboardFocusNode = FocusNode();
  late List<Message> _messages;
  bool _isSpeaking = false;
  String _liveTranscript = '';
  bool _isDark = true;
  bool _isProcessingStop = false;
  DateTime? _recordingStartTime;
  bool _isLoadingNexus = false;
  String? _threadId;

  @override
  void initState() {
    super.initState();
    _messages = [_initialMessage(kIsWeb)];
    _speech.initialize();
    _speech.initTts();
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!kIsWeb) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.space) return KeyEventResult.ignored;

    if (event is KeyDownEvent) {
      if (!_isSpeaking && !_isLoadingNexus) {
        _startRecording();
        return KeyEventResult.handled;
      }
    } else if (event is KeyUpEvent) {
      if (_isSpeaking) {
        _stopRecording();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  List<Map<String, String>> _messagesToApiFormat() {
    return _messages.map((m) {
      final role = m.role == MessageRole.user ? 'user' : 'assistant';
      return {'role': role, 'content': m.content};
    }).toList();
  }

  Future<void> _addUserAndAssistantReply(String userContent) async {
    final userId = DateTime.now().millisecondsSinceEpoch.toString();
    final assistantId = '${DateTime.now().millisecondsSinceEpoch + 1}';

    setState(() {
      _messages = [
        ..._messages,
        Message(id: userId, role: MessageRole.user, content: userContent),
      ];
      _isLoadingNexus = true;
    });
    _scrollToEnd();

    final apiMessages = _messagesToApiFormat();

    setState(() {
      _messages = [
        ..._messages,
        Message(id: assistantId, role: MessageRole.assistant, content: '...'),
      ];
    });
    _scrollToEnd();

    try {
      final nexus = NexusService.instance;
      final response = await nexus.sendMessage(
        apiMessages,
        threadId: _threadId,
      );

      if (!mounted) return;
      if (response.threadId != null && response.threadId!.isNotEmpty) {
        _threadId = response.threadId;
      }

      setState(() {
        _messages = _messages.map((m) {
          if (m.id == assistantId) {
            return Message(
              id: m.id,
              role: MessageRole.assistant,
              content: response.response.isNotEmpty
                  ? response.response
                  : "I couldn't generate a response. Please try again.",
            );
          }
          return m;
        }).toList();
        _isLoadingNexus = false;
      });
      _scrollToEnd();
      final toSpeak = response.response;
      if (toSpeak.isNotEmpty && toSpeak.length < 500) {
        _speech.speak(toSpeak);
      }
    } on NexusServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _messages = _messages.map((m) {
          if (m.id == assistantId) {
            return Message(
              id: m.id,
              role: MessageRole.assistant,
              content: e.message,
            );
          }
          return m;
        }).toList();
        _isLoadingNexus = false;
      });
      _scrollToEnd();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages = _messages.map((m) {
          if (m.id == assistantId) {
            return Message(
              id: m.id,
              role: MessageRole.assistant,
              content: 'Could not reach Nexus. Check connection.',
            );
          }
          return m;
        }).toList();
        _isLoadingNexus = false;
      });
      _scrollToEnd();
    }
  }

  Future<void> _startRecording() async {
    if (_isLoadingNexus) return;
    final granted = await _speech.initialize();
    if (!granted) {
      if (mounted) {
        _showPermissionAlert();
      }
      return;
    }

    setState(() {
      _isSpeaking = true;
      _liveTranscript = '';
      _recordingStartTime = DateTime.now();
    });

    final started = await _speech.startListening(
      onResult: (transcript) {
        if (mounted && _isSpeaking) {
          setState(() => _liveTranscript = transcript);
        }
      },
    );

    if (!started && mounted) {
      setState(() => _isSpeaking = false);
      _showErrorAlert('Could not start. Please try again.');
    }
  }

  Future<void> _stopRecording() async {
    if (_isProcessingStop) return;
    _isProcessingStop = true;

    final transcript = await _speech.stopListening();
    final holdDuration = _recordingStartTime != null
        ? DateTime.now().difference(_recordingStartTime!).inMilliseconds
        : 0;

    if (!mounted) return;
    setState(() {
      _isSpeaking = false;
      _liveTranscript = '';
      _recordingStartTime = null;
    });

    if (transcript.isNotEmpty) {
      _addUserAndAssistantReply(transcript);
    } else if (holdDuration >= 400) {
      // Only show "nothing detected" if they held long enough to speak
      _showNoSpeechDialog();
    }
    _isProcessingStop = false;
  }

  void _showPermissionAlert() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Microphone access'),
        content: const Text(
          'Allow microphone access to use voice messages.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorAlert(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Speech recognition'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showNoSpeechDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("We couldn't hear anything"),
        content: const Text(
          'No speech was detected. Would you like to try again or send anyway?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _startRecording();
            },
            child: const Text('Try again'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _addUserAndAssistantReply('(No speech detected)');
            },
            child: const Text('Send anyway'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Use dark theme by default
    final brightness = Theme.of(context).brightness;
    _isDark = brightness == Brightness.dark;

    final primaryColor = _isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final accentColor = _isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final textColor = _isDark ? AppColors.darkText : AppColors.lightText;
    final secondaryColor =
        _isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
    final hintColor = _isDark
        ? AppColors.darkTabIconDefault
        : AppColors.lightTabIconDefault;
    final backgroundColor =
        _isDark ? AppColors.darkBackground : AppColors.lightBackground;

    final size = MediaQuery.of(context).size;
    final insets = MediaQuery.of(context).padding;
    final shortestSide = size.shortestSide;
    final isSmallDevice = shortestSide < 400;
    final isLargeDevice = shortestSide > 600;

    // Responsive sizing
    final horizontalPadding = isSmallDevice ? 16.0 : (isLargeDevice ? 32.0 : 24.0);
    final messageFontSize = isSmallDevice ? 18.0 : (isLargeDevice ? 24.0 : 22.0);
    final headerFontSize = isSmallDevice ? 12.0 : 14.0;
    final hintFontSize = isSmallDevice ? 13.0 : 15.0;
    final messageSpacing = isSmallDevice ? 16.0 : 24.0;
    final listBottomPadding = insets.bottom + _floatingTabOffset;
    final lowerZoneHeight = listBottomPadding + _lowerZoneHeightExtra;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: kIsWeb,
        onKeyEvent: _handleKeyEvent,
        child: SafeArea(
          top: true,
          bottom: false,
          child: Stack(
            children: [
            // Main content
            Column(
              children: [
                // Header
                Padding(
                  padding: EdgeInsets.only(top: 12, bottom: 8, left: horizontalPadding, right: horizontalPadding),
                  child: Row(
                    children: [
                      if (widget.showBackButton)
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: primaryColor),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      if (widget.showBackButton) SizedBox(width: 8),
                      Text(
                        'Glyde by ACS',
                        style: TextStyle(
                          fontSize: headerFontSize,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w500,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),

                // Message list + live transcript
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: _isSpeaking
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    padding: EdgeInsets.only(
                      left: horizontalPadding,
                      right: horizontalPadding,
                      top: messageSpacing,
                      bottom: listBottomPadding,
                    ),
                    itemCount: _messages.length + (_liveTranscript.isNotEmpty ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index < _messages.length) {
                        return _buildMessage(
                          context,
                          _messages[index],
                          textColor,
                          secondaryColor,
                          messageFontSize,
                          messageSpacing,
                        );
                      }
                      // Live transcript bubble
                      return _buildLiveTranscript(context, secondaryColor, messageFontSize, messageSpacing);
                    },
                  ),
                ),
              ],
            ),

            // Wavy border during recording
            if (_isSpeaking)
              Positioned(
                top: 0,
                left: 0,
                child: WavyBorder(
                  primaryColor: primaryColor,
                  accentColor: accentColor,
                  width: size.width,
                  height: size.height - insets.top,
                ),
              ),

            // Hold-to-speak zone: must hold ~200ms before recording starts (filters spurious
            // touches on Surface/web). Release to stop.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: RawGestureDetector(
                gestures: <Type, GestureRecognizerFactory>{
                  LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                    () => LongPressGestureRecognizer(duration: const Duration(milliseconds: 200)),
                    (LongPressGestureRecognizer instance) {
                      instance.onLongPressStart = (_) => _startRecording();
                      instance.onLongPressEnd = (_) => _stopRecording();
                    },
                  ),
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: lowerZoneHeight,
                  color: Colors.transparent,
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Text(
                      _isSpeaking
                          ? 'Release to stop'
                          : _isLoadingNexus
                              ? 'Processing...'
                              : (kIsWeb ? 'Hold Space to speak' : 'Hold to speak'),
                      style: TextStyle(
                        fontSize: hintFontSize,
                        letterSpacing: 0.3,
                        color: hintColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessage(
    BuildContext context,
    Message msg,
    Color textColor,
    Color secondaryColor,
    double fontSize,
    double spacing,
  ) {
    final isUser = msg.role == MessageRole.user;
    final width = MediaQuery.of(context).size.width;
    final horizontalPadding = width * 0.06;
    final maxWidth = width - horizontalPadding * 2;

    final baseTextStyle = GoogleFonts.roboto(
      fontSize: fontSize,
      height: 1.45,
      wordSpacing: 4,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: spacing),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: isUser
              ? Text(
                  msg.content,
                  textAlign: TextAlign.right,
                  style: baseTextStyle.copyWith(color: secondaryColor),
                )
              : MarkdownBody(
                  data: msg.content,
                  styleSheet: MarkdownStyleSheet(
                    p: baseTextStyle.copyWith(color: textColor),
                    listBullet: baseTextStyle.copyWith(color: textColor),
                    listIndent: 24.0,
                    h1: baseTextStyle.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: fontSize * 1.25,
                    ),
                    h2: baseTextStyle.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: fontSize * 1.15,
                    ),
                    h3: baseTextStyle.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: fontSize,
                    ),
                    strong: baseTextStyle.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
                    em: baseTextStyle.copyWith(
                      color: textColor,
                      fontStyle: FontStyle.italic,
                    ),
                    blockquote: baseTextStyle.copyWith(
                      color: textColor.withValues(alpha: 0.9),
                    ),
                    blockquoteDecoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: textColor.withValues(alpha: 0.5),
                          width: 4,
                        ),
                      ),
                    ),
                    code: baseTextStyle.copyWith(
                      color: textColor,
                      fontFamily: 'monospace',
                      backgroundColor: textColor.withValues(alpha: 0.1),
                    ),
                    codeblockDecoration: BoxDecoration(
                      color: textColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  shrinkWrap: true,
                  fitContent: true,
                ),
        ),
      ),
    );
  }

  Widget _buildLiveTranscript(
    BuildContext context,
    Color secondaryColor,
    double fontSize,
    double spacing,
  ) {
    final width = MediaQuery.of(context).size.width;
    final horizontalPadding = width * 0.06;
    final maxWidth = width - horizontalPadding * 2;

    return Padding(
      padding: EdgeInsets.only(bottom: spacing),
      child: Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Text(
            _liveTranscript.isEmpty ? '...' : _liveTranscript,
            textAlign: TextAlign.right,
            style: GoogleFonts.roboto(
              fontSize: fontSize,
              height: 1.45,
              color: secondaryColor.withValues(alpha: 0.8),
              wordSpacing: 4,
            ),
          ),
        ),
      ),
    );
  }
}
