import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'constants/theme.dart';
import 'screens/chat_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'utils/oauth_listener_stub.dart'
    if (dart.library.html) 'utils/oauth_listener_web.dart' as oauth_listener;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env.local');
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  runApp(const GlydeApp());
}

class GlydeApp extends StatelessWidget {
  const GlydeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Glyde',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: const AuthGate(),
    );
  }
}

/// Shows login or main app based on auth state.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    AuthService.instance.init().then((_) {
      if (mounted) setState(() => _initialized = true);
    });
    // Listen for FUB OAuth callback (web postMessage)
    oauth_listener.initOAuthListener(_handleFubLogin);
    // Listen for deep link (mobile acsapp://oauth/login?token=...&account_id=...)
    _initAppLinks();
  }

  void _initAppLinks() {
    final appLinks = AppLinks();
    appLinks.getInitialLink().then((uri) {
      if (uri != null) _parseOAuthUri(uri);
    });
    appLinks.uriLinkStream.listen(_parseOAuthUri);
  }

  void _parseOAuthUri(Uri uri) {
    if (uri.host == 'oauth' && uri.pathSegments.contains('login')) {
      final token = uri.queryParameters['token'];
      final accountId = uri.queryParameters['account_id'];
      if (token != null && accountId != null) {
        _handleFubLogin(token, accountId);
      }
    }
  }

  void _handleFubLogin(String token, String accountId) {
    AuthService.instance.storeFubLogin(token, accountId);
    AuthService.instance.persistFubCredentials();
    if (mounted) setState(() {});
  }

  void _onLoggedIn() {
    setState(() {});
  }

  void _onLoggedOut() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return Scaffold(
        backgroundColor: AppColors.darkBackground,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.darkPrimary,
          ),
        ),
      );
    }
    if (AuthService.instance.isLoggedIn) {
      return GlydeHome(onLoggedOut: _onLoggedOut);
    }
    return LoginScreen(onLoggedIn: _onLoggedIn);
  }
}

class GlydeHome extends StatefulWidget {
  const GlydeHome({super.key, required this.onLoggedOut});

  final VoidCallback onLoggedOut;

  @override
  State<GlydeHome> createState() => _GlydeHomeState();
}

class _GlydeHomeState extends State<GlydeHome> {
  int _currentIndex = 0;
  Key _chatKey = UniqueKey();

  static const _tabBarHeight = 64.0;
  static const _horizontalMargin = 24.0;
  static const _bottomInset = 16.0;

  void _startNewConversation() {
    setState(() {
      _chatKey = UniqueKey();
      _currentIndex = 0;
    });
  }

  void _showChatContextMenu(BuildContext context, TapDownDetails details) {
    if (kIsWeb) {
      showMenu<String>(
        context: context,
        position: RelativeRect.fromLTRB(
          details.globalPosition.dx,
          details.globalPosition.dy,
          details.globalPosition.dx,
          details.globalPosition.dy,
        ),
        items: [
          const PopupMenuItem<String>(
            value: 'new',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_comment_outlined, size: 20),
                SizedBox(width: 12),
                Text('New conversation'),
              ],
            ),
          ),
        ],
      ).then((value) {
        if (value == 'new') _startNewConversation();
      });
    }
  }

  void _showChatActionMenu(BuildContext context) {
    if (!kIsWeb) {
      showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.add_comment_outlined),
                title: const Text('New conversation'),
                onTap: () {
                  Navigator.pop(ctx);
                  _startNewConversation();
                },
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final tintColor = isDark ? AppColors.darkTint : AppColors.lightTint;
    final defaultColor = isDark
        ? AppColors.darkTabIconDefault
        : AppColors.lightTabIconDefault;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          ChatScreen(key: _chatKey),
          ExploreScreen(onLoggedOut: widget.onLoggedOut),
        ],
      ),
      extendBody: true,
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          left: _horizontalMargin,
          right: _horizontalMargin,
          bottom: _bottomInset,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Container(
            height: _tabBarHeight,
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
                  offset: const Offset(0, 4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _TabItem(
                  icon: Icons.chat_bubble_outline,
                  selectedIcon: Icons.chat_bubble,
                  label: 'Chat',
                  isSelected: _currentIndex == 0,
                  tintColor: tintColor,
                  defaultColor: defaultColor,
                  onTap: () => setState(() => _currentIndex = 0),
                  onSecondaryTapDown: kIsWeb
                      ? (d) => _showChatContextMenu(context, d)
                      : null,
                  onLongPress:
                      !kIsWeb ? () => _showChatActionMenu(context) : null,
                ),
                _TabItem(
                  icon: Icons.auto_awesome,
                  selectedIcon: Icons.auto_awesome,
                  label: 'Explore',
                  isSelected: _currentIndex == 1,
                  tintColor: tintColor,
                  defaultColor: defaultColor,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.tintColor,
    required this.defaultColor,
    required this.onTap,
    this.onSecondaryTapDown,
    this.onLongPress,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final Color tintColor;
  final Color defaultColor;
  final VoidCallback onTap;
  final void Function(TapDownDetails)? onSecondaryTapDown;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onSecondaryTapDown: onSecondaryTapDown,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(28),
            child: Center(
              child: Icon(
                isSelected ? selectedIcon : icon,
                size: 26,
                color: isSelected ? tintColor : defaultColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
