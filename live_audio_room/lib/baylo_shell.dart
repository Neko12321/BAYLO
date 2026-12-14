import 'package:flutter/material.dart';
import 'baylo_auth.dart';
import 'account_page.dart';
import 'home_page.dart';

class BayloRoot extends StatefulWidget {
  const BayloRoot({Key? key}) : super(key: key);
  @override
  State<BayloRoot> createState() => _BayloRootState();
}
class _BayloRootState extends State<BayloRoot> {
  final auth = BayloAuth();
  BayloAccount? account;
  @override
  Widget build(BuildContext context) {
    final a = account;
    return a == null ? AccountPage(auth: auth, onEnter: (value) => setState(() => account = value)) :
      BayloShell(auth: auth, account: a, onAccount: (value) => setState(() => account = value), onExit: () => setState(() => account = null));
  }
}

class BayloShell extends StatefulWidget {
  final BayloAuth auth;
  final BayloAccount account;
  final ValueChanged<BayloAccount> onAccount;
  final VoidCallback onExit;
  const BayloShell({Key? key, required this.auth, required this.account, required this.onAccount, required this.onExit}) : super(key: key);
  @override
  State<BayloShell> createState() => _BayloShellState();
}
class _BayloShellState extends State<BayloShell> {
  int tab = 0;
  bool busy = false;
  static const labels = ['Keşfet', 'Odalar', 'Oyunlar', 'Mesajlar', 'Profil'];
  void toast(String text) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }

  Future<void> editName() async {
    if (busy) return;
    final value = await showDialog<String>(context: context, builder: (_) => _NameDialog(name: widget.account.name));
    if (!mounted || value == null || value == widget.account.name) return;
    setState(() => busy = true);
    try { final a = await widget.auth.rename(widget.account, value); if (mounted) widget.onAccount(a); toast('Profil güncellendi.'); }
    on BayloAuthException catch(e) { toast(e.message); }
    catch (_) { toast('Profil güncellenemedi.'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> report() async {
    if (busy) return;
    if (widget.account.isDemo) { toast('Demo modunda rapor gönderilmez.'); return; }
    final data = await showDialog<Map<String, String>>(context: context, builder: (_) => const _ReportDialog());
    if (!mounted || data == null) return;
    setState(() => busy = true);
    try {
      final a = await widget.auth.report(widget.account, data['category']!, data['target']!, data['note']!);
      if (mounted) widget.onAccount(a);
      toast('Bildirim kaydedildi.');
    } on BayloAuthException catch(e) { toast(e.message); }
    catch (_) { toast('Bildirim gönderilemedi.'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> logout() async {
    if (busy) return;
    setState(() => busy = true);
    try { await widget.auth.logout(widget.account); }
    catch (_) { toast('Sunucu oturumu kapatılamadı; cihazdaki oturum sonlandırılıyor.'); }
    finally { if (mounted) { setState(() => busy = false); widget.onExit(); } }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: tab == 0 ? Text('BAYLO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, color: colors.primary)) : Text(labels[tab], style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [IconButton(tooltip: 'Bildirimler', icon: const Icon(Icons.notifications_none_rounded), onPressed: () => showDialog<void>(context: context, builder: (context) => AlertDialog(title: const Text('Bildirimler'), content: const Text('Henüz bildirim yok. Canlı bildirimler bu sürümde etkin değil.'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Kapat'))])))]),
      body: IndexedStack(index: tab, children: [
        _Discover(name: a.name, demo: a.isDemo, onRooms: () => setState(() => tab = 1), onGames: () => setState(() => tab = 2)),
        const HomePage(),
        const _Games(),
        const _EmptyMessages(),
        ListView(padding: const EdgeInsets.all(20), children: [
          Center(child: CircleAvatar(radius: 43, backgroundColor: colors.primaryContainer,
            child: Icon(Icons.person_rounded, size: 44, color: colors.primary))),
          const SizedBox(height: 14),
          Text(a.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
          Text(a.isDemo ? 'Yerel demo hesabı' : a.email, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 24),
          _panel(context, Column(children: [
            ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Profili düzenle'), trailing: const Icon(Icons.chevron_right), onTap: busy ? null : editName),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.shield_outlined), title: const Text('Güvenlik ve gizlilik'), trailing: const Icon(Icons.chevron_right),
              onTap: () => showDialog<void>(context: context, builder: (c) => AlertDialog(title: const Text('Güvenlik ve gizlilik'), content: const Text('Şifreni ve kişisel bilgilerini paylaşma. Bu önizlemede özel mesajlaşma ve canlı kullanıcı keşfi kapalıdır. Oturum bilgileri cihazda kalıcı olarak saklanmaz.'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Kapat'))]))),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.flag_outlined), title: const Text('Sorun bildir'), subtitle: Text(a.isDemo ? 'Demo: gönderim kapalı' : 'Test bildirim formu'), trailing: const Icon(Icons.chevron_right), onTap: busy ? null : report),
            const Divider(height: 1),
            ListTile(leading: const Icon(Icons.info_outline), title: const Text('BAYLO hakkında'), subtitle: const Text('Alpha 0.2 • Önizleme'), onTap: () => showAboutDialog(context: context, applicationName: 'BAYLO', applicationVersion: '0.2.0-alpha', applicationLegalese: 'Geliştirme önizlemesi.')),
          ])),
          const SizedBox(height: 22),
          OutlinedButton.icon(onPressed: busy ? null : logout, icon: const Icon(Icons.logout), label: const Text('Çıkış yap')),
          if (busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        ]),
      ]),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: const [
        NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Keşfet'),
        NavigationDestination(icon: Icon(Icons.headphones_outlined), selectedIcon: Icon(Icons.headphones), label: 'Odalar'),
        NavigationDestination(icon: Icon(Icons.sports_esports_outlined), selectedIcon: Icon(Icons.sports_esports), label: 'Oyunlar'),
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Mesajlar'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
      ]),
    );
  }
}
Widget _panel(BuildContext context, Widget child) => Container(
  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
    border: Border.all(color: const Color(0xffe9e7ef))), child: child);
