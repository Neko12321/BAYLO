import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'batak.dart';
import 'baylo_visuals.dart';
import 'flight.dart';
import 'progress.dart';

typedef EndRound = void Function(int,String);

class GamePage extends StatefulWidget {
  final Game game;
  final int best;
  final ValueChanged<int> finish;
  final VoidCallback? online, practice, join;
  const GamePage({super.key,this.online,this.practice,this.join,required this.game,required this.best,required this.finish});
  @override
  State<GamePage> createState()=>_GamePageState();
}

class _GamePageState extends State<GamePage> {
  bool playing=false;
  String? result;
  late int best=widget.best;

  void done(int points,String summary) {
    if (!mounted || !playing) return;
    widget.finish(points);
    setState((){
      best=math.max(best,points);
      result=summary;
      playing=false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final g=widget.game;
    final Widget content;
    if(!playing) {
      content=Column(crossAxisAlignment: CrossAxisAlignment.stretch,children:[
        Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:310),
            child:AspectRatio(aspectRatio:331/262,child:art(g.name)))),
        const SizedBox(height:18),
        SectionCard(child: Padding(padding:const EdgeInsets.all(20),child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(result??g.players,style:heavy(21)),
            const SizedBox(height:10),
            Text(result==null?g.rules:'Tur tamamlandı   ·   +10 XP',style:const TextStyle(fontSize:16,height:1.4)),
            if(best>0) Padding(padding:const EdgeInsets.only(top:14),child:Text('En iyi skor  ·  $best',style:heavy(15,muted))),
          ]))),
        const SizedBox(height:20),
        if(widget.online!=null)...[
          FilledButton.icon(onPressed:widget.online,icon:const Icon(Icons.mic_rounded),label:const Text('Sesli masada oyna')),
          const SizedBox(height:8),
          if (g.isBoard)...[
            OutlinedButton.icon(onPressed:widget.join,icon:const Icon(Icons.key_rounded),label:const Text('Kodla katıl')),
            const SizedBox(height:8),
            OutlinedButton.icon(onPressed:widget.practice,icon:const Icon(Icons.smart_toy_rounded),label:const Text('Botlarla oyna')),
          ]else
            OutlinedButton(onPressed:()=>setState(()=>playing=true),child:Text(result==null?'Bu cihazda oyna':'Tekrar oyna')),
        ]else if(g.isBoard)
          FilledButton(onPressed:widget.practice,child:const Text('Botlarla oyna'))
        else
          FilledButton(onPressed:()=>setState(()=>playing=true),child:Text(result==null?'Başla':'Tekrar oyna')),
        if(result!=null) TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Oyunlara dön')),
      ]);
    } else {
      content=switch(g){
        Game.yuzbir || Game.okey || Game.chess || Game.ludo => throw StateError('Masa oyunları Android oyun ekranında başlar.'),
        Game.mole=>_Mole(done),
        Game.cards=>BatakBoard(finish:done),
        Game.bingo=>_Bingo(done),
        Game.single=>_Odd(done),
        Game.song=>_Song(done),
        Game.pilot=>Flight(finish:done),
      };
    }
    return Scaffold(appBar:AppBar(title:Text(g.title)),body:SafeArea(
      child:Align(alignment:Alignment.topCenter,child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:520),
        child:SingleChildScrollView(key:ValueKey(playing),padding:const EdgeInsets.all(18),child:content)))));
  }
}

class _Mole extends StatefulWidget {
  final EndRound finish;
  const _Mole(this.finish);
  @override
  State<_Mole> createState()=>_MoleState();
}

class _MoleState extends State<_Mole> {
  final rng=math.Random();
  late final secret=(['Kadıköy','Vapur','Ananas','Kütüphane','Kutup','Simit','Sahne',
    'Bisiklet','Deniz','Galata','Karpuz','Kamp','Penguen','Piyano','Bahçe','Fotoğraf']..shuffle()).first;
  int players=5, spy=0, current=0;
  bool visible=false;

