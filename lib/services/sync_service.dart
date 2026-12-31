import 'supabase_config.dart';

/// Integration boundary for a future Supabase backend.
///
/// Keep the local IndexedDB database as the source of truth while offline.
/// Once Supabase is configured, implement Google OAuth and push/pull backup
/// logic here. Never block basic app usage on authentication.
class SyncService {
  const SyncService();

  bool get isConfigured => SupabaseConfig.isReady;
  bool get isConnected => false; // Set from the real auth/session state later.

  Future<void> signInWithGoogle() async {
    if (!isConfigured) {
      throw StateError('أضف SUPABASE_URL وSUPABASE_ANON_KEY لإعدادات البناء أولاً.');
    }
    throw UnimplementedError('أضف حزمة supabase_flutter ونفّذ signInWithOAuth( OAuthProvider.google ).');
  }

  Future<void> syncLocalBackup() async {
    if (!isConfigured) throw StateError('إعداد Supabase غير مكتمل.');
    throw UnimplementedError('نفّذ مزامنة آمنة للبيانات والملفات داخل هذا الموضع.');
  }
}