class _Discover extends StatelessWidget {
  final String name;
  final bool demo;
  final VoidCallback onRooms, onGames;
  const _Discover({required this.name, required this.demo, required this.onRooms, required this.onGames});
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Selam, $name!', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      const Text('Bugün ne yapmak istersin?', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 24),
      Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: const Color(0xfff2edff), borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.graphic_eq_rounded, size: 38, color: colors.primary),
        const SizedBox(height: 12),
        const Text('Sesinle bağlan.', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Kendi odanı oluştur veya bir oda koduyla katıl.'),
        const SizedBox(height: 14),
        FilledButton.icon(onPressed: onRooms, icon: const Icon(Icons.headphones), label: const Text('Odaları keşfet')),
      ])),
      const SizedBox(height: 24),
      const Text('BAYLO’da neler var?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      _panel(context, Column(children: [
        ListTile(leading: CircleAvatar(backgroundColor: colors.primaryContainer, child: Icon(Icons.sports_esports_outlined, color: colors.primary)),
          title: const Text('Mini oyunlar'), subtitle: const Text('Yerel XOX oyunu'), trailing: const Icon(Icons.chevron_right), onTap: onGames),
        const Divider(height: 1),
        ListTile(leading: CircleAvatar(backgroundColor: colors.primaryContainer, child: Icon(Icons.mic_none, color: colors.primary)),
          title: const Text('Sesli odalar'), subtitle: const Text('Oda tasarımı ve katılma akışı'), trailing: const Icon(Icons.chevron_right), onTap: onRooms),
      ])),
      const SizedBox(height: 20),
      Text(demo ? 'Demo modu • Gerçek kullanıcılar, mesajlar ve ses bağlantısı yok.' : 'Test sürümü • Canlı sosyal özellikler henüz açılmadı.', style: const TextStyle(color: Colors.black54)),
    ]);
  }
}
class _Games extends StatelessWidget {
  const _Games();
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('Birlikte oyna', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
    const SizedBox(height: 12),
    _panel(context, ListTile(leading: const Icon(Icons.grid_3x3, size: 36), title: const Text('XOX'),
      subtitle: const Text('İki kişi • Aynı cihazda'), trailing: const Icon(Icons.play_circle_outline),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _TicTacToe())))),
    const SizedBox(height: 20),
    const Text('Çok oyunculu çevrimiçi oyunlar henüz etkin değil.'),
  ]);
}
class _TicTacToe extends StatefulWidget {
  const _TicTacToe();
  @override
  State<_TicTacToe> createState() => _TicTacToeState();
}
class _TicTacToeState extends State<_TicTacToe> {
  List<String> board = List.filled(9, '');
  String next = 'X';
  String? winner;
  static const lines = [[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]];
  void move(int i) {
    if (winner != null || board[i].isNotEmpty) return;
    setState(() {
      board[i] = next;
      if (lines.any((l) => l.every((j) => board[j] == next))) winner = next;
      else if (board.every((v) => v.isNotEmpty)) winner = 'draw';
      else next = next == 'X' ? 'O' : 'X';
    });
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('XOX')), body: Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 400), child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
      Text(winner == 'draw' ? 'Berabere!' : winner != null ? '$winner kazandı!' : 'Sıra: $next',
        textAlign: TextAlign.center, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
      const SizedBox(height: 20),
      GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: 9,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10),
        itemBuilder: (context, i) => OutlinedButton(onPressed: winner == null && board[i].isEmpty ? () => move(i) : null,
          style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
          child: Text(board[i], style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)))),
      const SizedBox(height: 20),
      FilledButton(onPressed: () => setState(() { board = List.filled(9, ''); next = 'X'; winner = null; }), child: const Text('Yeni oyun')),
    ]))));
}
class _EmptyMessages extends StatelessWidget {
  const _EmptyMessages();
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.chat_bubble_outline_rounded, size: 65, color: Theme.of(context).colorScheme.primary),
    const SizedBox(height: 18), const Text('Henüz mesaj yok', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8), const Text('Canlı mesajlaşma ve arkadaş listesi sonraki sürümde açılacak.', textAlign: TextAlign.center),
  ])));
}
class _NameDialog extends StatefulWidget {
  final String name;
  const _NameDialog({required this.name});
  @override
  State<_NameDialog> createState() => _NameDialogState();
}
class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController c = TextEditingController(text: widget.name);
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(title: const Text('Profili düzenle'),
    content: TextField(controller: c, maxLength: 32, decoration: const InputDecoration(labelText: 'Kullanıcı adı'), onChanged: (_) => setState(() {})),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
      FilledButton(onPressed: c.text.trim().length >= 2 ? () => Navigator.pop(context, c.text.trim()) : null, child: const Text('Kaydet'))]);
}
class _ReportDialog extends StatefulWidget {
  const _ReportDialog();
  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}
