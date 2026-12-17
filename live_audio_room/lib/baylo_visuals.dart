import 'package:flutter/material.dart';

const ink = Color(0xff1b1249);
const muted = Color(0xff746d98);
const bayloOrange = Color(0xffff9008);
const paper = Color(0xfff8f7fc);
const lilac = Color(0xffebe9f7);
const cream = Color(0xffffebc8);
const brown = Color(0xff7a310a);

TextStyle heavy(double size, [Color color = ink]) =>
    TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900, height: 1.12, letterSpacing: -.34);

Widget art(String name, {double? width, double? height, BoxFit fit = BoxFit.contain}) =>
    Image.asset('assets/festival/$name.webp', width: width, height: height,
      fit: fit, filterQuality: FilterQuality.medium, excludeFromSemantics: true);

Widget fitText(String text, double size, {Color color = ink, Alignment alignment = Alignment.center}) =>
    FittedBox(fit: BoxFit.scaleDown, alignment: alignment,
      child: Text(text, style: heavy(size,color), textAlign: TextAlign.center));

class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final String label;
  final bool? selected;
  const Press(this.label, this.onTap, this.child, {super.key, this.selected});

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;
  void update(bool value) {
    if (mounted && down != value) setState(() => down = value);
  }
  @override
  Widget build(BuildContext context) => Semantics(
    button: true, selected: widget.selected, onTap: widget.onTap,
    label: widget.label, excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => update(true),
      onTapUp: (_) => update(false),
      onTapCancel: () => update(false),
      onTap: widget.onTap,
      child: AnimatedScale(scale: down ? .954 : 1,
          duration: const Duration(milliseconds: 110), child: widget.child),
    ),
  );
}

class Avatar extends StatelessWidget {
  final double size;
  final int index;
  const Avatar(this.size, this.index, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size, padding: EdgeInsets.all(size*.025),
    decoration: const BoxDecoration(shape: BoxShape.circle,
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Colors.white, Color(0xffffc357)]),
      boxShadow: [BoxShadow(color: Color(0x23261561), offset: Offset(0,2), blurRadius: 5)]),
    child: ClipOval(child: index == 0
      ? art('penguin', fit: BoxFit.cover)
      : DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Colors.white, [cream, const Color(0xffffafdb), const Color(0xff70e2ff), const Color(0xffbb9eff)][index]])),
          child: Center(child: Text(['', '🦊', '🐳', '🐼'][index], style: TextStyle(fontSize: size*.59,height: 1.2))))),
  );
}

BoxDecoration capsule({Color? color}) => BoxDecoration(
  color: color, borderRadius: BorderRadius.circular(100),
  gradient: color != null ? null : const LinearGradient(
    begin: Alignment.topCenter, end: Alignment.bottomCenter,
    colors: [Color(0xfffff0ce), Color(0xffffe0ac)]),
  boxShadow: color == null ? const [
    BoxShadow(color: Color(0x24000000), blurRadius: 4, offset: Offset(0,2)),
  ] : null,
);

class Stage extends StatelessWidget {
  final int avatar, coins;
  final VoidCallback profile, wallet, events;
  const Stage({super.key, required this.avatar, required this.coins,
    required this.profile, required this.wallet, required this.events});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final u = constraints.maxWidth / 707;
    final top = MediaQuery.paddingOf(context).top;
    final height = (top + 181*u).clamp(232*u, double.infinity);
    return SizedBox(height: height, child: Stack(fit: StackFit.expand, children: [
      art('stage', fit: BoxFit.fill),
      Positioned(left: 26*u, bottom: 29*u, child:
        Press('Profilime git', profile, Avatar(114*u, avatar))),
      Positioned(left: 150*u, bottom: 45*u, width: 194*u, height: 70*u,
        child: Press('Altın bakiyesi $coins', wallet, DecoratedBox(
          decoration: capsule(), child: Row(children: [
            SizedBox(width: 6*u),
            ClipOval(child: art('coin', width: 55*u, height: 55*u)),
            Expanded(child: Padding(padding: EdgeInsets.symmetric(horizontal: 5*u),
              child: fitText('$coins',35*u,color: const Color(0xff45172a)))),
            Container(width: 44*u, height: 44*u, decoration: const BoxDecoration(
              color: Color(0xffffefcd),shape: BoxShape.circle,
              boxShadow: [BoxShadow(blurRadius: 3,color: Color(0x38cb761c),offset: Offset(0,1))]),
              child: Icon(Icons.add_rounded,size: 33*u,color: brown)),
            SizedBox(width: 13*u),
          ])))),
      Positioned(left: 364*u, bottom: 45*u, width: 221*u, height: 70*u,
        child: Press('Etkinlik', events, DecoratedBox(decoration: capsule(),
          child: Row(mainAxisAlignment: MainAxisAlignment.center,children: [
            ClipOval(child: art('star',width: 51*u,height: 50*u)),
            SizedBox(width: 10*u),
            Flexible(child: fitText('Etkinlik',32*u,color: const Color(0xff621d02))),
            SizedBox(width: 6*u),
            Icon(Icons.chevron_right_rounded,color: const Color(0xffc57837),size: 32*u),
          ])))),
    ]));
  });
}

class SectionCard extends StatelessWidget {
  final Widget child;
  final Color color;
  const SectionCard({super.key, required this.child, this.color = Colors.white});
  @override
  Widget build(BuildContext context) => Material(
    color: color, clipBehavior: Clip.antiAlias, borderRadius: BorderRadius.circular(20), child: child);
}
