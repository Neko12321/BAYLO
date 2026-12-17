import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'baylo_auth.dart';
import 'baylo_visuals.dart';

enum StepKind { email, number, code, recover, confirm, recoveryCode, newPassword }

class AccountPage extends StatefulWidget {
  final BayloAuth auth;
  final ValueChanged<BayloAccount> onEnter;
  const AccountPage({super.key, required this.auth, required this.onEnter});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final form=GlobalKey<FormState>();
  final name=TextEditingController(),email=TextEditingController(),password=TextEditingController();
  final number=TextEditingController(text:'+90 '),code=TextEditingController();
  late final methods=BayloAuth.capabilities();
  StepKind step=StepKind.email;
  bool register=false,busy=false,hidden=true;
  Map<String,dynamic> features={};
  String? message;
  int wait=0;
  Timer? cooldown;
  BayloAccount? recovered;
  bool get cloud=>features['cloud']==true;
  bool get invalid=>features['invalid']==true;
  bool get hosted=>!invalid && !cloud && BayloAuth.configured;
  bool get phone=>step==StepKind.number||step==StepKind.code;
  bool get start=>step==StepKind.email;
  bool get pin=>step==StepKind.code||step==StepKind.confirm||step==StepKind.recoveryCode;

  @override
  void initState(){
    super.initState();
    methods.then((v){if(mounted)setState(()=>features=v);});
  }
  @override
  void dispose(){
    cooldown?.cancel();
    for(final c in [name,email,password,number,code]) { c.dispose(); }
    super.dispose();
  }

  void go(StepKind kind,{bool? signUp}){
    if(busy)return;
    if(phone && kind!=StepKind.code && features['phone']==true) widget.auth.platform('cancel');
    setState((){
      if(signUp!=null)register=signUp;
      step=kind; message=null; code.clear();password.clear();recovered=null;hidden=true;
    });
  }

  void startCountdown(){
    cooldown?.cancel();
    wait=60;
    cooldown=Timer.periodic(const Duration(seconds:1),(t){
      if(!mounted){t.cancel();return;}
      setState(()=>wait--);
      if(wait==0)t.cancel();
    });
  }
  Future<void> run({bool google=false,bool resend=false}) async {
    if(busy)return;
    if(!google&&!resend&&!(form.currentState?.validate()??false))return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState((){busy=true;message=null;});
    try {
      final flags=await methods;
      if(!mounted)return;
      if(flags['invalid']==true)throw const BayloAuthException('Hesap bağlantısı bozuk. Güncel BAYLO sürümünü yükle.');
      final mail=email.text.trim().toLowerCase();
      final username=name.text.trim();
      final pass=password.text;
      BayloAccount? user;
      if(google){
        if(flags['google']!=true)throw const BayloAuthException('Google girişi için BAYLO’nun Firebase bağlantısı henüz kurulmadı. E-postayla devam edebilirsin.');
        user=await widget.auth.platform('google');
      } else if (phone) {
        if(flags['phone']!=true)throw const BayloAuthException('SMS gönderimi bu sürümde kapalı. E-posta ile devam edebilirsin.');
        if(step==StepKind.number||resend){
          if(wait>0)return;
          user=await widget.auth.platform('send',{'phone':number.text.replaceAll(' ','')});
          if(mounted && user==null){step=StepKind.code;code.clear();startCountdown();}
        }else{
          user=await widget.auth.platform('verify',{'code':code.text});
        }
      }else if (flags['cloud']!=true && BayloAuth.configured) {
        switch(step) {
          case StepKind.email:
            user=register?await widget.auth.register(mail,pass,username):await widget.auth.login(mail,pass);
            if(user==null)step=StepKind.confirm;
          case StepKind.recover:
            await widget.auth.recover(mail);step=StepKind.recoveryCode;
          case StepKind.confirm:
            user=await widget.auth.verify(mail,code.text,false);
          case StepKind.recoveryCode:
            recovered=await widget.auth.verify(mail,code.text,true);step=StepKind.newPassword;
          case StepKind.newPassword:
            await widget.auth.changePassword(recovered!,pass);user=recovered;
          default:break;
        }
      }else if(step==StepKind.recover){
        await widget.auth.platform('reset',{'email':mail});
        message='Hesabın varsa yenileme bağlantısı e-postana gönderildi.';
        step=StepKind.email;
      }else{
        user=await widget.auth.platform(register?'register':'login',{'email':mail,'password':pass,'name':username});
        if(user==null && register && cloud){
          message='E-postandaki bağlantıyla hesabını doğrulayıp giriş yap.';
          register=false;
        }
      }
      if(!mounted)return;
      code.clear();password.clear();
      if(user!=null)widget.onEnter(user);
    } on BayloAuthException catch(e) {
      message=e.message;
    } on Object {
      message='İşlem tamamlanamadı. Tekrar dene.';
    } finally {
      if(mounted)setState(()=>busy=false);
    }
  }

