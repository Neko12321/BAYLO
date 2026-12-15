import 'package:flutter/material.dart';
import 'baylo_shell.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'vendor/social/theme_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final name in ['social-ui', 'snake']) {
      final license = await rootBundle.loadString('assets/licenses/$name.txt');
      yield LicenseEntryWithLineBreaks([name], license);
    }
  });
  runApp(const MyApp());
}
class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'BAYLO', debugShowCheckedModeBanner: false,
      theme: ThemeConfig.lightTheme, themeMode: ThemeMode.light,
      home: const BayloRoot());
  }
}
