/// Build-time configuration placeholders for a future Supabase connection.
/// Do not put a Supabase service_role key in a Flutter web application.
class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isReady => url.isNotEmpty && anonKey.isNotEmpty;
}