  String get action=>switch(step){
    StepKind.number=>wait>0?'$wait sn sonra tekrar dene':'Kod gönder',
    StepKind.code||StepKind.confirm||StepKind.recoveryCode=>'Doğrula',
    StepKind.recover=>'E-posta gönder',
    StepKind.newPassword=>'Şifremi değiştir',
    StepKind.email=>register?'Kayıt Ol':'Giriş Yap',
  };

  Widget option(String title,Widget icon,VoidCallback tap)=>OutlinedButton(
    style:OutlinedButton.styleFrom(minimumSize:const Size(0,49),backgroundColor:Colors.white,
      side:const BorderSide(color:Color(0xffe4e0f2)),foregroundColor:ink),
    onPressed:busy?null:tap,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
      icon,const SizedBox(width:10),Flexible(child:fitText(title,15))]));

  @override
  Widget build(BuildContext context){
    final u=(MediaQuery.sizeOf(context).width/390).clamp(.8,1.2);
    final unavailable=phone&&features['phone']!=true;
    return AnnotatedRegion<SystemUiOverlayStyle>(value:SystemUiOverlayStyle.light.copyWith(
      statusBarColor:Colors.transparent,systemNavigationBarColor:paper,systemNavigationBarIconBrightness:Brightness.dark),
      child:Scaffold(body:SafeArea(top:false,child:SingleChildScrollView(
        padding:const EdgeInsets.only(bottom:24),
        child:Column(children:[
          SizedBox(height:171*u,child:Stack(alignment:Alignment.topCenter,children:[
            Positioned.fill(bottom:35*u,child:art('stage',fit:BoxFit.fill)),
            Positioned(bottom:0,child:Avatar(102*u,0)),
          ])),
          const SizedBox(height:8),Text('BAYLO',style:heavy(34).copyWith(letterSpacing:1.8)),
          const SizedBox(height:6),
          const Text('Sesini aç, oyuna katıl.',style:TextStyle(fontSize:15,fontWeight:FontWeight.w600,color:muted)),
          const SizedBox(height:22),
          Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:450),child:Padding(
            padding:const EdgeInsets.symmetric(horizontal:24),child:Form(key:form,child:Column(
              crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                if(start) Container(height:50,padding:const EdgeInsets.all(4),decoration:capsule(color:lilac),
                  child:Row(children:[for(final signup in [false,true]) Expanded(child:Press(
                    signup?'Kayıt Ol':'Giriş Yap',()=>go(StepKind.email,signUp:signup),
                    AnimatedContainer(duration:const Duration(milliseconds:170),
                      key: ValueKey(signup?'registerTab':'loginTab'),
                      decoration:capsule(color:signup==register?Colors.white:Colors.transparent),
                      alignment:Alignment.center,child:fitText(signup?'Kayıt Ol':'Giriş Yap',16,
                        color:signup==register?ink:muted)),selected:signup==register))]))
                else Text(phone?'Telefonla devam et':step==StepKind.recover?'Şifremi unuttum':
                  step==StepKind.newPassword?'Yeni şifre':'E-postanı doğrula',style:heavy(24)),
                const SizedBox(height:16),
                if(start&&invalid) const Padding(padding:EdgeInsets.only(bottom:12),child:
                  Text('Hesap bağlantısı bozuk. Güncel BAYLO sürümünü yükle.',style:TextStyle(fontSize:13,color:brown))),
                if(start&&!cloud&&!hosted&&!invalid&&features.isNotEmpty) const Padding(padding:EdgeInsets.only(bottom:12),child:
                  Text('E-posta profili yalnız bu cihazda saklanır. BAYLO için ayrı bir şifre kullan.',style:TextStyle(fontSize:13,color:muted))),
                if(start&&register)...[
                  TextFormField(key:const ValueKey('name'),controller:name,enabled:!busy,maxLength:32,
                    textInputAction:TextInputAction.next,
                    decoration:const InputDecoration(labelText:'Kullanıcı adı',counterText:'',prefixIcon:Icon(Icons.person_outline_rounded)),
                    validator:(v)=>(v??'').trim().length<2?'En az 2 karakter gir.':null),
                  const SizedBox(height:12),
                ],
                if(start||step==StepKind.recover)...[
                  TextFormField(key:const ValueKey('email'),controller:email,enabled:!busy,
                    textInputAction:start?TextInputAction.next:TextInputAction.done,
                    keyboardType:TextInputType.emailAddress,autocorrect:false,maxLength:254,
                    decoration:const InputDecoration(labelText:'E-posta',counterText:'',prefixIcon:Icon(Icons.alternate_email_rounded)),
                    validator:(v)=>RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v?.trim()??'')?null:'Geçerli bir e-posta gir.'),
                  const SizedBox(height:12),
                ],
                if(start||step==StepKind.newPassword)...[
                  TextFormField(key:const ValueKey('password'),controller:password,enabled:!busy,maxLength:128,
                    obscureText:hidden,autocorrect:false,enableSuggestions:false,onFieldSubmitted:(_)=>run(),
                    decoration:InputDecoration(labelText:'Şifre',counterText:'',prefixIcon:const Icon(Icons.lock_outline_rounded),
                      suffixIcon:IconButton(onPressed:()=>setState(()=>hidden=!hidden),
                        icon:Icon(hidden?Icons.visibility_outlined:Icons.visibility_off_outlined))),
                    validator:(v)=>(v??'').length<(register||!cloud&&!hosted||!start?8:1)?'Şifreni kontrol et. Yeni şifre en az 8 karakter olmalı.':null),
                  if(!register&&(cloud||hosted)) Align(alignment:Alignment.centerRight,child:TextButton(
                    onPressed:()=>go(StepKind.recover),child:const Text('Şifremi unuttum'))),
                ],
                if(step==StepKind.number)...[
                  Text(unavailable?'Bu sürümde SMS gönderimi kapalı. Numaran işlenmez.':
                    'Telefonuna 6 haneli kod gönderilir. Doğrulama için numaran Google ile paylaşılır. Operatör ücreti uygulanabilir.'),
                  const SizedBox(height:14),
                  TextFormField(key:const ValueKey('number'),controller:number,keyboardType:TextInputType.phone,
                    enabled:!busy&&!unavailable,maxLength:21,
                    decoration:const InputDecoration(labelText:'Telefon numarası',hintText:'+90 5XX XXX XX XX',prefixIcon:Icon(Icons.phone_outlined)),
                    validator:(v)=>RegExp(r'^\+[1-9]\d{7,14}$').hasMatch((v??'').replaceAll(' ',''))?null:'Ülke koduyla telefon numaranı gir.'),
                ],
                if(pin)...[
                  Text(phone?'${number.text} numarasına gelen 6 haneli kodu gir.':'E-postana gelen kodu gir.'),
                  const SizedBox(height:12),
                  TextFormField(key:const ValueKey('code'),controller:code,enabled:!busy,keyboardType:TextInputType.number,
                    maxLength:phone?6:10,autofillHints:const [AutofillHints.oneTimeCode],
                    style:heavy(22).copyWith(letterSpacing:5),textAlign:TextAlign.center,
                    inputFormatters:[FilteringTextInputFormatter.digitsOnly],
                    decoration:const InputDecoration(labelText:'Doğrulama kodu'),
                    validator:(v)=>(v??'').length<6?'Kodu kontrol et.':null),
                  if(phone) TextButton(onPressed:wait>0||busy?null:()=>run(resend:true),
                    child:Text(wait>0?'Tekrar gönder · $wait sn':'Tekrar gönder')),
                ],
                if(message!=null) Padding(padding:const EdgeInsets.only(top:12),child:
                  Text(message!,style:const TextStyle(fontWeight:FontWeight.w600,color:brown))),
                const SizedBox(height:16),
                FilledButton(key:const ValueKey('submit'),onPressed:busy||invalid||unavailable||step==StepKind.number&&wait>0?null:()=>run(),
                  style:FilledButton.styleFrom(minimumSize:const Size(0,50)),
                  child:busy?const SizedBox.square(dimension:20,child:CircularProgressIndicator(strokeWidth:2)):Text(action)),
                if(start)...[
                  const SizedBox(height:14),
                  const Row(children:[Expanded(child:Divider(color:lilac)),Padding(padding:EdgeInsets.symmetric(horizontal:14),
                    child:Text('veya',style:TextStyle(color:muted))),Expanded(child:Divider(color:lilac))]),
                  const SizedBox(height:12),
                  option('Google ile devam et',Text('G',style:heavy(22,const Color(0xff3367d6))),()=>run(google:true)),
                  const SizedBox(height:9),
                  option('Telefon ile devam et',const Icon(Icons.phone_iphone_rounded,size:21),()=>go(StepKind.number)),
                ] else TextButton(onPressed:busy?null:()=>go(StepKind.email,signUp:false),child:const Text('Girişe dön')),
              ]))))),
        ])))));
  }
}