class _ReportDialogState extends State<_ReportDialog> {
  String category = 'safety';
  final target = TextEditingController(), note = TextEditingController();
  @override
  void dispose() { target.dispose(); note.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(title: const Text('Sorun bildir'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
    DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'Kategori'),
      items: const [DropdownMenuItem(value: 'safety', child: Text('Güvenlik')), DropdownMenuItem(value: 'harassment', child: Text('Taciz / zorbalık')), DropdownMenuItem(value: 'spam', child: Text('Spam')), DropdownMenuItem(value: 'technical', child: Text('Teknik sorun'))],
      onChanged: (v) { if (v != null) setState(() => category = v); }),
    const SizedBox(height: 12),
    TextField(controller: target, maxLength: 128, decoration: const InputDecoration(labelText: 'Oda kodu / kullanıcı ID (varsa)')),
    TextField(controller: note, maxLength: 1000, maxLines: 3, decoration: const InputDecoration(labelText: 'Sorunun açıklaması'), onChanged: (_) => setState(() {})),
    const Text('Şifre, telefon numarası veya özel bilgi paylaşma.'),
  ])), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
    FilledButton(onPressed: note.text.trim().length >= 10 ? () => Navigator.pop(context, {'category':category,'target':target.text.trim(),'note':note.text.trim()}) : null, child: const Text('Gönder'))]);
}
