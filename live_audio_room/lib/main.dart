import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'baylo_shell.dart';
import 'vendor/social/theme_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    for (final name in ['social-ui', 'snake']) {
      final license = await rootBundle.loadString('assets/licenses/$name.txt');
      yield LicenseEntryWithLineBreaks([name], license);
    }
  });
  SharedPreferences? storage;
  try {
    storage = await SharedPreferences.getInstance();
  } on Object {
    // A storage failure should not prevent playing a session.
  }
  runApp(MyApp(storage: storage));
}

class MyApp extends StatelessWidget {
  final SharedPreferences? storage;
  const MyApp({super.key, this.storage});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BAYLO',
    debugShowCheckedModeBanner: false,
    theme: ThemeConfig.lightTheme,
    home: BayloRoot(storage: storage),
  );
}
