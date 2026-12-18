import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:live_audio_room/batak.dart';
import 'package:live_audio_room/baylo_auth.dart';
import 'package:live_audio_room/baylo_visuals.dart';
import 'package:live_audio_room/games.dart';
import 'package:live_audio_room/main.dart';
import 'package:live_audio_room/progress.dart';
import 'package:live_audio_room/party_page.dart';

Future<void> loadFonts() async {
  final folder='${Platform.environment["FLUTTER_ROOT"]}/bin/cache/artifacts/material_fonts';
  for(final family in ['Roboto','MaterialIcons']) {
    final font=FontLoader(family);
    final paths=family=='Roboto'?['$folder/Roboto-Regular.ttf','$folder/Roboto-Bold.ttf',
      '$folder/Roboto-Black.ttf']:['$folder/MaterialIcons-Regular.otf'];
    if(family=='Roboto'&&!File(paths.first).existsSync()){
      paths.addAll(['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf']);
    }
    for(final path in paths) {
      final file=File(path);
      if(file.existsSync())font.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await font.load();
  }
}

Future<void> snapshot(WidgetTester t, GlobalKey key, String name) async {
  if(Platform.environment['BAYLO_RENDER']!='yes')return;
  await t.runAsync(()async {
    await Future<void>.delayed(const Duration(milliseconds:450));
  });
  await t.pumpAndSettle();
  await t.runAsync(()async{
    final node=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image=await node.toImage(pixelRatio:2);
    final bytes=(await image.toByteData(format:ui.ImageByteFormat.png))!;
    final out=File('build/screens/$name.png');
    out.parent.createSync(recursive:true);
    out.writeAsBytesSync(bytes.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('Zero start, one-time daily claims, persistence and account isolation',()async{
    SharedPreferences.setMockInitialValues({});
    final storage=await SharedPreferences.getInstance();
    var day=DateTime(2026,12,17);
    final book=ProgressBook(storage,'one',clock:()=>day);
    expect([book.coins,book.count,book.level,book.badgeCount],[0,0,0,0]);
    book.claim(0);
    expect(book.coins,0);
    expect(book.equip(1),false);
    for(final game in [Game.bingo,Game.cards,Game.single]){
      book.complete(game,2);
    }
    expect(book.games(Listing.recent).first,Game.single);
    book.claim(0);
    book.claim(0);
    book.claim(1);
    expect(book.coins,15);
    expect(book.equip(1),true);
    expect(book.equip(1),true);
    expect(book.coins,5);
    final again=ProgressBook(storage,'one',clock:()=>day);
    expect(again.coins,5);
    expect(again.avatar,1);
    expect(again.points,30);
    expect(again.localId,book.localId);
    expect(ProgressBook(storage,'another').coins,0);
    day=day.add(const Duration(days:1));
    again.checkDay();
    expect(again.ready(0),false);
    again.complete(Game.cards,1);
    expect(again.ready(0),true);
    expect(again.coins,5);
  });

  test('Live rounds count once, survive restart and reset daily progress',()async{
    SharedPreferences.setMockInitialValues({});
    final storage=await SharedPreferences.getInstance();
    var day=DateTime(2026,12,17);
    final book=ProgressBook(storage,'member',clock:()=>day);
    for(final id in ['bogus','draw','draw','mole','cards']){book.onlineResult(id);}
    expect(book.points,40);
    expect(book.ready(1),true);
    final again=ProgressBook(storage,'member',clock:()=>day);
    expect(again.points,40);
    expect(again.drawings,2);
    expect(again.ready(1),true);
    day=day.add(const Duration(days:1));
    again.checkDay();
    expect(again.progress(1),0);
  });

  testWidgets('Invitation code is normalized before Android handoff',(t)async{
    String? invitation;
    await t.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(c)=>TextButton(
      onPressed:()async{invitation=await showDialog<String>(context:c,builder:(_)=>const PartyDialog());},
      child:const Text('Davet'))))));
    await t.tap(find.text('Davet'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('partyField')),'abcd efgh jk23');
    await t.pumpAndSettle();
    await t.tap(find.text('Katıl'));
    await t.pumpAndSettle();
    expect(invitation,'ABCDEFGHJK23');
  });

  test('Batak plays 52 legal unique cards across 13 tricks',(){
    for(int seed=0;seed<50;seed++) {
      final r=BatakRound(Random(seed));
      final played=<int>{};
      while(!r.finished) {
        for(int n=0;n<4;n++){
          final v=r.botCard();
          expect(r.legal,contains(v));
          expect(played.add(v),true);
          r.play(v);
        }
        r.collect();
      }
      expect(r.walked,13);
      expect(played.length,52);
      expect(r.hands.every((hand)=>hand.isEmpty),true);
    }
  });

  testWidgets('Cloud login requires a provider response and keeps canceled attempts out',(t)async{
    SharedPreferences.setMockInitialValues({});
    final platform=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var calls=0;
    platform.setMockMethodCallHandler(BayloAuth.channel,(call)async{
      if(call.method=='status')return {'cloud':true,'google':true,'phone':false};
      expect(call.method,'google');
      calls++;
      if(calls==1)throw PlatformException(code:'cancelled',message:'Google ile giriş iptal edildi.');
      return {'id':'firebase_mock','name':'Oyuncu','email':'test@example.invalid'};
    });
    addTearDown(()=>platform.setMockMethodCallHandler(BayloAuth.channel,null));
    t.view.devicePixelRatio=1;
    t.view.physicalSize=const Size(390,860);
    addTearDown(t.view.reset);
    final key=GlobalKey();
    await t.pumpWidget(RepaintBoundary(key:key,child:MyApp(storage:await SharedPreferences.getInstance())));
    await t.pumpAndSettle();
    expect(find.text('Şifremi unuttum'),findsOneWidget);
    expect(find.textContaining('yalnız bu cihazda'),findsNothing);
    await snapshot(t,key,'BAYLO-hesap');
    await t.tap(find.text('Google ile devam et'));
    await t.pumpAndSettle();
    expect(find.text('Oyunlar'),findsNothing);
    expect(find.text('Google ile giriş iptal edildi.'),findsOneWidget);
    await t.ensureVisible(find.text('Google ile devam et'));
    await t.pumpAndSettle();
    await t.tap(find.text('Google ile devam et'));
    await t.pumpAndSettle();
    expect(find.text('Oyunlar'),findsOneWidget);
    expect(calls,2);
  });

  testWidgets('Cloud email registration needs confirmation before entering the lobby',(t)async{
    SharedPreferences.setMockInitialValues({});
    final platform=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    platform.setMockMethodCallHandler(BayloAuth.channel,(call)async{
      calls.add(call.method);
      if(call.method=='status')return {'cloud':true,'google':true,'phone':false};
      if(call.method=='register')return null;
      if(call.method=='login')return {'id':'firebase_mail_mock','name':'Oyuncu','email':'test@example.invalid'};
      throw PlatformException(code:'unexpected');
    });
    addTearDown(()=>platform.setMockMethodCallHandler(BayloAuth.channel,null));
    t.view.devicePixelRatio=1;
    t.view.physicalSize=const Size(390,860);
    addTearDown(t.view.reset);
    await t.pumpWidget(MyApp(storage:await SharedPreferences.getInstance()));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('registerTab')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('email')),'test@example.invalid');
    await t.enterText(find.byKey(const ValueKey('name')),'Oyuncu');
    await t.enterText(find.byKey(const ValueKey('password')),'example-password');
    await t.tap(find.byKey(const ValueKey('submit')));
    await t.pumpAndSettle();
    expect(find.text('Oyunlar'),findsNothing);
    expect(find.textContaining('hesabını doğrulayıp'),findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('password')),'example-password');
    await t.tap(find.byKey(const ValueKey('submit')));
    await t.pumpAndSettle();
    expect(find.text('Oyunlar'),findsOneWidget);
    expect(calls,['status','register','login']);
  });

  testWidgets('Only a valid SMS challenge can unlock the account',(t) async {
    SharedPreferences.setMockInitialValues({});
    final platform=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final called=<String>[];
    platform.setMockMethodCallHandler(BayloAuth.channel,(call)async{
      called.add(call.method);
      if(call.method=='status') return {'cloud':true,'google':true,'phone':true};
      if(call.method=='verify') throw PlatformException(code:'otp',message:'Kod geçersiz');
      return null;
    });
    addTearDown(()=>platform.setMockMethodCallHandler(BayloAuth.channel,null));
    t.view.devicePixelRatio=1;
    t.view.physicalSize=const Size(390,850);
    addTearDown(t.view.reset);
    await t.pumpWidget(MyApp(storage:await SharedPreferences.getInstance()));
    await t.pumpAndSettle();
    expect(find.text('Oyunlar'),findsNothing);
    await t.tap(find.text('Telefon ile devam et'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('number')),'+90 500 000 0000');
    await t.tap(find.byKey(const ValueKey('submit')));
    await t.pumpAndSettle();
    expect(called.where((x)=>x=='send'),hasLength(1));
    await t.enterText(find.byKey(const ValueKey('code')),'57');
    await t.tap(find.byKey(const ValueKey('submit')));
    await t.pumpAndSettle();
    expect(called, isNot(contains('verify')));
    await t.enterText(find.byKey(const ValueKey('code')),'999999');
    await t.tap(find.byKey(const ValueKey('submit')));
    await t.pumpAndSettle();
    expect(find.text('Kod geçersiz'),findsOneWidget);
    expect(find.text('Oyunlar'),findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  for(final width in [360.0,320.0,412.0]){
    testWidgets('Lobby and profile on $width pt', (t) async {
      SharedPreferences.setMockInitialValues({});
      final storage=await SharedPreferences.getInstance();
      final key=GlobalKey();
      final platform=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      platform.setMockMethodCallHandler(BayloAuth.channel,(call)async{
        if(call.method=='status')return {'cloud':false,'google':false,'phone':false};
        if(call.method=='register')return {'id':'device_preview','name':'Gezgin','email':'test@example.invalid'};
        throw PlatformException(code:'denied');
      });
      addTearDown(()=>platform.setMockMethodCallHandler(BayloAuth.channel,null));
      t.view.devicePixelRatio=1;
      t.view.physicalSize=Size(width,width==320?600:width*2.172);
      addTearDown(t.view.reset);
      await t.pumpWidget(RepaintBoundary(key:key,child:MyApp(storage:storage)));
      await t.pumpAndSettle();
      expect(find.text('Oyunlar'),findsNothing);
      expect(find.text('Google ile devam et'),findsOneWidget);
      if(width==360){
        await snapshot(t,key,'BAYLO-giris');
        await t.ensureVisible(find.text('Google ile devam et'));
        await t.pumpAndSettle();
        await t.tap(find.text('Google ile devam et'));
        await t.pumpAndSettle();
        expect(find.textContaining('Firebase bağlantısı'),findsOneWidget);
        expect(find.text('Oyunlar'),findsNothing);
        await t.ensureVisible(find.text('Telefon ile devam et'));
        await t.pumpAndSettle();
        await t.tap(find.text('Telefon ile devam et'));
        await t.pumpAndSettle();
        expect(t.widget<FilledButton>(find.byKey(const ValueKey('submit'))).onPressed,isNull);
        await t.tap(find.text('Girişe dön'));
        await t.pumpAndSettle();
      }
      await t.tap(find.byKey(const ValueKey('registerTab')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('name')),'Gezgin');
      await t.enterText(find.byKey(const ValueKey('email')),'test@example.invalid');
      await t.enterText(find.byKey(const ValueKey('password')),'sample-password');
      await t.ensureVisible(find.byKey(const ValueKey('submit')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('submit')));
      await t.pumpAndSettle();
      if(width==360)await snapshot(t,key,'BAYLO-oyunlar');
      expect(t.getTopLeft(find.byType(Stage)).dy,0);
      expect(find.text('Sohbet Odası'), findsNothing);
      expect(find.text('Oyunlar'),findsOneWidget);
      expect(t.getTopLeft(find.text('Benim').last).dy,greaterThan(t.view.physicalSize.height-85));
      expect(find.byKey(const ValueKey(Game.yuzbir)).hitTestable(),findsOneWidget);
      expect(find.text('0'),findsWidgets);
      expect(find.byKey(const ValueKey(Game.mole)),findsOneWidget);
      await t.tap(find.text('Sohbet').last);
      await t.pumpAndSettle();
      expect(find.text('Sesli Sohbet'),findsOneWidget);
      expect(find.text('Çiz & Bil'),findsOneWidget);
      expect(find.text('Tatlı Sohbet Ailesi'),findsNothing);
      if(width==360)await snapshot(t,key,'BAYLO-sohbet');
      await t.tap(find.text('Kodla katıl'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('partyField')),'ABC');
      await t.pumpAndSettle();
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton,'Katıl')).onPressed,isNull);
      await t.tap(find.text('Vazgeç'));
      await t.pumpAndSettle();
      await t.tap(find.text('Benim').last);
      await t.pumpAndSettle();
      expect(find.text('Gezgin').hitTestable(),findsOneWidget);
      expect(find.text('Lv.0'),findsOneWidget);
      expect(t.getTopLeft(find.byType(Stage)).dy,0);
      if(width==360)await snapshot(t,key,'BAYLO-profil');
      await t.tap(find.text('Mağaza').last);
      await t.pumpAndSettle();
      expect(find.text('10 altın'),findsNWidgets(3));
      Navigator.of(t.element(find.text("10 altın").first)).pop();
      await t.pumpAndSettle();
      await t.tap(find.text('Keşfet').last);
      await t.pumpAndSettle();
      expect(find.text('3D Ana Meydan'),findsOneWidget);
      expect(t.getTopLeft(find.byType(Stage)).dy,0);
      await t.tap(find.text('Mesaj').last);
      await t.pumpAndSettle();
      expect(find.text('Henüz mesaj yok'), findsOneWidget);
      expect(t.getTopLeft(find.byType(Stage)).dy,0);
      await t.tap(find.text('BAYLO').last);
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey(Game.mole)));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey(Game.mole)));
      await t.pumpAndSettle();
      expect(find.text('Sesli masada oyna'),findsOneWidget);
      expect(find.text('Bu cihazda oyna'),findsOneWidget);
      expect(t.takeException(),isNull);
    });
  }

  for (final g in Game.values){
    testWidgets('Open and start ${g.title}',(t)async{
      t.view.devicePixelRatio=1;
      t.view.physicalSize=const Size(340,700);
      addTearDown(t.view.reset);
      if (g.isBoard) {
        final opened=<String>[];
        await t.pumpWidget(MaterialApp(home:GamePage(game:g,best:0,finish:(_){},
          online:()=>opened.add('online'),practice:()=>opened.add('practice'),join:()=>opened.add('join'))));
        await t.pumpAndSettle();
        for (final title in ['Sesli masada oyna','Kodla katıl','Botlarla oyna']){
          await t.ensureVisible(find.text(title));await t.pumpAndSettle();
          await t.tap(find.text(title));await t.pumpAndSettle();
        }
        expect(opened,['online','join','practice']);
        expect(partyModes[g.name]?.$1,g.title);
        expect(t.takeException(),isNull);
        return;
      }
      await t.pumpWidget(MaterialApp(home:GamePage(game:g,best:0,finish:(_){})));
      await t.pumpAndSettle();
      await t.tap(find.text('Başla'));
      await t.pumpAndSettle();
      expect(find.text('Başla'),findsNothing);
      if(g==Game.single) {
        for(int i=0;i<10;i++){
          final all=t.widgetList<Icon>(find.descendant(of:find.byType(SectionCard),matching:find.byType(Icon))).toList();
          final odd=all.firstWhere((v)=>all.where((a)=>a.icon==v.icon).length==1);
          await t.tap(find.byWidget(odd));await t.pumpAndSettle();
        }
        expect(find.text('Tekrar oyna'),findsOneWidget);
      }
      if(g==Game.bingo) {
        await t.tap(find.text('Aynı telefonda iki kişi'));await t.pumpAndSettle();
        for(int i=0;i<36 && find.text('Top çek').evaluate().isNotEmpty;i++){
          await t.tap(find.text('Top çek'));await t.pumpAndSettle();
        }
        expect(find.text('Tekrar oyna'),findsOneWidget);
      }
      expect(t.takeException(),isNull);
    });
  }
}
