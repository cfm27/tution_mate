import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase service for authentication and database operations.
class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  late final SupabaseClient _client;
  bool _initialized = false;

  SupabaseClient get client => _client;

  /// Initialize Supabase with credentials.
  Future<void> initialize() async {
    if (_initialized) return;
    
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      anonKey: SupabaseConfig.supabaseAnonKey,
    );
    
    _client = Supabase.instance.client;
    _initialized = true;
  }

  /// Check if Supabase is initialized.
  bool get isInitialized => _initialized;

  /// Get current user.
  User? get currentUser => _client.auth.currentUser;

  /// Check if user is authenticated.
  bool get isAuthenticated => _client.auth.currentUser != null;

  /// Stream of authentication state changes.
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  // ── Authentication ──────────────────────────────────────────────

  /// Sign in with email OTP.
  Future<AuthResponse> signInWithEmailOtp(String email) async {
    return await _client.auth.signInWithOtp(
      email: email,
      shouldCreateUser: true,
    );
  }

  /// Sign in with phone OTP.
  Future<AuthResponse> signInWithPhoneOtp(String phone) async {
    return await _client.auth.signInWithOtp(
      phone: phone,
      shouldCreateUser: true,
    );
  }

  /// Verify OTP code.
  Future<AuthResponse> verifyOtp({
    required String type, // 'email' or 'phone'
    required String contact,
    required String code,
  }) async {
    return await _client.auth.verifyOtp(
      type: type == 'email' ? OtpType.email : OtpType.phone,
      email: type == 'email' ? contact : null,
      phone: type == 'phone' ? contact : null,
      token: code,
    );
  }

  /// Sign out.
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // ── Database Operations ─────────────────────────────────────────

  /// Get a table reference.
  SupabaseQueryBuilder from(String table) => _client.from(table);

  /// Select records.
  Future<List<Map<String, dynamic>>> select(
    String table, {
    String columns = '*',
    Map<String, dynamic>? filter,
    String? orderBy,
    bool ascending = true,
    int? limit,
    int? offset,
  }) async {
    var query = _client.from(table).select(columns);
    
    if (filter != null) {
      filter.forEach((key, value) {
        query = query.eq(key, value);
      });
    }
    
    if (orderBy != null) {
      query = query.order(orderBy, ascending: ascending);
    }
    
    if (limit != null) {
      query = query.limit(limit);
    }
    
    if (offset != null) {
      query = query.range(offset, offset + (limit ?? 1000) - 1);
    }
    
    return await query;
  }

  /// Insert a record.
  Future<Map<String, dynamic>?> insert(String table, Map<String, dynamic> data) async {
    final result = await _client.from(table).insert(data).select().single();
    return result;
  }

  /// Upsert (insert or update) a record.
  Future<Map<String, dynamic>?> upsert(String table, Map<String, dynamic> data) async {
    final result = await _client.from(table).upsert(data).select().single();
    return result;
  }

  /// Update records.
  Future<List<Map<String, dynamic>>> update(
    String table,
    Map<String, dynamic> data, {
    required Map<String, dynamic> filter,
  }) async {
    var query = _client.from(table).update(data);
    
    filter.forEach((key, value) {
      query = query.eq(key, value);
    }
    
    final result = await query.select();
    return result;
  }

  /// Delete records.
  Future<void> delete(String table, {required Map<String, dynamic> filter}) async {
    var query = _client.from(table).delete();
    
    filter.forEach((key, value) {
      query = query.eq(key, value);
    }
    
    await query;
  }

  /// Execute raw SQL (for complex queries).
  Future<List<Map<String, dynamic>>> rpc(
    String function,
    Map<String, dynamic> params,
  ) async {
    return await _client.rpc(function, params: params);
  }

  // ── Real-time subscriptions ─────────────────────────────────────

  /// Subscribe to real-time changes on a table.
  RealtimeChannel subscribeToTable(
    String table,
    void Function(List<Map<String, dynamic>>) onInsert,
    void Function(List<Map<String, dynamic>>) onUpdate,
    void Function(List<Map<String, dynamic>>) onDelete,
  ) {
    return _client
        .channel('public:$table')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (payload) {
            final eventType = payload.eventType;
            final newRecord = payload.newRecord;
            final oldRecord = payload.oldRecord;
            
            switch (eventType) {
              case PostgresChangeEvent.insert:
                onInsert([newRecord]);
                break;
              case PostgresChangeEvent.update:
                onUpdate([newRecord]);
                break;
              case PostgresChangeEvent.delete:
                onDelete([oldRecord]);
                break;
              default:
                break;
            }
          },
        )
        .subscribe();
  }

  /// Unsubscribe from a channel.
  Future<void> unsubscribe(String channelName) async {
    await _client.removeChannel(_client.channel(channelName));
  }

  // ── Storage (for images/backups) ────────────────────────────────

  /// Upload a file to storage.
  Future<String> uploadFile(
    String bucket,
    String path,
    List<int> bytes, {
    String contentType = 'application/octet-stream',
  }) async {
    await _client.storage.from(bucket).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType));
    return _client.storage.from(bucket).getPublicUrl(path);
  }

  /// Download a file from storage.
  Future<List<int>?> downloadFile(String bucket, String path) async {
    return await _client.storage.from(bucket).download(path);
  }

  /// Delete a file from storage.
  Future<void> deleteFile(String bucket, String path) async {
    await _client.storage.from(bucket).remove([path]);
  }

  /// List files in a bucket folder.
  Future<List<FileObject>> listFiles(String bucket, String path) async {
    return await _client.storage.from(bucket).list(path: path);
  }
}
