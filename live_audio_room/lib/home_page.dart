import 'dart:math';
import 'package:flutter/material.dart';
import 'live_page.dart';
import 'baylo_visuals.dart';

class RoomConnectPage extends StatefulWidget {
  final bool host;
  final String initialName;
  const RoomConnectPage({Key? key, required this.host, required this.initialName}) : super(key: key);
  @override
  State<RoomConnectPage> createState() => _RoomConnectPageState();
}
class _RoomConnectPageState extends State<RoomConnectPage> {
  static const configuredAppId = int.fromEnvironment('ZEGO_APP_ID');
  final appId = TextEditingController(text: configuredAppId > 0 ? configuredAppId.toString() : '');
  final userId = TextEditingController(text: 'baylo_' + List.generate(12, (_) => Random.secure().nextInt(10)).join());
  late final name = TextEditingController(text: widget.initialName);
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
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.host ? 'Oda oluştur' : 'Odaya katıl')), body: SafeArea(child: Form(key: formKey, child: ListView(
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
      FilledButton.icon(onPressed: busy ? null : () => enter(widget.host), icon: const Icon(Icons.headphones), label: Text(widget.host ? 'Test odası oluştur' : 'Test odasına katıl')),
      const SizedBox(height: 12),
      const Text('Mikrofon kapalı başlar. Oda kodunu ve tokenını herkese açık paylaşma. Token cihazda kalıcı saklanmaz. Bu test, güvenli sunucu tarafı oda yetkilendirmesinin yerine geçmez.'),
    ]))));
}

class HomePage extends StatefulWidget {
  final String name;
  const HomePage({super.key,required this.name});
  @override
  State<HomePage> createState()=>_HomePageState();
}
class _HomePageState extends State<HomePage> {
  int section=1,category=0;
  static const labels=['Bütün','Arkadaşlar','Müzik','Sohbet'];
  static const titles=['Arkadaş sohbeti','Müzik keyfi','Gece muhabbeti'];
  static const icons=['💬','🎵','🌙'];
  static const colors=[Color(0xffe87cac),Color(0xff8052df),Color(0xff478fc7)];
  void connect(bool host)=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>RoomConnectPage(host:host,initialName:widget.name)));
  @override
  Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.fromLTRB(16,12,16,24),children:[
    Row(children:[
      const Expanded(child:Text('Sohbet Odası',style:TextStyle(fontSize:28,fontWeight:FontWeight.w900,color:bayloInk))),
      IconButton(tooltip:'Oda koduyla katıl',onPressed:()=>connect(false),icon:const Icon(Icons.search_rounded,color:bayloInk,size:29)),
      IconButton.filled(style:IconButton.styleFrom(backgroundColor:bayloOrange,foregroundColor:Colors.white),tooltip:'Oda oluştur',onPressed:()=>connect(true),icon:const Icon(Icons.add_rounded)),
    ]),
    const SizedBox(height:12),
    Row(children:List.generate(3,(i)=>Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:ChoiceChip(
      label:Center(child:Text(['Benim','Öneri','Popüler'][i],style:TextStyle(fontWeight:FontWeight.w800,color:section==i?Colors.white:bayloInk))),
      selected:section==i,showCheckmark:false,selectedColor:bayloOrange,backgroundColor:const Color(0xffeeebf6),side:BorderSide.none,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(28)),onSelected:(_)=>setState(()=>section=i)))))),
    const SizedBox(height:14),
    BayloBanner(onTap:()=>connect(true)),
    const SizedBox(height:14),
    SizedBox(height:44,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:labels.length,separatorBuilder:(_,__)=>const SizedBox(width:7),itemBuilder:(_,i)=>ChoiceChip(
      label:Text(labels[i],style:TextStyle(color:category==i?Colors.white:bayloInk,fontWeight:FontWeight.w700)),selected:category==i,showCheckmark:false,selectedColor:bayloOrange,backgroundColor:const Color(0xffeeebf6),side:BorderSide.none,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(24)),onSelected:(_)=>setState(()=>category=i)))),
    const SizedBox(height:15),
    const Text('Davetli odalar',style:TextStyle(color:bayloInk,fontSize:20,fontWeight:FontWeight.w900)),
    const SizedBox(height:5),
    const Text('Canlı oda listesi henüz bağlı değil. Kodla katılabilir veya kendi test odanı açabilirsin.',style:TextStyle(color:Colors.black54,fontSize:12)),
    const SizedBox(height:12),
    if(section==0) const Padding(padding:EdgeInsets.symmetric(vertical:24),child:Center(child:Text('Henüz kayıtlı odan yok.'))),
    if(section==2) const Padding(padding:EdgeInsets.symmetric(vertical:24),child:Center(child:Text('Canlı popülerlik verisi henüz yok.'))),
    if(section==1) ...List.generate(3,(i)=>category==0||category==i+1?Container(margin:const EdgeInsets.only(bottom:12),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(20)),child:ListTile(
      contentPadding:const EdgeInsets.all(10),leading:BayloCover(emoji:icons[i],color:colors[i]),minLeadingWidth:70,title:Text(titles[i],style:const TextStyle(fontSize:17,fontWeight:FontWeight.w900,color:bayloInk)),subtitle:const Text('Oda teması · örnek'),
      trailing:const Icon(Icons.chevron_right_rounded,color:bayloOrange),onTap:()=>connect(true))):const SizedBox.shrink()),
    OutlinedButton.icon(onPressed:()=>connect(false),icon:const Icon(Icons.login_rounded),label:const Text('Oda koduyla katıl')),
  ]);
}
