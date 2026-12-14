import 'dart:math';
import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';
import 'constants.dart';
import 'live_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  final room = TextEditingController(text: '1001');
  @override
  void dispose() { room.dispose(); super.dispose(); }
  void enter(bool host) {
    final id = room.text.trim();
    if (!RegExp(r'^[a-zA-Z0-9_]{1,64}$').hasMatch(id)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Geçerli bir oda kodu gir.')));
      return;
    }
    if (!zegoConfigured) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => _RoomPreview(roomID: id, host: host)));
      return;
    }
    final mini = ZegoUIKitPrebuiltLiveAudioRoomController().minimize;
    if (mini.isMinimizing) { mini.restore(context, withSafeArea: true); return; }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => LivePage(roomID: id, isHost: host)));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
      Row(children: [
        Text('BAYLO', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 2)),
        const Spacer(), const Chip(label: Text('ALPHA 01'))
      ]),
      const SizedBox(height: 20),
      Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), gradient: const LinearGradient(colors: [Color(0xff7849ea), Color(0xff38296d)])),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.graphic_eq_rounded, size: 36, color: Colors.white),
          SizedBox(height: 16),
          Text('Sesinle bağlan.', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
          SizedBox(height: 6), Text('Sohbet et, arkadaşlarınla buluş, kendi odanı oluştur.', style: TextStyle(color: Colors.white70)),
        ])),
      const SizedBox(height: 24),
      Text('Sesli odalar', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(zegoConfigured ? 'Oda kodunu paylaş ve arkadaşlarınla buluş.' : 'Yerel önizleme • Canlı ses henüz yapılandırılmadı.'),
      const SizedBox(height: 18),
      TextField(controller: room, decoration: InputDecoration(labelText: 'Oda kodu', prefixIcon: const Icon(Icons.tag), suffixIcon: IconButton(tooltip: 'Yeni kod', onPressed: () => room.text = (1000 + Random().nextInt(900000)).toString(), icon: const Icon(Icons.refresh)), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: () => enter(true), icon: const Icon(Icons.add), label: const Text('Oda oluştur')),
      OutlinedButton.icon(onPressed: () => enter(false), icon: const Icon(Icons.headphones), label: const Text('Odaya katıl')),
      const SizedBox(height: 24),
      Text('Yakında', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      const Wrap(spacing: 8, runSpacing: 8, children: [
        Chip(avatar: Icon(Icons.sports_esports_outlined), label: Text('Oyunlar')),
        Chip(avatar: Icon(Icons.chat_bubble_outline), label: Text('Mesajlar')),
        Chip(avatar: Icon(Icons.card_giftcard), label: Text('Hediyeler')),
        Chip(avatar: Icon(Icons.person_outline), label: Text('Profil')),
      ]),
    ])),
  );
}

class _RoomPreview extends StatelessWidget {
  final String roomID;
  final bool host;
  const _RoomPreview({required this.roomID, required this.host});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('BAYLO • $roomID')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
      const Card(child: Padding(padding: EdgeInsets.all(12), child: Text('Tasarım önizlemesi. Mikrofon, mesaj ve gerçek kullanıcı bağlantısı aktif değil.'))),
      const SizedBox(height: 24),
      GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: 8,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 12, crossAxisSpacing: 8, childAspectRatio: .85),
        itemBuilder: (context, i) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          CircleAvatar(radius: 24, child: Icon(i == 0 && host ? Icons.person : Icons.mic_none)),
          const SizedBox(height: 6), Text(i == 0 && host ? 'Sen' : '${i+1}. koltuk', style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
        ])),
      const SizedBox(height: 24),
      OutlinedButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.logout), label: const Text('Odadan çık'))
    ])),
  );
}