  @override
  Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    if(current==0)...[
      Text('Kaç kişisiniz?',style:heavy(24)),
      const SizedBox(height:18),
      Wrap(spacing:9,runSpacing:8,children:[
        for(int n=3;n<=8;n++) ChoiceChip(label:Text('$n'),selected:n==players,onSelected:(_)=>setState(()=>players=n)),
      ]),
      const SizedBox(height:16),
      const Text('Her oyuncu gizlice kendi kartına baksın ve kartı kapatıp telefonu yanındakine versin. Bir kişiye kelime yerine köstebek rolü gelecek.'),
      const SizedBox(height:20),
      FilledButton(onPressed:()=>setState((){spy=1+rng.nextInt(players);current=1;}),child:const Text('Kartları dağıt')),
    ] else if(current<=players)...[
      Text('$current. oyuncu',style:heavy(24)),
      const SizedBox(height:20),
      SectionCard(color:visible?cream:lilac,child:Padding(padding:const EdgeInsets.all(22),
        child:Column(children:[
          Icon(visible?Icons.visibility_rounded:Icons.visibility_off_rounded,size:54,color:muted),
          const SizedBox(height:18),
          Text(visible?(current==spy?'Köstebek sensin!':secret):'Sadece sen bak',style:heavy(25),textAlign:TextAlign.center),
          const SizedBox(height:12),
          Text(visible?'Rolünü belli etmeden ipucu ver.':'Telefonu $current. oyuncuya verin.',textAlign:TextAlign.center),
        ]))),
      const SizedBox(height:18),
      FilledButton(onPressed:()=>setState((){if(visible)current++;visible=!visible;}),
        child:Text(visible?'Kartı gizle ve geç':'Kartımı göster')),
    ] else...[
      Text('Sence köstebek kim?',style:heavy(24)),const SizedBox(height:12),
      const Text('Herkes kelimeyi söylemeden bir ipucu versin. Birlikte karar verip bir oyuncuyu seçin.'),
      const SizedBox(height:16),
      for(int n=1;n<=players;n++) Padding(padding:const EdgeInsets.only(bottom:8),
        child:FilledButton.tonal(onPressed:()=>widget.finish(n==spy?1:0,
          '${n==spy?"Buldunuz!":"Köstebek kazandı."} Köstebek $spy. oyuncuydu. Kelime “$secret”.'),
          child:Text('$n. oyuncu'))),
    ]
  ]);
}

class _Bingo extends StatefulWidget {
  final EndRound finish;
  const _Bingo(this.finish);
  @override
  State<_Bingo> createState()=>_BingoState();
}

class _BingoState extends State<_Bingo> {
  static List<int> numbers()=>List.generate(36,(i)=>i+1)..shuffle();
  final deck=numbers();
  final cards=[numbers().take(16).toList(),numbers().take(16).toList()];
  final draws=<int>[];
  int players=0;
  bool line(List<int> c){
    bool has(int start,int step)=>List.generate(4,(i)=>c[start+i*step]).every(draws.contains);
    for(int n=0;n<4;n++){
      if(has(n*4,1)||has(n,4)) return true;
    }
    return has(0,5)||has(3,3);
  }
  void draw(){
    if(deck.isEmpty)return;
    setState(()=>draws.add(deck.removeLast()));
    final winners=[for(int i=0;i<players;i++)if(line(cards[i]))i+1];
    if(winners.isEmpty)return;
    widget.finish(37-draws.length,winners.length>1?'İki kart da tamamlandı. Berabere!':
        'Bingo! ${winners.first}. kart ${draws.length} topta tamamlandı.');
  }
  @override
  Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    if(players==0)...[
      Text('Kart sayısını seç',style:heavy(23)),const SizedBox(height:16),
      FilledButton(onPressed:()=>setState(()=>players=1),child:const Text('Tek başıma oyna')),
      const SizedBox(height:10),
      FilledButton.tonal(onPressed:()=>setState(()=>players=2),child:const Text('Aynı telefonda iki kişi')),
    ]else...[
      Row(children:[
        CircleAvatar(radius:30,backgroundColor:cream,child:Text(draws.isEmpty?'?':'${draws.last}',style:heavy(25,brown))),
        const SizedBox(width:10),
        Expanded(child:Text('${draws.length}/36',style:heavy(17))),
        FilledButton(onPressed:draw,child:const Text('Top çek')),
      ]),
      const SizedBox(height:12),
      if(draws.isNotEmpty) Text(draws.reversed.take(8).join('   ·   '),textAlign:TextAlign.center),
      for(int j=0;j<players;j++) ...[
        const SizedBox(height:14),
        Text('${j+1}. kart',style:heavy(17)),
        const SizedBox(height:6),
        SectionCard(child: Padding(padding:const EdgeInsets.all(9),child: Column(children:[
          for(int r=0;r<4;r++) Row(children:[
            for(final n in cards[j].skip(r*4).take(4)) Expanded(child:Container(
              margin:const EdgeInsets.all(3),height:players==2?34:54,alignment:Alignment.center,
              decoration:BoxDecoration(color:draws.contains(n)?bayloOrange:lilac,borderRadius:BorderRadius.circular(11)),
              child:Text('$n',style:heavy(17,draws.contains(n)?brown:ink)))),
          ]),
        ]))),
      ],
    ],
  ]);
}

class _Odd extends StatefulWidget {
  final EndRound finish;
  const _Odd(this.finish);
  @override
  State<_Odd> createState()=>_OddState();
}

