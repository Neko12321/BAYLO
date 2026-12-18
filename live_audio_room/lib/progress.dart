import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Game {
  yuzbir('101 Okey','2–4 kişi • Eşli veya tekli','Taş çek, 101 puanlık perlerle ya da 5 çiftle aç. Masadaki perlere işle ve son taşını at. Dört kişilik masada karşılıklı oturanlar eş olabilir.'),
  ludo('Ludo','2–4 kişi','Altı atınca bir piyon çıkar. Yıldızlı kareler güvenli. Rakibini yakala ve dört piyonunu tam zarla merkeze ulaştır.'),
  okey('Klasik Okey','2–4 kişi • Eşli veya tekli','Ortadan ya da soldan taş çek. 14 taşı seri ve gruplar veya 7 çift halinde diz. Fazla taşını seçip bit.'),
  chess('Satranç','2 kişi • Her hamle 90 sn','Bir taşa dokun ve işaretlenen karelerden birini seç. Şah mat kazanır. Rok, geçerken alma ve piyon terfisi oynanabilir.'),
  mole('Köstebek Kim', '3–8 kişi', 'Telefonu sırayla elden ele verin. İpuçlarından köstebeği bulun.'),
  cards('Batak', '3 botla', 'Koz maça. Kaç el alacağını seç ve hedefini tuttur.'),
  bingo('Bingo', '1–2 kişi', 'Top çekin. Yatay, dikey veya çapraz bir sıra tamamlayan kazanır.'),
  single('TEK', 'Tek kişi', 'Her turda diğerlerinden farklı olan simgeyi yakala. Üç hakkın var.'),
  song('Mikrofon Bende', '2 takım', 'Verilen kelimeyle bir şarkı söyle. Puanı karşı takım verir. Ses kaydı yapılmaz.'),
  pilot('Çılgın Uçuş', 'Tek kişi', 'Uçağı yükseltmek için dokun. Bulutların arasından geç ve yıldızları topla.');

  bool get isBoard => this==Game.yuzbir || this==Game.okey || this==Game.ludo || this==Game.chess;

  const Game(this.title, this.players, this.rules);
  final String title, players, rules;
}

enum Listing { recent, picks, plays, fresh }

class Mission {
  final String name;
  final int amount, target;
  const Mission(this.name, this.amount, this.target);
}

const missions = [
  Mission('Bir tur tamamla', 5, 1),
  Mission('Üç farklı oyun oyna', 10, 3),
  Mission('Beş tur tamamla', 15, 5),
];

/// Local play record. No credentials, email or remote entitlements.
class ProgressBook extends ChangeNotifier {
  final SharedPreferences? storage;
  final String _key;
  final DateTime Function() _clock;
  ProgressBook(this.storage, String account, {DateTime Function()? clock})
      : _key = 'baylo.play.1.$account', _clock = clock ?? DateTime.now {
    try {
      final saved = storage?.getString(_key);
      if (saved != null) _restore(jsonDecode(saved) as Map<String, dynamic>);
    } on Object {
      storageFailed = true;
    }
    checkDay();
  }

  bool storageFailed = false;
  int localId = 10000000 + Random.secure().nextInt(90000000);
  int coins = 0, avatar = 0;
  String guestName = 'Misafir';
  final history = <Game>[];
  final rounds = <Game, int>{};
  final best = <Game, int>{};
  final moments = <String>[];
  final inbox = <String>[];
  final unlocked = <int>{0};
  bool unread = false;
  String _day = '';
  int _today = 0, drawings=0;
  bool _drewToday=false;
  final _playedToday = <Game>{};
  final _claimed = <int>{};

  int get count => rounds.values.fold(drawings, (a,b) => a + b);
  int get points => count * 10;
  int get level => points ~/ 100;
  List<(String, bool)> get badges => [
    ('İlk tur', count > 0),
    ('Kaşif', rounds.length+(drawings>0?1:0) >= 3),
    ('Koleksiyoncu', rounds.length == Game.values.length),
    ('Yıldız oyuncu', count >= 10),
    ('Anı yazarı', moments.isNotEmpty),
    ('Usta pilot', (best[Game.pilot] ?? 0) >= 5),
  ];
  int get badgeCount => badges.where((e) => e.$2).length;

