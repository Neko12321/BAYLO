import 'package:flutter/material.dart';
import 'baylo_visuals.dart';
import 'progress.dart';

class Lobby extends StatefulWidget {
  final ProgressBook book;
  final ValueChanged<Game> play;
  final VoidCallback ranking, tasks, friends, table;
  const Lobby({super.key, required this.book, required this.play, required this.ranking,
    required this.tasks, required this.friends, required this.table});
  @override
  State<Lobby> createState() => _LobbyState();
}

class _LobbyState extends State<Lobby> {
  Listing filter = Listing.recent;
  static const tabs = ['Son Oynananlar','En Popüler','Çok Oynanan','Yeni'];
  static const symbols = [Icons.access_time_filled_rounded, Icons.local_fire_department_rounded,
      Icons.people_alt_rounded, Icons.star_rounded];

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final u = constraints.maxWidth / 707;
    final games = widget.book.games(filter);
    Widget action(String icon,String label,String note,VoidCallback onTap) =>
      Expanded(child: Press(label.replaceAll('\n',' '), onTap,
        Padding(padding: EdgeInsets.symmetric(horizontal: 5*u),child: Column(children: [
          SizedBox(height: 97*u, child: Stack(children: [
            art(icon, height: 95*u,width: 112*u),
            if (icon=='task' && !widget.book.hasReward)
              Positioned(top:0,right:3*u,child: Container(decoration: const BoxDecoration(
                color:paper,shape:BoxShape.circle), height:26*u,width:26*u)),
            if (icon=='friends') Positioned(bottom:0,right:0,
              child: Container(width:24*u,height:26*u,decoration: const BoxDecoration(
                color:paper,shape:BoxShape.circle), child: Center(child: Container(
                  height:16*u,width:16*u,decoration: const BoxDecoration(color:Color(0xffbebacf),shape: BoxShape.circle))))),
          ])),
          SizedBox(height: 4*u),
          SizedBox(height: 58*u, child: Column(mainAxisAlignment:MainAxisAlignment.start,children:[
            Flexible(flex:note.isNotEmpty?1:2,child: fitText(label,24.5*u)),
            if(note.isNotEmpty) Flexible(child: Padding(padding: EdgeInsets.only(top:3*u),
              child:fitText(note,19.5*u,color: muted))),
          ])),
        ]))));
    Widget divider()=>SizedBox(height: 90*u,child: const VerticalDivider(color:Color(0xffe5e2ee),width:1));
    return Column(children:[
      SizedBox(height:10*u),
      Padding(padding:EdgeInsets.symmetric(horizontal:14*u),
        child: Row(children:[
          action('cup','Sıralama','Kişisel rekorlar',widget.ranking),
          divider(),
          action('task','Görev','',widget.tasks),
          divider(),
          action('friends','Çevrimiçi\nArkadaşlar','',widget.friends),
        ])),
      SizedBox(height:31*u),
      Padding(padding: EdgeInsets.symmetric(horizontal:26*u),
        child: Row(children:[
          Expanded(child:fitText('Oyunlar',49*u,alignment:Alignment.centerLeft)),
          Press('Masa oyunları',widget.table,
            Container(width:282*u,height:66*u,decoration: capsule(color:cream),
              child: Row(mainAxisAlignment:MainAxisAlignment.center,children:[
                art('pad',width:43*u),
                SizedBox(width:9*u),
                Flexible(child:fitText('Masa Oyunları',22*u,color:brown)),
                Icon(Icons.chevron_right_rounded,size:31*u,color:const Color(0xffc17a3b)),
              ]))),
        ])),
      SizedBox(height:15*u),
      SizedBox(height:56*u,child:ListView.separated(
        scrollDirection:Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal:26*u),
        itemCount:tabs.length,
        separatorBuilder:(_,__)=>SizedBox(width:9*u),
        itemBuilder:(context,i){
          final active = filter.index==i;
          final color = active?Colors.white:muted;
          return Press(tabs[i],(){
            setState(()=>filter=Listing.values[i]);
            Scrollable.ensureVisible(context,alignment: .5, duration: const Duration(milliseconds:250));
          },AnimatedContainer(duration:const Duration(milliseconds:180),
            width: [218,162,177,113][i]*u,
            decoration: capsule(color: active ? bayloOrange : lilac),
            padding:EdgeInsets.symmetric(horizontal:12*u),
            child:Row(mainAxisAlignment: MainAxisAlignment.center, children:[
              Icon(symbols[i],size:29*u,color:color),
              SizedBox(width:6*u),
              Flexible(child:fitText(tabs[i],21*u,color:color)),
            ])),selected:active);
        })),
      SizedBox(height:12*u),
      Padding(padding:EdgeInsets.symmetric(horizontal:21*u),
        child:Column(children:[
          for(int i=0;i<games.length;i+=2) Row(children:[
            for(final game in games.skip(i).take(2)) Expanded(
              child:Press(game.title,()=>widget.play(game),
                AspectRatio(aspectRatio:331/262,child:art(game.name,fit:BoxFit.fill)),
                key:ValueKey(game))),
          ]),
        ])),
      SizedBox(height:10*u),
    ]);
  });
}