class _OddState extends State<_Odd> {
  static const pairs=[
    (Icons.star_rounded,Icons.star_half_rounded),
    (Icons.favorite_rounded,Icons.heart_broken_rounded),
    (Icons.brightness_5_rounded,Icons.brightness_6_rounded),
    (Icons.face_rounded,Icons.sentiment_satisfied_rounded),
    (Icons.mail_rounded,Icons.drafts_rounded),
    (Icons.filter_vintage_rounded,Icons.local_florist_rounded),
    (Icons.directions_car_rounded,Icons.local_taxi_rounded),
    (Icons.coffee_rounded,Icons.local_cafe_outlined),
    (Icons.remove_circle_rounded,Icons.add_circle_rounded),
    (Icons.home_rounded,Icons.home_work_rounded),
  ];
  final rng=math.Random();
  int score=0, lives=3;
  int get side=>3+score~/4;
  late int odd=rng.nextInt(side*side);
  void pick(int i){
    if (i==odd) {score++;} else {lives--;HapticFeedback.lightImpact();}
    if(lives==0||score==10) {
      widget.finish(score,score==10?'Hepsini buldun!':'$score fark buldun.');
      return;
    }
    setState(()=>odd=rng.nextInt(side*side));
  }
  @override
  Widget build(BuildContext context){
    final pair=pairs[score];
    return Column(children:[
      Row(children:[
        Expanded(child:Text('Farklı olanı bul',style:heavy(20))),
        for(int i=0;i<3;i++)Icon(Icons.favorite_rounded,color:i<lives?Colors.pink:lilac),
      ]),
      const SizedBox(height:20),
      LinearProgressIndicator(value:score/10,minHeight:7,borderRadius:BorderRadius.circular(20),color:bayloOrange),
      const SizedBox(height:18),
      GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:side,
        crossAxisSpacing:8,mainAxisSpacing:8, children:[
          for(int i=0;i<side*side;i++) Press('${i+1}. simge',()=>pick(i),SectionCard(
            child:Padding(padding:const EdgeInsets.all(9),child:FittedBox(child:
              Icon(i==odd?pair.$2:pair.$1,color:const Color(0xff7753de)))))),
        ]),
      const SizedBox(height:16),Text('${score+1}. tur  /  10',style:heavy(16,muted)),
    ]);
  }
}

class _Song extends StatefulWidget {
  final EndRound finish;
  const _Song(this.finish);
  @override
  State<_Song> createState()=>_SongState();
}

class _SongState extends State<_Song> with WidgetsBindingObserver {
  final words=['Gece','Sen','Yol','Yağmur','Kalp','Güneş','Dünya','Deniz','Aşk','Rüya','Şehir','Bahar','Dans','Yaz','Ay']..shuffle();
  final scores=[0,0];
  int round=0, seconds=30;
  bool started=false;
  Timer? timer;

  @override
  void initState(){super.initState();WidgetsBinding.instance.addObserver(this);}
  @override
  void dispose(){WidgetsBinding.instance.removeObserver(this);timer?.cancel();super.dispose();}
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if(state!=AppLifecycleState.resumed&&timer!=null){
      timer?.cancel();
      setState(()=>timer=null);
    }
  }
  void start() {
    if(timer!=null)return;
    setState((){
      started=true;
      timer=Timer.periodic(const Duration(seconds:1),(t){
        if(!mounted){t.cancel();return;}
        setState((){
          seconds--;
          if(seconds<=0){t.cancel();timer=null;}
        });
      });
    });
  }

  void rate(bool yes) {
    timer?.cancel();
    timer=null;
    if(yes)scores[round%2]++;
    round++;
    if(round==6){
      final winner=scores.first==scores.last?'Berabere':'${scores.first>scores.last?1:2}. takım kazandı';
      widget.finish(scores.reduce(math.max),'$winner!  ${scores.first} – ${scores.last}');
      return;
    }
    setState((){seconds=30;started=false;});
  }

  @override
  Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text('1. takım   ${scores.first}  –  ${scores.last}   2. takım',style:heavy(20),textAlign:TextAlign.center),
    const SizedBox(height:18),
    SectionCard(color: cream,child:Padding(padding:const EdgeInsets.all(26),child:Column(children:[
      Text('${round%2+1}. takımın sırası   ·   ${round+1}/6',style:heavy(16,brown)),
      const SizedBox(height:22),
      Text(started?words[round]:'Hazır mısınız?',style:heavy(28,brown)),
      const SizedBox(height:18),
      Text(seconds>0?'$seconds sn':'Süre doldu!',style:heavy(22)),
    ]))),
    const SizedBox(height:16),
    const Text('Ekrandaki kelimenin geçtiği bir şarkı söyleyin. Karşı takım puana karar versin.'),
    const SizedBox(height:18),
    if(timer==null&&seconds>0) FilledButton(onPressed:start,child:Text(started?'Devam et':'Kelimeyi aç')),
    if(started)...[
      FilledButton(onPressed:()=>rate(true),child:const Text('Söyledi  +1')),
      TextButton(onPressed:()=>rate(false),child:const Text('Pas')),
    ],
  ]);
}
