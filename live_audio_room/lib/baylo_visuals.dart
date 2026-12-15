import 'package:flutter/material.dart';

const bayloInk = Color(0xff211844);
const bayloOrange = Color(0xffff9008);
const bayloPaper = Color(0xfff8f7fc);
const bayloGold = Color(0xffffce62);

class BayloStage extends StatelessWidget {
  final String name;
  final VoidCallback? onProfile;
  const BayloStage({super.key, required this.name, this.onProfile});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 118,
    child: Stack(fit: StackFit.expand, children: [
      const CustomPaint(painter: _StagePainter()),
      Padding(padding: const EdgeInsets.fromLTRB(18, 20, 18, 14), child: Row(children: [
        GestureDetector(onTap: onProfile, child: Container(
          width: 65, height: 65,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xffa2e8ff), Color(0xffb99bff)]), border: Border.all(color: bayloGold, width: 3)),
          child: const Center(child: Text('🐧', style: TextStyle(fontSize: 38))))),
        const SizedBox(width: 12),
        Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('BAYLO', style: TextStyle(color: Colors.white, fontSize: 29, fontWeight: FontWeight.w900, letterSpacing: 2)),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ])),
        Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), decoration: BoxDecoration(color: const Color(0xffffedc4), borderRadius: BorderRadius.circular(30)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.star_rounded, color: bayloOrange), SizedBox(width: 3), Text('Alpha', style: TextStyle(color: Color(0xff824318), fontWeight: FontWeight.w800))])),
      ])),
    ]),
  );
}
class _StagePainter extends CustomPainter {
  const _StagePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w=size.width,h=size.height;
    final rect=Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader=const LinearGradient(begin: Alignment.topCenter,end: Alignment.bottomCenter,colors:[Color(0xff510d53),Color(0xffac215b),Color(0xfff9e9f0)]).createShader(rect));
    for (var i=0;i<5;i++) {
      final d=i*9.0;
      final p=Path()..moveTo(0,d-32)..quadraticBezierTo(w/2,95-d,w,d-32)..lineTo(w,0)..lineTo(0,0)..close();
      canvas.drawPath(p,Paint()..color=Color.lerp(const Color(0xffa80c36),const Color(0xfff84665),i/5)!);
    }
    for (var side=0;side<2;side++) {
      canvas.save();
      if(side==1){canvas.translate(w,0);canvas.scale(-1,1);}
      final p=Path()..moveTo(0,0)..lineTo(w*.29,0)..quadraticBezierTo(w*.23,h*.65,0,h)..close();
      canvas.drawPath(p,Paint()..shader=const LinearGradient(colors:[Color(0xffb80939),Color(0xffff4969)]).createShader(rect));
      for(var i=0;i<4;i++){
        final p=Path()..moveTo(w*(.04+i*.05),0)..quadraticBezierTo(w*(.02+i*.02),h*.6,0,h);
        canvas.drawPath(p,Paint()..color=Colors.white.withOpacity(.08)..strokeWidth=8..style=PaintingStyle.stroke);
      }
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}
class BayloBanner extends StatelessWidget {
  final VoidCallback onTap;
  const BayloBanner({super.key, required this.onTap});
  @override
  Widget build(BuildContext context)=> Material(color: Colors.transparent,child: InkWell(
    borderRadius: BorderRadius.circular(22),onTap:onTap,
    child: Container(height:136,padding:const EdgeInsets.all(16),decoration:BoxDecoration(
      borderRadius:BorderRadius.circular(22),border:Border.all(color:bayloGold,width:2.5),
      gradient:const LinearGradient(colors:[Color(0xff5520a9),Color(0xffbe38bd),Color(0xfff47eb9)])),
      child: const Row(children:[
        Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Sesli odalarda',style:TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w900)),
          Text('Buluşalım!',style:TextStyle(color:Color(0xffffe284),fontSize:28,fontWeight:FontWeight.w900)),
          SizedBox(height:5),Text('Davetli test odası oluştur',style:TextStyle(color:Colors.white,fontSize:12)),
        ])),
        Text('🎧',style:TextStyle(fontSize:64)),
      ])),
  ));
}
class BayloCover extends StatelessWidget {
  final String emoji;
  final Color color;
  final double size;
  const BayloCover({super.key,required this.emoji,required this.color,this.size=70});
  @override
  Widget build(BuildContext context)=>Container(width:size,height:size,decoration:BoxDecoration(
    borderRadius:BorderRadius.circular(17),border:Border.all(color:bayloGold,width:3),
    gradient:RadialGradient(colors:[Color.lerp(color,Colors.white,.25)!,color]),
    boxShadow:[BoxShadow(color:color.withOpacity(.20),blurRadius:9,offset:const Offset(0,3))]),
    child:Center(child:Text(emoji,style:TextStyle(fontSize:size*.53))));
}
