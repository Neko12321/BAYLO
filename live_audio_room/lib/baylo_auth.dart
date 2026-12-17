import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BayloAuthException implements Exception {
  final String message;
  const BayloAuthException(this.message);
  @override
  String toString() => message;
}

class BayloAccount {
  final String id, name, email, token, refreshToken;
  final bool isDemo;
  final DateTime expiresAt;
  BayloAccount({required this.id, required this.name, required this.email,
    required this.token, required this.refreshToken, required this.expiresAt,
    this.isDemo = false});
  factory BayloAccount.demo(String name) => BayloAccount(
    id: 'demo', name: name, email: '', token: '', refreshToken: '',
    expiresAt: DateTime.now(), isDemo: true);
  factory BayloAccount.fromSession(Session session) {
    final user = session.user;
    final displayName = user.userMetadata?['display_name'];
    return BayloAccount(id: user.id,
      name: displayName is String && displayName.trim().isNotEmpty ? displayName.trim() : 'BAYLO kullanıcısı',
      email: user.email ?? '', token: session.accessToken,
      refreshToken: session.refreshToken ?? '',
      expiresAt: DateTime.fromMillisecondsSinceEpoch((session.expiresAt ?? 0) * 1000));
  }
  BayloAccount renamed(String value) => BayloAccount(id: id, name: value, email: email,
    token: token, refreshToken: refreshToken, expiresAt: expiresAt, isDemo: isDemo);
}

class BayloAuth {
  static const channel = MethodChannel('com.baylo.social/account');
  static bool native(BayloAccount a) => a.id.startsWith('device_') || a.id.startsWith('firebase_');
  static Future<Map<String,dynamic>> capabilities() async {
    try {
      return await channel.invokeMapMethod<String,dynamic>('status',<String,String>{}) ?? {};
    } on MissingPluginException { return {}; }
    on PlatformException { return {}; }
  }

  Future<BayloAccount?> platform(String method,[Map<String,String> fields=const {}]) async {
    try {
      final data=await channel.invokeMapMethod<String,dynamic>(method,fields);
      if (data==null)return null;
      final id=data['id'] as String;
      if(!id.startsWith('device_')&&!id.startsWith('firebase_'))throw const BayloAuthException('Hesap doğrulanamadı.');
      return BayloAccount(id:id, name:data['name'] as String,email:data['email'] as String,
        token:'',refreshToken:'',expiresAt:DateTime.now());
    } on PlatformException catch(e) {
      throw BayloAuthException(e.message??'İşlem tamamlanamadı.');
    } on MissingPluginException {
      throw const BayloAuthException('Bu giriş yöntemi Android sürümünde kullanılabilir.');
    }
  }

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static bool get configured {
    final u = Uri.tryParse(url);
    return u != null && u.scheme == 'https' && u.host.endsWith('.supabase.co') &&
      u.userInfo.isEmpty && u.port == 443 && (u.path.isEmpty || u.path == '/') &&
      !u.hasQuery && !u.hasFragment && key.startsWith('sb_publishable_');
  }

  // Official SDK client; intentionally no persistent token storage in this preview.
  SupabaseClient? _sdk;
  SupabaseClient get _client {
    if (!configured) throw const BayloAuthException('Hesap altyapısı henüz bağlı değil.');
    return _sdk ??= SupabaseClient(url, key,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit, autoRefreshToken: false));
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on BayloAuthException {
      rethrow;
    } on AuthException catch (e) {
      switch (e.code) {
        case 'email_not_confirmed': throw const BayloAuthException('Önce e-posta adresini doğrula.');
        case 'otp_expired': throw const BayloAuthException('Kod geçersiz veya süresi dolmuş.');
        case 'weak_password': throw const BayloAuthException('Daha güçlü bir şifre seç.');
        case 'invalid_credentials': throw const BayloAuthException('E-posta veya şifre hatalı.');
        case 'over_email_send_rate_limit':
        case 'over_request_rate_limit': throw const BayloAuthException('Çok fazla deneme. Daha sonra tekrar dene.');
        default: throw const BayloAuthException('Hesap işlemi tamamlanamadı. Bilgilerini kontrol et.');
      }
    } catch (_) {
      throw const BayloAuthException('İşlem tamamlanamadı. Bağlantını kontrol et.');
    }
  }

  BayloAccount _account(Session? session) {
    if (session == null) throw const BayloAuthException('Oturum açılamadı. Tekrar giriş yap.');
    return BayloAccount.fromSession(session);
  }
  Future<BayloAccount?> register(String email, String password, String name) => _guard(() async {
    final result = await _client.auth.signUp(email: email, password: password, data: {'display_name': name});
    return result.session == null ? null : _account(result.session);
  });
  Future<BayloAccount> login(String email, String password) => _guard(() async {
    final result = await _client.auth.signInWithPassword(email: email, password: password);
    return _account(result.session);
  });
  Future<void> recover(String email) => _guard(() async {
    await _client.auth.resetPasswordForEmail(email);
  });
  Future<void> resend(String email) => _guard(() async {
    await _client.auth.resend(email: email, type: OtpType.signup);
  });
  Future<BayloAccount> verify(String email, String code, bool recovery) => _guard(() async {
    final result = await _client.auth.verifyOTP(email: email, token: code,
      type: recovery ? OtpType.recovery : OtpType.email);
    return _account(result.session);
  });
  Future<BayloAccount> refresh(BayloAccount account) => _guard(() async {
    if (account.isDemo) return account;
    final session = _client.auth.currentSession;
    if (session == null || session.user.id != account.id) {
      throw const BayloAuthException('Oturum süresi doldu. Tekrar giriş yap.');
    }
    final current = _account(session);
    if (DateTime.now().isBefore(current.expiresAt.subtract(const Duration(minutes: 1)))) return current;
    final updated = await _client.auth.refreshSession();
    final result = _account(updated.session);
    if (result.id != account.id) throw const BayloAuthException('Oturum değişti. Tekrar giriş yap.');
    return result;
  });
  Future<BayloAccount> rename(BayloAccount account, String name) => _guard(() async {
    if (account.isDemo) return account.renamed(name);
    if (native(account)) {
      await platform('rename',{'name':name});
      return account.renamed(name);
    }
    final current = await refresh(account);
    await _client.auth.updateUser(UserAttributes(data: {'display_name': name}));
    return current.renamed(name);
  });
  Future<void> changePassword(BayloAccount account, String password) => _guard(() async {
    if (account.isDemo) throw const BayloAuthException('Demo modunda şifre değiştirilemez.');
    await refresh(account);
    await _client.auth.updateUser(UserAttributes(password: password));
  });
  Future<void> logout(BayloAccount account) => _guard(() async {
    if (account.isDemo) return;
    if (native(account)) {await platform('logout');return;}
    final client = _client;
    try {
      await client.auth.signOut();
    } finally {
      _sdk = null;
      await client.dispose();
    }
  });
  Future<BayloAccount> report(BayloAccount account, String category, String target, String note) => _guard(() async {
    if (account.isDemo || native(account)) throw const BayloAuthException('Bildirim sunucusu bağlı değil.');
    final current = await refresh(account);
    await _client.from('baylo_reports').insert({
      'reporter_id': current.id, 'category': category, 'target': target, 'note': note
    });
    return current;
  });
}
