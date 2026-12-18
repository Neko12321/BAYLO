import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'baylo_visuals.dart';

const partyChannel = MethodChannel('com.baylo.social/party');
const partyModes = {
  'yuzbir': ('101 Okey', '2–4 kişi', 'Seri veya çift aç'),
  'ludo': ('Ludo', '2–4 kişi', 'Zar at, piyonlarını taşı'),
  'okey': ('Klasik Okey', '2–4 kişi', 'Seri diz veya çifte git'),
  'chess': ('Satranç', '2 kişi', 'Rakibini mat et'),
  'draw': ('Çiz & Bil', '2–6 kişi', 'Çiz, tahmin et'),
  'mole': ('Köstebek Kim', '3–6 kişi', 'Gizli kelime'),
  'cards': ('Batak', '4 kişi', 'Koz maça'),
  'song': ('Mikrofon Bende', '2–6 kişi', 'Şarkı söyle'),
  'bingo': ('Bingo', '2–6 kişi', 'Bir sıra tamamla'),
  'single': ('TEK', '2–6 kişi', 'Farklı olanı bul'),
};

class PartyPage extends StatelessWidget {
  final ValueChanged<String> create;
  final VoidCallback join;
  const PartyPage({super.key,required this.create,required this.join});

  @override
  Widget build(BuildContext context) => Padding(
    padding:const EdgeInsets.fromLTRB(14,6,14,16),
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[
        Expanded(child:fitText('Sesli Sohbet',27,alignment:Alignment.centerLeft)),
        IconButton(tooltip:'Nasıl oynanır?',onPressed:()=>showDialog<void>(
          context:context,builder:(c)=>AlertDialog(title:const Text('Sesli masa'),
            content:const SingleChildScrollView(child:Text('Bir masa aç ve davet kodunu arkadaşlarına gönder. Katılmak isteyenleri sen onaylarsın. Birlikte sohbet edebilir, istediğin zaman oyun seçebilirsin.\n\nMikrofon başlangıçta kapalı. Bir oyuncuyu susturmak için resmine dokun. Masa sahibi ayrıldığında sohbet biter.\n\nDoğrudan bağlantı kullandığın için ağ adresin diğer oyuncular tarafından görülebilir. Kodu yalnızca güvendiğin kişilerle paylaş.')),
            actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Anladım'))])),
          icon:const Icon(Icons.help_outline_rounded,color:muted)),
      ]),
      const SizedBox(height:8),
      Press('Sesli masa aç',()=>create('draw'),Container(
        clipBehavior:Clip.antiAlias,
        decoration:BoxDecoration(borderRadius:BorderRadius.circular(19),
          border:Border.all(color:const Color(0xffffbf3d),width:2.5),
          gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
            colors:[Color(0xff421690),Color(0xff941fba),Color(0xffec417b)])),
        child:AspectRatio(aspectRatio:2.86,child:Stack(fit:StackFit.expand,children:[
          Align(alignment:Alignment.centerRight,child:FractionallySizedBox(widthFactor:.50,heightFactor:1,
            child:ShaderMask(blendMode:BlendMode.dstIn,shaderCallback:(r)=>const LinearGradient(
              colors:[Colors.transparent,Colors.white],stops:[0,.32]).createShader(r),
              child:art('party',fit:BoxFit.cover)))),
          FractionallySizedBox(widthFactor:.58,alignment:Alignment.centerLeft,
            child:Padding(padding:const EdgeInsets.fromLTRB(14,11,0,11),child:FittedBox(
              fit:BoxFit.contain,alignment:Alignment.centerLeft,child:Column(
                crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text('Arkadaşlarınla',style:heavy(19,Colors.white)),
                  Text('sohbet et,',style:heavy(19,Colors.white)),
                  Text('oyun oyna!',style:heavy(26,const Color(0xffffe653))),
                ])))),
        ])))),
      const SizedBox(height:13),
      Row(children:[
        Expanded(child:FilledButton.icon(
          style:FilledButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:8)),
          onPressed:()=>create('draw'),icon:const Icon(Icons.add_rounded,size:21),
          label:fitText('Masa aç',16,color:const Color(0xff511b00)))),
        const SizedBox(width:9),
        Expanded(child:FilledButton.icon(
          style:FilledButton.styleFrom(backgroundColor:lilac,padding:const EdgeInsets.symmetric(horizontal:8)),
          onPressed:join,icon:const Icon(Icons.key_rounded,color:ink,size:20),label:fitText('Kodla katıl',15))),
      ]),
      const SizedBox(height:18),
      Text('Sesli oyunlar',style:heavy(21)),
      const SizedBox(height:9),
      SectionCard(child:Column(children:[
        for(final m in partyModes.entries)...[
          if(m.key!=partyModes.keys.first)const Divider(height:1,indent:75,color:paper),
          Press('${m.value.$1} masası aç',()=>create(m.key),Padding(
            padding:const EdgeInsets.symmetric(vertical:8,horizontal:10),
            child:Row(children:[
              SizedBox(width:57,height:46,child:m.key=='draw'?
                DecoratedBox(decoration:BoxDecoration(
                  gradient:const LinearGradient(colors:[Color(0xff6539de),Color(0xffdb59d6)]),
                  border:Border.all(color:const Color(0xffffc351),width:2),borderRadius:BorderRadius.circular(10)),
                  child:const Icon(Icons.palette_rounded,size:32,color:Colors.white)):
                art(m.key)),
              const SizedBox(width:10),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                fitText(m.value.$1,16),
                const SizedBox(height:4),fitText(m.value.$3,12,color:muted),
              ])),
              const SizedBox(width:4),
              Container(decoration:capsule(color:cream),padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),
                child:Text(m.value.$2,style:heavy(12,brown))),
              const Icon(Icons.chevron_right_rounded,size:18,color:muted),
            ]))),
        ],
      ])),
    ]));
}

