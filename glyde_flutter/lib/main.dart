import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'constants/theme.dart';
import 'screens/email_approval_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/settings_screen.dart';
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
    } else if (uri.host == 'email' && uri.pathSegments.contains('approve')) {
      final draftId = uri.pathSegments.length > 1 ? uri.pathSegments.last : null;
      if (draftId != null && mounted && AuthService.instance.isLoggedIn) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (ctx) => EmailApprovalScreen(draftId: draftId),
          ),
        );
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
      return HomeScreen(onLoggedOut: _onLoggedOut);
    }
    return LoginScreen(onLoggedIn: _onLoggedIn);
  }
}

