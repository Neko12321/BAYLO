import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_page.dart';
import 'baylo_auth.dart';
import 'baylo_visuals.dart';
import 'games.dart';
import 'party_page.dart';
import 'lobby.dart';
import 'plaza_page.dart';
import 'progress.dart';
import 'vendor/social/navigation.dart';

class BayloRoot extends StatefulWidget {
  final SharedPreferences? storage;
  const BayloRoot({super.key,required this.storage});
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
      BayloShell(key:ValueKey(a.id),auth:auth,account:a,storage:widget.storage,
        onAccount:(value)=>setState(()=>account=value),onExit:()=>setState(()=>account=null));
  }
}

class BayloShell extends StatefulWidget {
  final BayloAuth auth;
  final BayloAccount account;
  final SharedPreferences? storage;
  final ValueChanged<BayloAccount> onAccount;
  final VoidCallback onExit;
  const BayloShell({super.key,required this.auth,required this.account, required this.storage,
    required this.onAccount,required this.onExit});
  @override
  State<BayloShell> createState() => _BayloShellState();
}

class _BayloShellState extends State<BayloShell> with WidgetsBindingObserver {
  late final book = ProgressBook(widget.storage,widget.account.id);
  int tab = 0;
  Listing listing = Listing.recent;
  bool busy = false;
  String get displayName => widget.account.isDemo ? book.guestName : widget.account.name;
  final scroll = List.generate(5,(_)=>ScrollController());

  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if (state == AppLifecycleState.resumed) book.checkDay();
  }

  @override
  void dispose(){
    WidgetsBinding.instance.removeObserver(this);
    for (final c in scroll) { c.dispose(); }
    book.dispose();
    super.dispose();
  }

  void toast(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content:Text(text)));
    }
  }

  Future<void> editName() async {
    if (busy) return;
    final value = await showDialog<String>(context: context, builder: (_) => _NameDialog(name: displayName));
    if (!mounted || value == null || value == displayName) return;
    setState(() => busy = true);
    try { final a = await widget.auth.rename(widget.account, value); if (mounted) {
      if (a.isDemo) book.rememberName(a.name);
      widget.onAccount(a);
      toast('Profil güncellendi.');
    } }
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
    catch (_) { toast('Sunucu oturumu kapatılamadı. Cihazdaki oturum sonlandırılıyor.'); }
    finally { if (mounted) { setState(() => busy = false); widget.onExit(); } }
  }


  void select(int i) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (i == 2) book.read();
    if (tab == i && scroll[i].hasClients) scroll[i].animateTo(0,duration:const Duration(milliseconds:220),curve: Curves.easeOut);
    setState(()=>tab=i);
  }

  bool opening=false;
  Future<void> enterParty(String? game,{bool practice=false}) async {
    if(opening)return;
    opening=true;
    try {
      final input=practice ? 'Antrenman' : await showDialog<String>(context:context,builder:(_)=>PartyDialog(game:game));
      if(!mounted||input==null)return;
      final rounds=await partyChannel.invokeListMethod<String>('enter',<String,String>{
        'practice':practice?'1':'0','game':game??'draw','code':game==null?input:'','title':game==null?'':input,
        'name':displayName,'avatar':book.avatar.toString(),
      });
      if(!mounted||rounds==null)return;
      for(final id in rounds){book.onlineResult(id);}
      if(rounds.isNotEmpty)toast('Tur tamamlandı  ·  +${10*rounds.length} XP');
    } on Object {
      toast('Masa açılamadı. Android System WebView sürümünü kontrol et.');
    } finally {opening=false;}
  }

  void play(Game game) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(context,MaterialPageRoute<void>(builder: (ctx) => GamePage(game:game,
      practice:game.isBoard ? (){Navigator.pop(ctx);enterParty(game.name,practice:true);} : null,
      join:game.isBoard ? (){Navigator.pop(ctx);enterParty(null);} : null,
      online:game==Game.pilot?null:(){
        Navigator.pop(ctx);
        enterParty(game.name);
      },
      best:book.best[game] ?? 0, finish:(points)=>book.complete(game,points))));
  }

  Future<void> copyId() async {
    await Clipboard.setData(ClipboardData(text:book.localId.toString()));
    toast('ID kopyalandı.');
  }

  Future<void> invite() async {
    const channel = MethodChannel('com.baylo.social/share');
    const text = 'BAYLO’da birlikte oynayalım! Sohbet sekmesinde bir sesli masa açıp kodunu paylaşabilirsin.';
    try {
      await channel.invokeMethod<void>('invite',text);
    } on Object {
      await Clipboard.setData(const ClipboardData(text:text));
      toast('Davet metni kopyalandı.');
    }
  }

  void sheet(String title, List<Widget> Function(BuildContext) contents) {
    showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,
      builder:(c)=>ListenableBuilder(listenable:book,builder:(c,_)=>SingleChildScrollView(
        padding:EdgeInsets.fromLTRB(18,0,18,MediaQuery.viewInsetsOf(c).bottom + MediaQuery.paddingOf(c).bottom + 26),
        child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(title,style:heavy(24)),const SizedBox(height:16),
          ...contents(c),
        ]))));
  }

  void info(String title,String message,{VoidCallback? action,String? label}) =>
    sheet(title,(c)=>[
      Text(message,style:const TextStyle(fontSize:16,height:1.4)),
      const SizedBox(height:20),
      FilledButton(onPressed:(){Navigator.pop(c);action?.call();},child:Text(label??'Tamam')),
    ]);

  void wallet()=>info('${book.coins} altın',
    'Altınları günlük görevlerden kazanıp Mağaza’da profil resmi açmak için kullanabilirsin. Bu cihazdaki oyun altınlarının parasal değeri yok.',
    action:tasks,label:'Görevlere git');

  void tasks() {
    book.checkDay();
    sheet('Günlük görevler',(c)=>[
      Text('Bugün ${book.coins} altının var. Görevler gece yarısı yenilenir.'),
      const SizedBox(height:14),
      for(int i=0;i<missions.length;i++) Padding(padding:const EdgeInsets.only(bottom:9),
        child: SectionCard(child:ListTile(
          leading:ClipOval(child:art('coin',width:32)),
          title:Text(missions[i].name,style:heavy(15)),
          subtitle:Text('${book.progress(i)}/${missions[i].target}  ·  +${missions[i].amount} altın'),
          trailing:book.collected(i)?const Icon(Icons.check_circle,color:Colors.green):
            book.ready(i)?FilledButton(onPressed:()=>book.claim(i),child:const Text('Al')):
              const Icon(Icons.lock_outline,color:muted)))),
      FilledButton(onPressed:(){Navigator.pop(c);select(0);},child:const Text('Oyunlara dön')),
    ]);
  }

  void events(){
    book.checkDay();
    sheet('Etkinlik',(c)=>[
    SectionCard(color:cream,child:Padding(padding:const EdgeInsets.all(19),child:
      Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        art('cup',height:55),const SizedBox(height:12),
        Text('Günün üçlüsü',style:heavy(22,brown)),const SizedBox(height:6),
        const Text('Bugün üç farklı oyunda birer tur tamamla, 10 altın kazan.'),
        const SizedBox(height:16),
        LinearProgressIndicator(value:book.progress(1)/3,minHeight:8,color:bayloOrange,
          backgroundColor:Colors.white,borderRadius:BorderRadius.circular(20)),
        const SizedBox(height:10),Text('${book.progress(1)}/3 oyun'),
      ]))),
    const SizedBox(height:14),
    FilledButton(onPressed:(){ Navigator.pop(c);tasks(); },child:const Text('Tüm görevler')),
  ]);

  }

  void ranking()=>sheet('Sıralama',(c)=>[
    const Text('Bu cihazdaki oyunların tamamlanan tur sayısına göre sıralanır.'),
    const SizedBox(height:12),
    SectionCard(child:Column(children:[
      for(final g in book.games(Listing.plays)) ListTile(
        leading:art(g.name,width:50),title:Text(g.title,style:heavy(16)),
        subtitle:Text('En iyi skor  ·  ${book.best[g]??0}'),
        trailing:Text('${book.rounds[g]??0} tur',style:heavy(13,muted)),
        onTap:(){Navigator.pop(c);play(g);}),
    ])),
  ]);

  void table()=>sheet('Masa oyunları',(c)=>[
    ListTile(leading:const Icon(Icons.record_voice_over_rounded,color:bayloOrange),
      title:Text('Sesli oyunlar',style:heavy(18)),subtitle:const Text('Masaya katıl veya arkadaşlarını davet et'),
      onTap:(){Navigator.pop(c);select(1);}),
    for(final g in [Game.yuzbir,Game.ludo,Game.okey,Game.chess,Game.cards,Game.bingo,Game.mole])
      Padding(padding:const EdgeInsets.only(bottom:10),child:SectionCard(
        child:ListTile(leading:art(g.name,width:64),title:Text(g.title,style:heavy(17)),
          subtitle:Text(g.players),trailing:const Icon(Icons.chevron_right),
          onTap:(){Navigator.pop(c);play(g);}))),
  ]);

  void shop()=>sheet('Mağaza',(c)=>[
    Text('${book.coins} altın  ·  Profil resimleri'),
    const SizedBox(height:14),
    for (int i=0;i<4;i++) ListTile(
      contentPadding: EdgeInsets.zero,leading:Avatar(46,i),
      title:Text(['Kral Penguen','Tarçın','Mavi','Bambu'][i],style:heavy(16)),
      trailing:i==book.avatar?const Icon(Icons.check_circle,color:Colors.green):
        FilledButton(onPressed:!book.unlocked.contains(i)&&book.coins<10?null:()=>book.equip(i),
          child:Text(book.unlocked.contains(i)?'Seç':'10 altın')),
    ),
    TextButton(onPressed:(){ Navigator.pop(c);tasks(); },child:const Text('Altın kazan')),
  ]);

  void badges([bool medals=false])=>sheet(medals?'Rozet':'Başarılarım',(c)=>[
    Text('Seviye ${book.level}  ·  ${book.points} XP  ·  Her tur +10 XP'),
    const SizedBox(height:12),
    SectionCard(child:Column(children:[
      for(int i=0;i<book.badges.length;i++) ListTile(
        leading:book.badges[i].$2?art('medal',width:30):const Icon(Icons.lock_outline,color:muted),
        title:Text(book.badges[i].$1,style:heavy(16)),
        subtitle:Text(['Bir tur tamamla','Üç farklı oyun oyna','Altı oyunu da dene',
          'On tur tamamla','İlk anını yaz','Çılgın Uçuş’ta 5 yıldız topla'][i]),
      ),
    ])),
  ]);

  Future<void> addMoment() async {
    final entry = await showDialog<String>(context:context,builder:(c){
      String draft='';
      return AlertDialog(title:const Text('Yeni an'),content:TextField(autofocus:true,maxLength:240,
        minLines:2,maxLines:5,onChanged:(s)=>draft=s,
        decoration:const InputDecoration(hintText:'Bugünden ne hatırlamak istersin?')),
        actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('İptal')),
          FilledButton(onPressed:()=>Navigator.pop(c,draft.trim()),child:const Text('Kaydet'))]);
    });
    if (mounted && entry!=null) book.addMoment(entry);
  }

  void moments()=>sheet('Benim Anlarım',(c)=>[
    const Text('Anların sadece bu cihazda saklanır.'),
    const SizedBox(height:14),
    FilledButton.icon(onPressed:addMoment,icon:const Icon(Icons.add),label:const Text('An ekle')),
    for(int i=0;i<book.moments.length;i++) ListTile(title:Text(book.moments[i]),
      trailing:IconButton(icon:const Icon(Icons.delete_outline),tooltip:'Anı sil',onPressed:() async{
        if(await confirm('Bu an silinsin mi?')&&mounted) book.deleteMoment(i);
      })),
  ]);

  Future<bool> confirm(String title) async => await showDialog<bool>(context:context,
    builder:(c)=>AlertDialog(title:Text(title),actions:[
      TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Vazgeç')),
      FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Sil')),
    ]))??false;

  void action(int i){
    switch(i){
      case 0: info('VIP Merkezi','Bu sürümde ücretli üyelik yok. Oyun başarılarınla rozet kazanabilirsin.',action:()=>badges(true),label:'Rozetlerim');
      case 1: shop();
      case 2: info('Aile','Çevrimiçi aile özelliği henüz açık değil. Aynı telefonda grup oyunlarını deneyebilirsiniz.',action:table,label:'Masa oyunları');
      case 3: info('Ajans','Ajans kaydı bu sürümde kapalı.');
      case 4: moments();
      case 5: badges();
      case 6: info('Beni kim ziyaret etti','Profilin bu önizlemede diğer kullanıcılara açık değil.');
      case 7: invite();
      case 8: copyId();
      case 9: badges(true);
    }
  }

  void settings() => sheet('Ayarlar',(c)=>[
    ListTile(title:Text(displayName,style:heavy(18)),subtitle:Text(widget.account.isDemo?
      'Bu cihazdaki misafir profili':widget.account.email.isEmpty ? "Telefon hesabı" : widget.account.email),
      leading: Avatar(44,book.avatar),trailing:const Icon(Icons.edit_outlined),
      onTap:(){Navigator.pop(c);editName();}),
    ListTile(leading:const Icon(Icons.shield_outlined),title:const Text('Güvenlik ve gizlilik'),
      onTap:(){Navigator.pop(c);info('Güvenlik ve gizlilik',
        'ID, altınlar, skorlar ve anlar bu cihaza özeldir. Uygulama verilerini temizlersen bu kayıtlar silinir. Şifreni ve kişisel bilgilerini kimseyle paylaşma.');}),
    ListTile(leading:const Icon(Icons.flag_outlined),title:const Text('Sorun bildir'),
      onTap:(){Navigator.pop(c);report();}),
    ListTile(leading:const Icon(Icons.info_outline),title:const Text('BAYLO hakkında'),
      subtitle:const Text('0.8.0'),onTap:(){Navigator.pop(c);showAboutDialog(context:context,applicationName:'BAYLO',applicationVersion:'0.8.0',applicationIcon:const Avatar(44,0));}),
    ListTile(leading:const Icon(Icons.logout),title:const Text('Çıkış yap'),
      onTap:busy?null:(){Navigator.pop(c);logout();}),
  ]);

  Widget messages()=>Padding(padding:const EdgeInsets.all(18),child:Column(
    crossAxisAlignment:CrossAxisAlignment.stretch, children:[
      Row(children:[
        Expanded(child:Text('Mesaj',style:heavy(28))),
        if(book.inbox.isNotEmpty) IconButton(tooltip:'Bildirimleri temizle',icon:const Icon(Icons.delete_outline),
          onPressed:() async {if(await confirm('Bildirimler silinsin mi?')&&mounted) book.clearInbox();}),
      ]),
      const SizedBox(height:16),
      if (book.inbox.isEmpty) SectionCard(child:Padding(padding: const EdgeInsets.symmetric(vertical:40,horizontal:20),
        child:Column(children:[
          const Icon(Icons.mark_email_unread_rounded,size:60,color:bayloOrange),
          const SizedBox(height:18),Text('Henüz mesaj yok',style:heavy(21)),
          const SizedBox(height:9),const Text('Oyun ve görev bildirimlerini burada göreceksin.',textAlign:TextAlign.center),
        ]))),
      for(final message in book.inbox) Padding(padding:const EdgeInsets.only(bottom:8),
        child: SectionCard(child:ListTile(leading:art('win',width:36),
            title:Text('BAYLO',style:heavy(15)),subtitle:Text(message)))),
      const SizedBox(height:12),
      const Text('Özel mesajlaşma bu sürümde kapalı.',textAlign:TextAlign.center,style:TextStyle(color:muted)),
    ]));

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable:book,builder:(context,_) {
    final pages = [
      Lobby(book:book,play:play,ranking:ranking,tasks:tasks,table:table,
        filter:listing, onFilter:(value)=>setState(()=>listing=value),
        friends:()=>info('Çevrimiçi Arkadaşlar','Arkadaşlarına bir masa kodu göndererek sesli sohbet edebilirsin.',action:()=>select(1),label:'Sohbete git')),
      PartyPage(create:(g)=>enterParty(g),join:()=>enterParty(null)),
      messages(),
      _Explore(play:play),
      Profile(name:displayName,book:book,edit:editName,copyId:copyId,settings:settings,onAction:action),
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:const SystemUiOverlayStyle(statusBarColor:Colors.transparent,
        statusBarIconBrightness:Brightness.light,systemNavigationBarColor:paper,
        systemNavigationBarIconBrightness:Brightness.dark),
      child:Scaffold(
        body: SafeArea(top:false,bottom:false,child:Align(alignment: Alignment.topCenter,child:ConstrainedBox(
          constraints:const BoxConstraints(maxWidth:550),child:SingleChildScrollView(
            key:PageStorageKey<int>(tab),controller:scroll[tab],child:Column(children:[
                Stage(avatar:book.avatar,coins:book.coins,profile:()=>select(4),wallet:wallet,events:events),
                if (widget.storage==null || book.storageFailed) const Padding(padding: EdgeInsets.all(8),
                  child: Text('Kayıt alanı açılamadı. Bu oturumdaki ilerleme geçici.',textAlign:TextAlign.center)),
                pages[tab],
              ]))))),
        bottomNavigationBar:Align(alignment:Alignment.bottomCenter,heightFactor:1,
          child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:550),
            child:SocialTemplateNavigation(index:tab,unread:book.unread,onTap:select))),
      ));
  });
}