  void _restore(Map<String,dynamic> data) {
    localId = data['id'] as int;
    guestName = data['name'] as String;
    avatar = data['avatar'] as int;
    coins = data['coins'] as int;
    _day = data['day'] as String;
    _today = data['today'] as int;
    drawings=data['drawings'] as int? ?? 0;
    _drewToday=data['drew'] == true;
    unread = data['unread'] == true;
    for (final g in Game.values) {
      if (data['rounds'][g.name] != null) rounds[g] = data['rounds'][g.name] as int;
      if (data['best'][g.name] != null) best[g] = data['best'][g.name] as int;
    }
    history.addAll((data['history'] as List).cast<String>().map(Game.values.byName));
    _playedToday.addAll((data['played'] as List).cast<String>().map(Game.values.byName));
    _claimed.addAll((data['claimed'] as List).cast<int>());
    unlocked.addAll((data['unlocked'] as List).cast<int>());
    inbox.addAll((data['inbox'] as List).cast<String>());
    moments.addAll((data['moments'] as List).cast<String>());
  }

  Future<void> _save() async {
    if (storage == null || storageFailed) return;
    try {
      final ok = await storage!.setString(_key,jsonEncode({
        'id':localId, 'name':guestName, 'avatar':avatar, 'coins':coins,
        'day':_day, 'today':_today,'drawings':drawings,'drew':_drewToday, 'unread':unread,
        'rounds':{for (final e in rounds.entries) e.key.name:e.value},
        'best':{for (final e in best.entries) e.key.name:e.value},
        'history':history.map((g) => g.name).toList(),
        'played':_playedToday.map((g) => g.name).toList(),
        'claimed':_claimed.toList(), 'unlocked':unlocked.toList(),
        'moments':moments, 'inbox':inbox,
      }));
      storageFailed = !ok;
    } on Object {
      storageFailed = true;
    }
  }

  void _changed() {
    _save();
    notifyListeners();
  }

  void _announce(String message) {
    inbox.insert(0, message);
    if (inbox.length > 40) inbox.removeLast();
    unread = true;
  }

  void checkDay() {
    final d = _clock().toLocal().toIso8601String().split('T').first;
    if (_day == d) return;
    _day = d;
    _today = 0;
    _drewToday=false;
    _playedToday.clear();
    _claimed.clear();
    _changed();
  }

  int progress(int i) => min(missions[i].target, i == 1 ? _playedToday.length + (_drewToday?1:0) : _today);
  bool collected(int i) => _claimed.contains(i);
  bool ready(int i) => !collected(i) && progress(i) == missions[i].target;
  bool get hasReward => List.generate(missions.length,ready).contains(true);

  void onlineResult(String id) {
    if(id=='draw'){
      checkDay();
      drawings++;
      _today++;
      _drewToday=true;
      _announce('Çiz & Bil turu tamamlandı. +10 XP');
      _changed();
    }else{
      for(final g in Game.values){
        if(g.name==id && g!=Game.pilot)complete(g,0);
      }
    }
  }

  void complete(Game game, int score) {
    checkDay();
    history.remove(game);
    history.insert(0, game);
    rounds[game] = (rounds[game] ?? 0) + 1;
    best[game] = max(best[game] ?? 0, score);
    _today++;
    _playedToday.add(game);
    _announce('${game.title} turu tamamlandı. +10 XP');
    _changed();
  }

  void claim(int i) {
    checkDay();
    if (!ready(i)) return;
    _claimed.add(i);
    coins += missions[i].amount;
    _announce('${missions[i].name} görevinden ${missions[i].amount} altın kazandın.');
    _changed();
  }

  bool equip(int index) {
    if (index < 0 || index > 3) return false;
    if (!unlocked.contains(index)) {
      if (coins < 10) return false;
      coins -= 10;
      unlocked.add(index);
      _announce('Yeni profil resmin açıldı. 10 altın kullandın.');
    }
    avatar = index;
    _changed();
    return true;
  }

  void read() {
    if (!unread) return;
    unread = false;
    _changed();
  }

  void clearInbox() {
    inbox.clear();
    unread = false;
    _changed();
  }

  void rememberName(String name) {
    guestName = name;
    _changed();
  }

  void addMoment(String text) {
    if (text.trim().isEmpty) return;
    moments.insert(0,text.trim());
    _changed();
  }

  void deleteMoment(int i) {
    moments.removeAt(i);
    _changed();
  }

  List<Game> games(Listing listing) {
    switch (listing) {
      case Listing.recent:
        return {...history, ...Game.values}.toList();
      case Listing.picks:
        return [Game.ludo, Game.yuzbir, Game.cards, Game.okey, Game.chess, Game.bingo, Game.mole, Game.pilot, Game.song, Game.single];
      case Listing.plays:
        return Game.values.toList()..sort((a,b) {
          final result = (rounds[b] ?? 0).compareTo(rounds[a] ?? 0);
          return result != 0 ? result : a.index.compareTo(b.index);
        });
      case Listing.fresh:
        return Game.values.where((g)=>g.isBoard).toList();
    }
  }
}
