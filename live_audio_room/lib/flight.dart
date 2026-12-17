import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'baylo_visuals.dart';

class Flight extends StatefulWidget {
  final void Function(int,String) finish;
  const Flight({super.key,required this.finish});
  @override
  State<Flight> createState()=>_FlightState();
}

class _FlightState extends State<Flight> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker ticker=createTicker(advance);
  final rng=math.Random();
  double y=.5, speed=0, target=.48, x=1.1;
  int stars=0;
  Duration previous=Duration.zero;
  bool started=false,ended=false,passed=false;
  static const gap=.19, planeX=.235;

  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }
  @override
  void dispose(){
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    super.dispose();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if(state!=AppLifecycleState.resumed) pause();
  }

  void pause() {
    if(ticker.isActive) setState(ticker.stop);
  }

  void tap(){
    if(ended)return;
    setState((){
      if(!ticker.isActive) {
        previous=Duration.zero;
        ticker.start();
        started=true;
      }
      speed=-.63;
    });
  }

  void advance(Duration elapsed) {
    if(!mounted||ended)return;
    final dt=((elapsed-previous).inMicroseconds/1000000).clamp(0.0,.04);
    previous=elapsed;
    speed+=1.85*dt;
    y+=speed*dt;
    x-=(.37+math.min(stars,16)*.012)*dt;
    if(y<.035||y>.965||((x-planeX).abs()<.103&&(y-target).abs()>gap-.024)){
      ticker.stop();
      ended=true;
      widget.finish(stars,'$stars yıldız topladın.');
      return;
    }
    if(!passed&&x<=planeX) {passed=true;stars++;}
    if(x<-.12){
      x=1.12;
      target=.28+rng.nextDouble()*.44;
      passed=false;
    }
    setState((){});
  }

  @override
  Widget build(BuildContext context) => Column(children:[
    Row(children:[
      const Icon(Icons.star_rounded,color:bayloOrange,size:32),
      const SizedBox(width:6),Text('$stars',style:heavy(22)),
      const Spacer(),
      IconButton(tooltip:'Duraklat',onPressed:ticker.isActive?pause:null,icon:const Icon(Icons.pause_rounded)),
    ]),
    const SizedBox(height:8),
    Press('Uçağı yükselt',tap,ClipRRect(borderRadius:BorderRadius.circular(22),
      child:AspectRatio(aspectRatio:.78,child:LayoutBuilder(builder:(c,size){
        final w=size.maxWidth,h=size.maxHeight;
        return DecoratedBox(decoration:const BoxDecoration(gradient:LinearGradient(
          begin:Alignment.topCenter,end:Alignment.bottomCenter,
          colors:[Color(0xff3896ff),Color(0xff94eaff),Color(0xffffeacc)])),
          child:Stack(clipBehavior:Clip.hardEdge,children:[
            Positioned(top:h*.09,right:w*.12,child:Icon(Icons.wb_sunny_rounded,size:w*.19,color:const Color(0xffffedaa))),
            for(int i=0;i<4;i++) Positioned(top:h*(.15+i*.22),
              left:w*((x*.3+i*.33)%1.3-.2),
              child:Icon(Icons.cloud_rounded,color:Colors.white30,size:w*.3)),
            for(final above in [true,false]) Positioned(
              left:w*(x-.078),width:w*.156,
              top:above?0:h*(target+gap),
              height:h*(above?target-gap:1-target-gap),
              child:DecoratedBox(decoration:BoxDecoration(
                borderRadius:BorderRadius.circular(80),color:const Color(0xffeaf5ff),
                border:Border.all(color:Colors.white,width:4))),
            ),
            if(!passed) Positioned(left:x*w-16,top:target*h-16,
              child:const Icon(Icons.star_rounded,color:Color(0xffffb000),size:32)),
            Positioned(left:planeX*w-22,top:y*h-22,child:Transform.rotate(angle:math.pi/2+speed*.48,
              child:const Icon(Icons.airplanemode_active_rounded,size:44,color:Color(0xffed3341)))),
            if(!ticker.isActive) Center(child:Container(padding:const EdgeInsets.all(13),
              decoration:capsule(color:Colors.white),child:Text(started?'Devam etmek için dokun':'Uçmak için dokun',style:heavy(16)))),
          ]));
      })))),
    const SizedBox(height:12),
    const Text('Yükselmek için dokun. Açıklıktan geçerek yıldızları topla.',textAlign:TextAlign.center),
  ]);
}
