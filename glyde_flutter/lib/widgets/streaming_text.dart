import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Word-by-word streaming text animation for assistant messages (matches Expo StreamingText).
class StreamingText extends StatefulWidget {
  const StreamingText({
    super.key,
    required this.text,
    this.stream = true,
    this.style,
  });

  final String text;
  final bool stream;
  final TextStyle? style;

  @override
  State<StreamingText> createState() => _StreamingTextState();
}

class _StreamingTextState extends State<StreamingText> {
  static const int _wordDelayMin = 50;
  static const int _wordDelayMax = 140;
  static const int _pauseAfterPunct = 120;

  late List<String> _words;
  int _visibleCount = 0;
  Timer? _timer;

  int _nextDelay(String word) {
    final punct = RegExp(r'[.!?;:]$');
    if (punct.hasMatch(word.trim())) {
      return _pauseAfterPunct + (Random().nextDouble() * 60).round();
    }
    return _wordDelayMin +
        (Random().nextDouble() * (_wordDelayMax - _wordDelayMin)).round();
  }

  /// Split into words, preserving ability to rejoin with spaces.
  List<String> _splitWords(String text) {
    return text.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
  }

  @override
  void initState() {
    super.initState();
    _words = _splitWords(widget.text);
    _visibleCount = widget.stream ? 0 : _words.length;
    if (widget.stream && _words.isNotEmpty) {
      _scheduleNext();
    }
  }

  @override
  void didUpdateWidget(StreamingText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text) {
      _timer?.cancel();
      _words = _splitWords(widget.text);
      _visibleCount = widget.stream ? 0 : _words.length;
      if (widget.stream && _words.isNotEmpty) {
        _scheduleNext();
      }
    }
  }

  void _scheduleNext() {
    _timer?.cancel();
    if (_visibleCount >= _words.length) return;
    final delay = _nextDelay(_words[_visibleCount]);
    _timer = Timer(Duration(milliseconds: delay), () {
      if (!mounted) return;
      setState(() {
        _visibleCount = (_visibleCount + 1).clamp(0, _words.length);
      });
      if (_visibleCount < _words.length) {
        _scheduleNext();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Builds Text.rich with word spans and explicit WidgetSpan gaps.
  /// Uses SizedBox for spacing instead of space characters - fixes Flutter web
  /// Chrome bug where space chars in TextSpan/Text can collapse or not render.
  Widget _buildRichText(List<String> words, TextStyle style) {
    final spaceWidth = (style.fontSize ?? 16) * 0.28;
    final children = <InlineSpan>[];
    for (var i = 0; i < words.length; i++) {
      children.add(TextSpan(text: words[i], style: style));
      if (i < words.length - 1) {
        children.add(WidgetSpan(child: SizedBox(width: spaceWidth)));
      }
    }
    return Text.rich(TextSpan(style: style, children: children));
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = widget.style ?? DefaultTextStyle.of(context).style;
    final style = baseStyle.merge(
      GoogleFonts.roboto(
        fontSize: baseStyle.fontSize,
        height: baseStyle.height,
        color: baseStyle.color,
        fontWeight: baseStyle.fontWeight,
      ),
    );

    if (!widget.stream) {
      return _buildRichText(_words, style);
    }
    if (_visibleCount == 0) {
      return Text('', style: widget.style);
    }
    final visibleWords = _words.sublist(0, _visibleCount);
    return _buildRichText(visibleWords, style);
  }
}
