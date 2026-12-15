// Navigation adapted from JideGuru/FlutterSocialAppUIKit, WTFPL.
import 'package:flutter/material.dart';
import '../../baylo_visuals.dart';
class SocialTemplateNavigation extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const SocialTemplateNavigation({super.key,required this.index,required this.onTap});
  @override
  Widget build(BuildContext context)=>NavigationBar(
    height:74,backgroundColor:Colors.white,indicatorColor:const Color(0xffffe9c1),selectedIndex:index,onDestinationSelected:onTap,
    destinations:const [
      NavigationDestination(icon:Icon(Icons.home_outlined,color:bayloInk),selectedIcon:Icon(Icons.home_rounded,color:bayloOrange),label:'BAYLO'),
      NavigationDestination(icon:Icon(Icons.forum_outlined,color:bayloInk),selectedIcon:Icon(Icons.forum_rounded,color:bayloOrange),label:'Sohbet'),
      NavigationDestination(icon:Icon(Icons.mail_outline,color:bayloInk),selectedIcon:Icon(Icons.mail_rounded,color:bayloOrange),label:'Mesaj'),
      NavigationDestination(icon:Icon(Icons.person_outline,color:bayloInk),selectedIcon:Icon(Icons.person_rounded,color:bayloOrange),label:'Benim'),
    ]);
}