class Profile extends StatelessWidget {
  final String name;
  final ProgressBook book;
  final VoidCallback edit, copyId, settings;
  final ValueChanged<int> onAction;
  const Profile({super.key,required this.name,required this.book,required this.edit,
    required this.copyId,required this.settings,required this.onAction});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder:(context, constraints) {
    final u = constraints.maxWidth/707;
    final xp = book.points%100;
    final tiles = [
      ('vip','VIP\nMerkezi'),('shop','Mağaza'),('family','Aile'),('agency','Ajans')
    ];
    final rows = [
      ('moments','Benim Anlarım','${book.moments.length}'),
      ('win','Başarılarım','${book.badgeCount}/${book.badges.length}'),
      ('visit','Beni kim ziyaret etti','0'),
      ('invite','Arkadaşları Davet Et',''),
      ('id','Özel ID','${book.localId}'),
      ('medal','Rozet','${book.badgeCount}'),
    ];
    return Padding(padding:EdgeInsets.fromLTRB(26*u,20*u,26*u,16*u),child: Column(children:[
      Row(children:[
        Press('Profili düzenle',edit,Stack(children:[
          Avatar(162*u,book.avatar),
          Positioned(right:0,bottom:0,child:Container(width:47*u,height:47*u,
            decoration:const BoxDecoration(shape:BoxShape.circle,color:Colors.white,
              boxShadow:[BoxShadow(color:Color(0x28000000),blurRadius:5,offset:Offset(0,2))]),
            child: Icon(Icons.edit_rounded,size:26*u,color:const Color(0xffb89077)))),
        ])),
        SizedBox(width:26*u),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(children:[
            Expanded(child:Press('Kullanıcı adını değiştir',edit,
              Text(name,maxLines:1,overflow:TextOverflow.ellipsis,style:heavy(41*u)))),
            Press('Ayarlar',settings, SizedBox(width:55*u,height:56*u,
              child:Icon(Icons.settings_outlined,size:35*u,color:muted))),
          ]),
          Press('Kimliği kopyala',copyId,SizedBox(height:52*u,child: Row(children:[
            Flexible(child:fitText('ID: ${book.localId}',27*u,color:muted)),
            SizedBox(width:10*u),Icon(Icons.copy_rounded,color:muted,size:28*u),
          ]))),
          SizedBox(height:14*u),
          Press('Seviye ve başarılar',()=>onAction(5),Row(children:[
            Container(width:132*u,height:43*u,decoration:capsule(color:const Color(0xffffe4a3)),
              child:Row(children:[
                ClipOval(child:art('level',width:47*u)), SizedBox(width:6*u),
                Expanded(child:fitText('Lv.${book.level}',26*u,color:brown)),SizedBox(width:10*u),
              ])),
            SizedBox(width:14*u),
            Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(80),
              child:LinearProgressIndicator(value:xp/100,minHeight:18*u,color:bayloOrange,
                backgroundColor:const Color(0xffeae9f2)))),
            SizedBox(width:14*u),fitText('$xp/100',23*u,color:muted),
          ])),
        ])),
      ]),
      SizedBox(height:31*u),
      Row(children:[
        for(int i=0;i<4;i++) ...[
          if (i!=0) SizedBox(width:19*u),
          Expanded(child: Press(tiles[i].$2.replaceAll('\n',' '),()=>onAction(i),
            Container(height:160*u,decoration:BoxDecoration(color:const Color(0xfffff4e4),
                borderRadius:BorderRadius.circular(28*u)),
              child:Column(children:[
                SizedBox(height:11*u),art(tiles[i].$1,height:85*u,width:98*u),
                Expanded(child:Center(child:fitText(tiles[i].$2,23*u))),
                SizedBox(height:7*u),
              ])))),
        ],
      ]),
      SizedBox(height:32*u),
      SectionCard(child:Column(children:[
        for(int i=0;i<rows.length;i++) ...[
          if(i!=0) const Divider(height:1,indent:14,endIndent:14,color:Color(0xfff2f1f6)),
          Press(rows[i].$2,()=>onAction(i+4),SizedBox(height:95*u,
            child: Padding(padding:EdgeInsets.symmetric(horizontal:20*u),child:Row(children:[
              art(rows[i].$1,width:62*u,height:60*u),
              SizedBox(width:18*u),
              Expanded(child:fitText(rows[i].$2,27*u,alignment:Alignment.centerLeft)),
              SizedBox(width:8*u),
              if(rows[i].$3.isNotEmpty) fitText(rows[i].$3,24*u,color:muted),
              if(i==4) Padding(padding:EdgeInsets.only(left:8*u),
                  child:Icon(Icons.copy_rounded,color:muted,size:26*u)),
              SizedBox(width:7*u),
              Icon(Icons.chevron_right_rounded,color:muted,size:34*u),
            ])))),
        ],
      ])),
    ]));
  });
}
