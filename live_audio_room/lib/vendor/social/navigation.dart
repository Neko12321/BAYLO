// Adapted from JideGuru/FlutterSocialAppUIKit, WTFPL.
import 'package:flutter/material.dart';
import '../../baylo_visuals.dart';

class SocialTemplateNavigation extends StatelessWidget {
  final int index;
  final bool unread;
  final ValueChanged<int> onTap;
  const SocialTemplateNavigation({super.key,required this.index,required this.unread,required this.onTap});
  static const labels = ['BAYLO','Sohbet','Mesaj','Keşfet','Benim'];

  @override
  Widget build(BuildContext context) => SafeArea(top:false,
    child: Padding(padding: const EdgeInsets.fromLTRB(8,6,8,9),
      child: Row(children: List.generate(labels.length,(i) {
        final active = i == index;
        final name = ['home','voice','mail','discover','me'][i];
        final icon = i==1 ? Icon(active?Icons.forum_rounded:Icons.forum_outlined,size:25,color:active?const Color(0xffff7800):muted) : active && (i == 2 || i == 3)
          ? Icon(i == 2 ? Icons.mail_rounded : Icons.explore_rounded,
              size: 26, color: const Color(0xffff7800))
          : art(active ? 'nav_$name' : name, height: 25,width: 27);
        return Expanded(child: Center(heightFactor: 1, child: Press(labels[i], () => onTap(i),
          AnimatedContainer(duration: const Duration(milliseconds: 190),
            width: 75, height: 56, padding: const EdgeInsets.fromLTRB(5,5,5,5),
            decoration: BoxDecoration(color: active ? cream : Colors.transparent,
                borderRadius: BorderRadius.circular(19)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Stack(clipBehavior: Clip.none, children: [
                icon,
                if (i==2 && unread) const Positioned(top:-2,right:-2,
                    child: CircleAvatar(radius: 4,backgroundColor: Colors.redAccent)),
              ]),
              const SizedBox(height:3),
              Flexible(child: fitText(labels[i], active ? 14 : 11.5,
                color: active ? brown : const Color(0xff403965))),
            ])),selected: active)));
      })),
    ));
}