class PartyDialog extends StatefulWidget {
  final String? game;
  const PartyDialog({super.key,this.game});
  @override
  State<PartyDialog> createState()=>_PartyDialogState();
}

class _PartyDialogState extends State<PartyDialog> {
  late final field = TextEditingController(text:widget.game==null?'':'Oyun gecesi');
  @override
  void dispose(){field.dispose();super.dispose();}
  @override
  Widget build(BuildContext context) {
    final mode=partyModes[widget.game];
    final join=mode==null;
    final input=field.text.trim();
    final code=input.toUpperCase().replaceAll(RegExp(r'[\s-]'),'');
    final valid=join?RegExp(r'^[A-HJ-NP-Z2-9]{12}$').hasMatch(code):input.length>=2;
    void send()=>Navigator.pop(context, join?code:input);
    return AlertDialog(insetPadding:const EdgeInsets.symmetric(horizontal:20,vertical:20),
      title:Text(join?'Masaya katıl':'Sesli masa aç',style:heavy(22)),
      content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,
        mainAxisSize:MainAxisSize.min,children:[
          Text(mode==null?'Arkadaşının paylaştığı 12 karakterli davet kodunu gir.':
            '${mode.$1}  ·  ${mode.$2}\nOyuna başlamadan da sohbet edebilirsiniz.'),
          const SizedBox(height:16),
          TextField(key:const ValueKey('partyField'),controller:field,maxLength:join?16:28,
            autocorrect:false,enableSuggestions:false,textCapitalization:join?TextCapitalization.characters:TextCapitalization.sentences,
            decoration:InputDecoration(labelText:join?'Davet kodu':'Masa adı',hintText:join?'ABCD EFGH JKLM':null),
            onChanged:(_)=>setState((){}),onSubmitted:(_){if(valid)send();}),
          const Text('Mikrofonun kapalı başlar. Doğrudan bağlantıda diğer oyuncular IP adresini görebilir. Yalnızca tanıdıklarınla oyna.',
            style:TextStyle(fontSize:13,color:muted,height:1.35)),
        ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Vazgeç')),
        FilledButton(onPressed:valid?send:null,child:Text(join?'Katıl':'Masayı aç')),
      ]);
  }
}
