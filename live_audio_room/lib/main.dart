import 'package:flutter/material.dart';
import 'baylo_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}
class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: const Color(0xff7650e9), brightness: Brightness.light);
    return MaterialApp(title: 'BAYLO', debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: colors,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent),
        navigationBarTheme: NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: colors.primaryContainer),
        inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xfff8f7fa),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: colors.primary))),
      ), home: const BayloRoot());
  }
}
