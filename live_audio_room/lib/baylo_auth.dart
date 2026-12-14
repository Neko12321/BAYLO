import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
  factory BayloAccount.fromResponse(Map<String, dynamic> data) {
    final s = data['session'] is Map ? Map<String, dynamic>.from(data['session'] as Map) : data;
    final u = s['user'];
    final token = s['access_token'];
    if (u is! Map || token is! String || token.isEmpty || u['id'] is! String) {
      throw const BayloAuthException('Oturum açılamadı. Tekrar giriş yap.');
    }
    final meta = u['user_metadata'];
    final n = meta is Map ? meta['display_name'] : null;
    return BayloAccount(id: u['id'] as String,
      name: n is String && n.trim().isNotEmpty ? n.trim() : 'BAYLO kullanıcısı',
      email: u['email'] is String ? u['email'] as String : '',
      token: token, refreshToken: s['refresh_token'] is String ? s['refresh_token'] as String : '',
      expiresAt: DateTime.now().add(Duration(seconds: s['expires_in'] is num ? (s['expires_in'] as num).toInt() : 3600)));
  }
  BayloAccount renamed(String value) => BayloAccount(id: id, name: value, email: email,
    token: token, refreshToken: refreshToken, expiresAt: expiresAt, isDemo: isDemo);
}

class BayloAuth {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static Uri? get _base => Uri.tryParse(url);
  static bool get configured {
    final u = _base;
    return u != null && u.scheme == 'https' && u.host.endsWith('.supabase.co') &&
      u.userInfo.isEmpty && u.port == 443 && (u.path.isEmpty || u.path == '/') &&
      !u.hasQuery && !u.hasFragment && key.startsWith('sb_publishable_');
  }

  Future<Map<String, dynamic>> _request(String method, String path,
      {Map<String, dynamic>? body, String? bearer}) async {
    if (!configured) throw const BayloAuthException('Hesap altyapısı henüz bağlı değil.');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final uri = _base!.resolve(path);
      final req = await client.openUrl(method, uri).timeout(const Duration(seconds: 20));
      req.followRedirects = false;
      req.headers.set('apikey', key);
      req.headers.set('Accept', 'application/json');
      if (bearer != null) req.headers.set('Authorization', 'Bearer '+bearer);
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
      final res = await req.close().timeout(const Duration(seconds: 25));
      final raw = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 25));
      Map<String, dynamic> data = {};
      if (raw.isNotEmpty) {
        try {
          final parsed = jsonDecode(raw);
          if (parsed is Map) data = Map<String, dynamic>.from(parsed);
        } on FormatException {
          if (res.statusCode >= 200 && res.statusCode < 300) {
            throw const BayloAuthException('Sunucu yanıtı okunamadı.');
          }
        }
      }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        final code = data['error_code'] ?? data['code'];
        if (res.statusCode == 429) throw const BayloAuthException('Çok fazla deneme. Biraz sonra tekrar dene.');
        if (code == 'email_not_confirmed') throw const BayloAuthException('Önce e-posta adresini doğrula.');
        if (code == 'otp_expired') throw const BayloAuthException('Kod geçersiz veya süresi dolmuş.');
        if (code == 'weak_password') throw const BayloAuthException('Daha güçlü bir şifre seç.');
        if (code == 'invalid_credentials') throw const BayloAuthException('E-posta veya şifre hatalı.');
        if (res.statusCode == 401) throw const BayloAuthException('Oturum geçersiz. Tekrar giriş yap.');
        throw const BayloAuthException('İşlem tamamlanamadı. Bilgilerini kontrol et.');
      }
      return data;
    } on TimeoutException {
      throw const BayloAuthException('Bağlantı zaman aşımına uğradı.');
    } on SocketException {
      throw const BayloAuthException('İnternet bağlantısını kontrol et.');
    } on HandshakeException {
      throw const BayloAuthException('Güvenli bağlantı kurulamadı.');
    } finally {
      client.close(force: true);
    }
  }

  Future<BayloAccount?> register(String email, String password, String name) async {
    final data = await _request('POST', '/auth/v1/signup', body: {
      'email': email, 'password': password, 'data': {'display_name': name}
    });
    if (data['access_token'] is String || data['session'] is Map) return BayloAccount.fromResponse(data);
    return null;
  }
  Future<BayloAccount> login(String email, String password) async =>
    BayloAccount.fromResponse(await _request('POST', '/auth/v1/token?grant_type=password',
      body: {'email': email, 'password': password}));
  Future<void> recover(String email) async {
    await _request('POST', '/auth/v1/recover', body: {'email': email});
  }
  Future<void> resend(String email) async {
    await _request('POST', '/auth/v1/resend', body: {'email': email, 'type': 'signup'});
  }
  Future<BayloAccount> verify(String email, String code, bool recovery) async =>
    BayloAccount.fromResponse(await _request('POST', '/auth/v1/verify',
      body: {'email': email, 'token': code, 'type': recovery ? 'recovery' : 'signup'}));
  Future<BayloAccount> refresh(BayloAccount a) async {
    if (a.isDemo || DateTime.now().isBefore(a.expiresAt.subtract(const Duration(minutes: 1)))) return a;
    if (a.refreshToken.isEmpty) throw const BayloAuthException('Oturum süresi doldu. Tekrar giriş yap.');
    return BayloAccount.fromResponse(await _request('POST', '/auth/v1/token?grant_type=refresh_token',
      body: {'refresh_token': a.refreshToken}));
  }
  Future<BayloAccount> rename(BayloAccount a, String name) async {
    if (a.isDemo) return a.renamed(name);
    final current = await refresh(a);
    await _request('PUT', '/auth/v1/user', bearer: current.token, body: {'data': {'display_name': name}});
    return current.renamed(name);
  }
  Future<void> changePassword(BayloAccount a, String password) async {
    await _request('PUT', '/auth/v1/user', bearer: a.token, body: {'password': password});
  }
  Future<void> logout(BayloAccount a) async {
    if (a.isDemo) return;
    final current = await refresh(a);
    await _request('POST', '/auth/v1/logout', bearer: current.token);
  }
  Future<BayloAccount> report(BayloAccount a, String category, String target, String note) async {
    if (a.isDemo) throw const BayloAuthException('Demo modunda bildirim gönderilmez.');
    final current = await refresh(a);
    await _request('POST', '/rest/v1/baylo_reports', bearer: current.token,
      body: {'reporter_id': current.id, 'category': category, 'target': target, 'note': note});
    return current;
  }
}
