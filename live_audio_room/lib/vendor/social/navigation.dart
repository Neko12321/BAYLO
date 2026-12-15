// Navigation adapted from JideGuru/FlutterSocialAppUIKit, WTFPL.
import 'package:flutter/material.dart';
class SocialTemplateNavigation extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const SocialTemplateNavigation({super.key, required this.index, required this.onTap});
  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(
          // sets the background color of the `BottomNavigationBar`
          canvasColor: Theme.of(context).primaryColor,
          // sets the active color of the `BottomNavigationBar` if `Brightness` is light
          primaryColor: Theme.of(context).colorScheme.secondary,
          textTheme: Theme.of(context).textTheme.copyWith(
                bodySmall: TextStyle(color: Colors.grey[500]),
              ),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Keşfet'),
            BottomNavigationBarItem(icon: Icon(Icons.headphones), label: 'Odalar'),
            BottomNavigationBarItem(icon: Icon(Icons.sports_esports_outlined), label: 'Oyunlar'),
            BottomNavigationBarItem(icon: Icon(Icons.message_outlined), label: 'Mesajlar'),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profil'),
          ],
          showUnselectedLabels: true,
          selectedItemColor: Theme.of(context).colorScheme.secondary,
          onTap: onTap,
          currentIndex: index,
        ),
      );
}
