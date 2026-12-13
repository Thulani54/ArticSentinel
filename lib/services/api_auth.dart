import 'shared_preferences.dart';

/// Headers for calls to the Artic Sentinel API. The server limits
/// business-scoped data (dashboards, devices, reports) to companies the
/// signed-in user belongs to, so these requests carry the user's token.
class ApiAuth {
  static Future<Map<String, String>> headers(
      {Map<String, String> extra = const {'Content-Type': 'application/json'}}) async {
    String? token;
    try {
      token = await Sharedprefs.getAuthTokenPreference();
    } catch (_) {
      token = null; // No stored session (or no preferences store): send no token.
    }
    return {
      ...extra,
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }
}
