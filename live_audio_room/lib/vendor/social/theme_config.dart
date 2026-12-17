// Adapted from JideGuru/FlutterSocialAppUIKit, WTFPL. See bundled license.
import 'package:flutter/material.dart';

import '../../baylo_visuals.dart';

class ThemeConfig {
  static final scheme = ColorScheme.fromSeed(seedColor: bayloOrange).copyWith(
    primary: const Color(0xffa43c00),
    secondary: const Color(0xff6d4fd5),
    surface: Colors.white,
    onSurface: ink,
  );
  static final lightTheme = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily:'Roboto',
    scaffoldBackgroundColor: paper,
    splashFactory: InkRipple.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: paper, foregroundColor: ink, scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(color: ink, fontSize: 21, fontWeight: FontWeight.w900)),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: paper, showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ink, behavior: SnackBarBehavior.floating),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: lilac)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: lilac)),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      backgroundColor: const Color(0xffff930a), foregroundColor: const Color(0xff481c00),
      minimumSize: const Size(48,46),
      textStyle: const TextStyle(fontFamily:'Roboto',fontSize: 15, fontWeight: FontWeight.w900),
    )),
  );
}