class _Explore extends StatefulWidget {
  final ValueChanged<Game> play;
  const _Explore({required this.play});
  @override
  State<_Explore> createState()=>_ExploreState();
}

class _ExploreState extends State<_Explore> {
  String search='';
  String normalize(String s)=>s.replaceAll('İ','i').replaceAll('ı','i').toLowerCase();
  @override
  Widget build(BuildContext context){
    final games=Game.values.where((g)=>normalize(g.title).contains(search));
    return Padding(padding:const EdgeInsets.all(16),child: Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('Keşfet',style:heavy(28)),
      const SizedBox(height:14),
      TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Oyun ara'),
        onChanged:(s)=>setState(()=>search=normalize(s.trim()))),
      const SizedBox(height:16),
      if(search.isEmpty) Press('3D Ana Meydan',()=>Navigator.push(context,
        MaterialPageRoute<void>(builder:(_)=>const PlazaPage())), Container(
          padding:const EdgeInsets.all(20),margin:const EdgeInsets.only(bottom:16),
          decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),
            gradient:const LinearGradient(colors:[Color(0xff5323af),Color(0xffc435ab),Color(0xffff9a83)]),
            border:Border.all(color:const Color(0xffffc24a),width:2.5)),
          child:Row(children:[
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('3D Ana Meydan',style:heavy(23,Colors.white)),const SizedBox(height:8),
              const Text('Karakterini seç ve meydanda dolaş.',style:TextStyle(color:Colors.white)),
              const SizedBox(height:14),Text('Meydana git  ›',style:heavy(17,cream)),
            ])),
            const Avatar(84,0),
          ]))),
      if(games.isEmpty) const Text('Bu isimde bir oyun bulunamadı.'),
      for(final g in games) Padding(padding:const EdgeInsets.only(bottom:9),
        child:SectionCard(child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:10,vertical:6),
          leading:art(g.name,width:70),title:Text(g.title,style:heavy(16)),subtitle:Text(g.players),
          trailing:const Icon(Icons.chevron_right),onTap:()=>widget.play(g)))),
    ]));
  }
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
    TextField(controller: target, maxLength: 128, decoration: const InputDecoration(labelText: 'Kullanıcı ID (varsa)')),
    TextField(controller: note, maxLength: 1000, maxLines: 3, decoration: const InputDecoration(labelText: 'Sorunun açıklaması'), onChanged: (_) => setState(() {})),
    const Text('Şifre, telefon numarası veya özel bilgi paylaşma.'),
  ])), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
    FilledButton(onPressed: note.text.trim().length >= 10 ? () => Navigator.pop(context, {'category':category,'target':target.text.trim(),'note':note.text.trim()}) : null, child: const Text('Gönder'))]);
}
