import 'package:flutter/material.dart';
import 'baylo_auth.dart';
import 'baylo_visuals.dart';

enum AccountStep { login, register, recovery, confirm, recoveryCode, newPassword }

class AccountPage extends StatefulWidget {
  final BayloAuth auth;
  final ValueChanged<BayloAccount> onEnter;
  const AccountPage({Key? key, required this.auth, required this.onEnter}) : super(key: key);
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final code = TextEditingController();
  AccountStep step = AccountStep.login;
  BayloAccount? recoveryAccount;
  bool busy = false, hidden = true;
  String? message;
  bool get configured => BayloAuth.configured;
  bool get needsEmail => step == AccountStep.login || step == AccountStep.register || step == AccountStep.recovery;
  bool get needsPassword => step == AccountStep.login || step == AccountStep.register || step == AccountStep.newPassword;
  String get heading {
    switch (step) {
      case AccountStep.login: return 'Tekrar hoş geldin!';
      case AccountStep.register: return 'BAYLO’ya katıl';
      case AccountStep.recovery: return 'Şifreni yenile';
      case AccountStep.confirm: return 'E-postanı doğrula';
      case AccountStep.recoveryCode: return 'Güvenlik kodu';
      case AccountStep.newPassword: return 'Yeni şifre oluştur';
    }
  }
  String get action {
    switch (step) {
      case AccountStep.login: return 'Giriş yap';
      case AccountStep.register: return 'Hesap oluştur';
      case AccountStep.recovery: return 'Kod gönder';
      case AccountStep.confirm: return 'Doğrula';
      case AccountStep.recoveryCode: return 'Kodu doğrula';
      case AccountStep.newPassword: return 'Şifreyi değiştir';
    }
  }
  @override
  void dispose() {
    name.dispose(); email.dispose(); password.dispose(); code.dispose(); super.dispose();
  }
  void switchStep(AccountStep next) {
    if (busy) return;
    setState(() { step = next; message = null; password.clear(); code.clear(); recoveryAccount = null; });
  }
  Future<void> submit() async {
    if (!configured || busy || !(form.currentState?.validate() ?? false)) return;
    setState(() { busy = true; message = null; });
    try {
      BayloAccount? result;
      final address = email.text.trim().toLowerCase();
      switch (step) {
        case AccountStep.login:
          result = await widget.auth.login(address, password.text);
          break;
        case AccountStep.register:
          result = await widget.auth.register(address, password.text, name.text.trim());
          if (mounted && result == null) setState(() { step = AccountStep.confirm; message = 'E-postana gelen doğrulama kodunu gir.'; });
          break;
        case AccountStep.recovery:
          await widget.auth.recover(address);
          if (mounted) setState(() { step = AccountStep.recoveryCode; message = 'Hesap varsa e-postana bir kod gönderildi.'; });
          break;
        case AccountStep.confirm:
          result = await widget.auth.verify(address, code.text.trim(), false);
          break;
        case AccountStep.recoveryCode:
          final verified = await widget.auth.verify(address, code.text.trim(), true);
          if (mounted) setState(() { recoveryAccount = verified; step = AccountStep.newPassword; });
          break;
        case AccountStep.newPassword:
          final a = recoveryAccount;
          if (a == null) throw const BayloAuthException('Önce doğrulama kodunu gir.');
          await widget.auth.changePassword(a, password.text);
          result = a;
          break;
      }
      if (!mounted) return;
      password.clear();
      code.clear();
      if (result != null) widget.onEnter(result);
    } on BayloAuthException catch (e) {
      if (mounted) setState(() => message = e.message);
    } catch (_) {
      if (mounted) setState(() => message = 'İşlem tamamlanamadı. Tekrar dene.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  Future<void> resend() async {
    if (busy) return;
    setState(() { busy = true; message = null; });
    try {
      if (step == AccountStep.recoveryCode) {
        await widget.auth.recover(email.text.trim().toLowerCase());
      } else {
        await widget.auth.resend(email.text.trim().toLowerCase());
      }
      if (mounted) setState(() => message = 'Yeni kod istendi. E-postanı kontrol et.');
    } on BayloAuthException catch(e) {
      if (mounted) setState(() => message = e.message);
    } catch (_) {
      if (mounted) setState(() => message = 'Kod gönderilemedi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  void demo() {
    final n = name.text.trim();
    widget.onEnter(BayloAccount.demo(n.isEmpty ? 'Misafir' : n));
  }
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (!configured) {
      return Scaffold(body: Center(child: SingleChildScrollView(child:
        Column(children: [
          AspectRatio(aspectRatio: 3, child: art('stage', fit:BoxFit.fill)),
          const Avatar(104,0),
          const SizedBox(height:18),
          Text('BAYLO',style:heavy(36)),
          const SizedBox(height:10),
          const Text('Oyunlarına bu cihazda devam et.'),
          const SizedBox(height:26),
          FilledButton.icon(onPressed:demo,icon:const Icon(Icons.play_arrow_rounded),
            label:const Text('Misafir olarak devam et')),
          const SizedBox(height:80),
        ]))));
    }
    return Scaffold(body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(28), children: [
        const Align(alignment: Alignment.centerLeft, child: Avatar(76,0)),
        const SizedBox(height: 16),
        Text('BAYLO', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 3, color: colors.primary)),
        const Text('Birlikte daha eğlenceli.', style: TextStyle(fontSize: 16)),
        const SizedBox(height: 30),
        Text(heading, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text('Hesabınla devam et.'),
        const SizedBox(height: 24),
        Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (step == AccountStep.register) ...[
            TextFormField(controller: name, enabled: !busy, maxLength: 32,
              textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Kullanıcı adı', prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => configured && (v == null || v.trim().length < 2) ? 'En az 2 karakter gir.' : null),
            const SizedBox(height: 12),
          ],
          if (needsEmail) ...[
            TextFormField(controller: email, enabled: configured && !busy, keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next, autocorrect: false,
              decoration: const InputDecoration(labelText: 'E-posta', prefixIcon: Icon(Icons.mail_outline)),
              validator: (v) => v == null || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim()) ? 'Geçerli bir e-posta gir.' : null),
            const SizedBox(height: 14),
          ],
          if (needsPassword) ...[
            TextFormField(controller: password, enabled: configured && !busy, obscureText: hidden,
              autocorrect: false, enableSuggestions: false,
              decoration: InputDecoration(labelText: step == AccountStep.newPassword ? 'Yeni şifre' : 'Şifre',
                prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => hidden = !hidden),
                icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
              validator: (v) => v == null || v.length < (step == AccountStep.login ? 1 : 8) ? 'Şifreni kontrol et (yeni şifre en az 8 karakter).' : null),
            const SizedBox(height: 14),
          ],
          if (step == AccountStep.confirm || step == AccountStep.recoveryCode) ...[
            TextFormField(controller: code, enabled: configured && !busy, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'E-posta doğrulama kodu', prefixIcon: Icon(Icons.pin_outlined)),
              validator: (v) => v == null || !RegExp(r'^[0-9]{6,10}$').hasMatch(v.trim()) ? 'Geçerli kodu gir.' : null),
            TextButton(onPressed: busy || !configured ? null : resend, child: const Text('Yeniden kod gönder')),
          ],
          if (message != null) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(message!, style: TextStyle(color: colors.primary))),
          if (step == AccountStep.login) Align(alignment: Alignment.centerRight,
            child: TextButton(onPressed: busy ? null : () => switchStep(AccountStep.recovery), child: const Text('Şifremi unuttum'))),
          const SizedBox(height: 8),
          FilledButton(onPressed: configured && !busy ? submit : null,
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: busy ?
              const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(action))),
          if (step == AccountStep.login) TextButton(onPressed: busy ? null : () => switchStep(AccountStep.register), child: const Text('Hesabın yok mu? Kayıt ol'))
          else TextButton(onPressed: busy ? null : () => switchStep(AccountStep.login), child: const Text('Giriş ekranına dön')),
        ])),
        const SizedBox(height: 16),
        const Text('Şifreni kimseyle paylaşma.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
      ]),
    ))));
  }
}
