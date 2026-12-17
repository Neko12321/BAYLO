import 'dart:math';
import 'package:flutter/material.dart';
import 'baylo_visuals.dart';

/// A single local round of koz maça. 0 is the human. A card is suit * 13
/// plus rank, with 2 as rank zero, ace as rank twelve and spades as suit 3.
class BatakRound {
  static const suits = ['♣','♦','♥','♠'];
  static const ranks = ['2','3','4','5','6','7','8','9','10','J','Q','K','A'];
  final hands = List.generate(4, (_) => <int>[]);
  final trick = <int>[];
  final wins = [0,0,0,0];
  int leader = 0;
  bool broken = false;

  BatakRound([Random? rng]) {
    final deck = List.generate(52,(i)=>i)..shuffle(rng);
    for (int i=0;i<4;i++) {
      hands[i].addAll(deck.sublist(i*13,i*13+13));
      hands[i].sort();
    }
  }

  bool get finished => walked == 13;
  int get walked => wins.reduce((a,b)=>a+b);
  int get turn => (leader+trick.length)%4;

  int strength(int card) {
    final suit = card ~/ 13;
    return (suit == 3 ? 26 : suit == trick.first ~/ 13 ? 13 : 0) + card%13;
  }

  int get highest => trick.reduce((a,b)=>strength(a)>strength(b)?a:b);
  int get winner => (leader+trick.indexOf(highest))%4;
  List<int> get legal {
    if (trick.length == 4 || finished) return [];
    final hand = hands[turn];
    if (trick.isEmpty) {
      final plain = hand.where((v)=>v<39).toList();
      return !broken && plain.isNotEmpty ? plain : hand.toList();
    }
    var options = hand.where((v)=>v~/13==trick.first~/13).toList();
    if (options.isEmpty) options = hand.where((v)=>v>=39).toList();
    if (options.isEmpty) return hand.toList();
    final higher = options.where((c)=>strength(c)>strength(highest)).toList();
    return higher.isEmpty?options:higher;
  }

  void play(int card) {
    if (!legal.contains(card)) throw ArgumentError('Geçersiz kart');
    hands[turn].remove(card);
    trick.add(card);
    if (card>=39) broken = true;
  }

  int botCard() {
    final options=legal;
    if (trick.isEmpty) {
      options.sort((a,b)=>(b%13).compareTo(a%13));
      return options.first;
    }
    options.sort((a,b)=>strength(a).compareTo(strength(b)));
    return options.first;
  }

  void collect() {
    if(trick.length!=4) throw StateError('El tamamlanmadı');
    leader=winner;
    wins[leader]++;
    trick.clear();
  }
}

class BatakBoard extends StatefulWidget {
  final void Function(int,String) finish;
  const BatakBoard({super.key,required this.finish});
  @override
  State<BatakBoard> createState()=>_BatakBoardState();
}

class _BatakBoardState extends State<BatakBoard> {
  final round=BatakRound();
  final seats=['Sen','Ada','Mert','Ece'];
  int target=0;
  bool get full => round.trick.length==4;
  void bots() {
    while(!round.finished&&!full&&round.turn!=0) {
      round.play(round.botCard());
    }
  }

  void next(){
    round.collect();
    if(round.finished) {
      final score=round.wins[0];
      widget.finish(score,score>=target?'Hedefe ulaştın! $score el aldın.':'$score el aldın. Hedefin $target eldi.');
    } else {
      setState(bots);
    }
  }

  Widget card(int v,{bool enabled=true,bool face=false}) {
    final suit = v~/13;
    final value = BatakRound.ranks[v%13]+BatakRound.suits[suit];
    return Opacity(opacity:enabled?1:.43,child:Container(
      width:face?54:46,height:face?69:60,alignment:Alignment.center,
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(9),
        border:Border.all(color:enabled?const Color(0xffffb132):Colors.white,width:1.6)),
      child: Text(value,style:heavy(18,suit==1||suit==2?const Color(0xffd22a48):ink))));
  }

  @override
  Widget build(BuildContext context) {
    final allowed=round.legal;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if (target>0) ...[
        Text('El ${round.walked+1}/13   ·   Hedef $target   ·   Koz ♠',style:heavy(18)),
        const SizedBox(height:12),
        SectionCard(color:const Color(0xff146456),child:Padding(padding:const EdgeInsets.all(14),
          child:Column(children:[
            Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
              for(int i=0;i<4;i++) Flexible(child:Text('${seats[i]}\n${round.wins[i]}',style:heavy(15,Colors.white),textAlign:TextAlign.center)),
            ]),
            const SizedBox(height:20),
            Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
              for(int i=0;i<4;i++) Flexible(child:Column(children:[
                Text(seats[(i+round.leader)%4],style:heavy(14,cream)),
                const SizedBox(height:6),
                if(i<round.trick.length) card(round.trick[i],face:true) else
                  Container(width:52,height:69,decoration:BoxDecoration(borderRadius:BorderRadius.circular(10),border:Border.all(color:Colors.white38))),
              ])),
            ]),
            const SizedBox(height:16),
            Text(full?'Eli alan  ·  ${seats[round.winner]}':'Sıra sende',style:heavy(17,Colors.white)),
          ]))),
        const SizedBox(height:16),
        if(full) FilledButton(onPressed:next,child:Text(round.walked==12?'Sonucu gör':'Sonraki el')),
      ] else ...[
        Text('Kaç el alırsın?',style:heavy(23)),
        const SizedBox(height:10),
        const Text('Elindeki kartlara bak ve hedefini seç. Diğer üç oyuncuyu bilgisayar yönetir.'),
        const SizedBox(height:14),
        Wrap(spacing:6,runSpacing:6,children:[
          for(int i=1;i<=13;i++) FilledButton(onPressed:()=>setState(()=>target=i),
            style:FilledButton.styleFrom(padding:EdgeInsets.zero,minimumSize:const Size(42,40)),child:Text('$i')),
        ]),
      ],
      const SizedBox(height:18),
      Text('Kartların',style:heavy(18)),
      const SizedBox(height:8),
      Wrap(spacing:5,runSpacing:6,children:[
        for(final v in round.hands.first)
          if(target>0&&allowed.contains(v)) Press('${BatakRound.ranks[v%13]}${BatakRound.suits[v~/13]}',
            ()=>setState((){round.play(v);bots();}),card(v))
          else card(v,enabled:target==0),
      ]),
      const SizedBox(height:16),
      const Text('Varsa aynı renkten daha yüksek bir kart at. O renk yoksa koz kullan. Maça kırılmadan önce başka rengin varsa onunla başla.',style:TextStyle(color:muted)),
    ]);
  }
}
