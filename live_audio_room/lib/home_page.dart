import 'dart:math';
import 'package:flutter/material.dart';
import 'live_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  static const configuredAppId = int.fromEnvironment('ZEGO_APP_ID');
  final appId = TextEditingController(text: configuredAppId > 0 ? configuredAppId.toString() : '');
  final userId = TextEditingController(text: 'baylo_' + List.generate(12, (_) => Random.secure().nextInt(10)).join());
  final name = TextEditingController(text: 'BAYLO');
  final room = TextEditingController(text: List.generate(16, (_) => Random.secure().nextInt(10)).join());
  final token = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool busy = false;
  @override
  void dispose() {
    appId.dispose(); userId.dispose(); name.dispose(); room.dispose(); token.dispose();
    super.dispose();
  }
  String? idValidator(String? value) => RegExp(r'^[a-zA-Z0-9_]{1,64}$').hasMatch(value?.trim() ?? '') ? null : 'Yalnızca harf, rakam ve alt çizgi.';
  Future<void> enter(bool host) async {
    if (busy || !(formKey.currentState?.validate() ?? false)) return;
    final enteredToken = token.text.trim();
    final enteredId = int.parse(appId.text.trim());
    setState(() => busy = true);
    token.clear();
    try {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => LivePage(
        roomID: room.text.trim(), isHost: host, appID: enteredId, token: enteredToken,
        userID: userId.text.trim(), userName: name.text.trim())));
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => Form(key: formKey, child: ListView(
    padding: const EdgeInsets.all(20), children: [
      Text('Sesli odalar', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      const Text('Davetli geliştirici testi. ZEGOCLOUD konsolundaki kendi projen için bu kullanıcı ID’sine geçici token oluştur. AppSign veya ServerSecret girme.'),
      const SizedBox(height: 16),
      TextFormField(controller: appId, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ZEGO AppID'), validator: (v) {
        final id = int.tryParse(v?.trim() ?? '');
        return id != null && id > 0 && id <= 4294967295 ? null : 'Geçerli AppID gir.';
      }),
      const SizedBox(height: 12),
      TextFormField(controller: userId, decoration: const InputDecoration(labelText: 'Token kullanıcı ID’si'), validator: idValidator),
      const SizedBox(height: 12),
      TextFormField(controller: name, maxLength: 32, decoration: const InputDecoration(labelText: 'Görünen ad'), validator: (v) => (v?.trim().isNotEmpty ?? false) ? null : 'Adını gir.'),
      TextFormField(controller: room, decoration: InputDecoration(labelText: 'Davetli oda kodu', suffixIcon: IconButton(icon: const Icon(Icons.refresh), onPressed: () => room.text = List.generate(16, (_) => Random.secure().nextInt(10)).join())), validator: idValidator),
      const SizedBox(height: 12),
      TextFormField(controller: token, obscureText: true, autocorrect: false, enableSuggestions: false, decoration: const InputDecoration(labelText: 'Geçici ZEGO token'), validator: (v) => (v?.trim().length ?? 0) > 20 ? null : 'Geçerli geçici token gerekli.'),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: busy ? null : () => enter(true), icon: const Icon(Icons.add), label: const Text('Test odası oluştur')),
      OutlinedButton.icon(onPressed: busy ? null : () => enter(false), icon: const Icon(Icons.headphones), label: const Text('Test odasına katıl')),
      const SizedBox(height: 12),
      const Text('Mikrofon kapalı başlar. Oda kodunu ve tokenını herkese açık paylaşma. Token cihazda kalıcı saklanmaz. Bu test, güvenli sunucu tarafı oda yetkilendirmesinin yerine geçmez.'),
    ]));
}
