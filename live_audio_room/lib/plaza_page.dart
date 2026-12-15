import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PlazaPage extends StatefulWidget {
  const PlazaPage({super.key});
  @override
  State<PlazaPage> createState()=>_PlazaPageState();
}
class _PlazaPageState extends State<PlazaPage> {
  late final WebViewController controller;
  @override
  void initState(){
    super.initState();
    controller=WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(onNavigationRequest:(request){
        return request.url.startsWith('file:///android_asset/flutter_assets/assets/plaza/') || request.url.startsWith('about:blank') ? NavigationDecision.navigate : NavigationDecision.prevent;
      }))
      ..loadFlutterAsset('assets/plaza/index.html');
  }
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('BAYLO 3D Meydan')),
    body:SafeArea(child:WebViewWidget(controller:controller)),
  );
}
