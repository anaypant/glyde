import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Nexus configuration for API base URL and auth.
/// Uses GCP API gateways directly (same as ACS main backend).
/// Override via dart-define or .env.local: ACS_API_URL, ACS_NEXUS_URL, ACS_OAUTH_URL, ACS_USER_ID, ACS_NEXUS_API_KEY
class NexusConfig {
  NexusConfig._();

  /// ACS main API gateway (login, signup, email, etc.)
  static const String _defaultAcsApiUrl = 'https://acs-gateway-3vosmaer.uc.gateway.dev';

  /// Nexus API gateway (chat, oauth, etc.)
  static const String _defaultNexusApiUrl = 'https://nexus-gateway-3vosmaer.uc.gateway.dev';

  static const String _defaultOAuthUrl = 'https://oauth.automatedconsultancy.com';

  /// ACS API base URL for login. Override via dart-define ACS_API_URL.
  static String get acsApiBaseUrl {
    const url = String.fromEnvironment(
      'ACS_API_URL',
      defaultValue: _defaultAcsApiUrl,
    );
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  /// Nexus API base URL for chat. Override via dart-define ACS_NEXUS_URL.
  static String get nexusApiBaseUrl {
    const url = String.fromEnvironment(
      'ACS_NEXUS_URL',
      defaultValue: _defaultNexusApiUrl,
    );
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  /// Legacy: same as acsApiBaseUrl (for backwards compat).
  static String get apiBaseUrl => acsApiBaseUrl;

  /// OAuth frontend URL for FUB login. Override via dart-define ACS_OAUTH_URL.
  static String get oauthFrontendUrl {
    const url = String.fromEnvironment(
      'ACS_OAUTH_URL',
      defaultValue: _defaultOAuthUrl,
    );
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  /// Optional user ID for X-User-ID header (dev). Override via dart-define ACS_USER_ID.
  static String? get userId {
    const id = String.fromEnvironment(
      'ACS_USER_ID',
      defaultValue: '',
    );
    return id.isEmpty ? null : id;
  }

  /// Nexus API key for gateway auth (required for /nexus/chat).
  /// From .env.local (ACS_NEXUS_API_KEY or NEXUS_API_KEY, same as atom) or dart-define.
  static String? get nexusApiKey {
    final acsKey = dotenv.env['ACS_NEXUS_API_KEY']?.trim();
    if (acsKey != null && acsKey.isNotEmpty) return acsKey;
    final nexusKey = dotenv.env['NEXUS_API_KEY']?.trim();
    if (nexusKey != null && nexusKey.isNotEmpty) return nexusKey;
    const key = String.fromEnvironment(
      'ACS_NEXUS_API_KEY',
      defaultValue: '',
    );
    return key.isEmpty ? null : key;
  }
}
