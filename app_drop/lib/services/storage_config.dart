class StorageConfig {
  static const String supabaseUrl = 'https://ayuyhllcgxeooovhljrm.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_jNbdJBTPj5tLAtIsqQf6JQ_2aV-JOrn';
  static const String bucketName = 'apks';

  static bool get isConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;
}
