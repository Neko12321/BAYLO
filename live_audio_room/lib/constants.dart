// Dart imports:
import 'dart:math';

// Project imports:

/// Note that the userID needs to be globally unique,
final String localUserID = Random().nextInt(100000).toString();

enum LayoutMode {
  defaultLayout,
  full,
  horizontal,
  vertical,
  hostTopCenter,
  hostCenter,
  fourPeoples,
}

extension LayoutModeExtension on LayoutMode {
  String get text {
    final mapValues = {
      LayoutMode.defaultLayout: 'default',
      LayoutMode.full: 'full',
      LayoutMode.horizontal: 'horizontal',
      LayoutMode.vertical: 'vertical',
      LayoutMode.hostTopCenter: 'host top center',
      LayoutMode.hostCenter: 'host center',
      LayoutMode.fourPeoples: 'four peoples',
    };

    return mapValues[this]!;
  }
}

// Empty values keep preview builds offline. Never commit production credentials.
const int yourAppID = int.fromEnvironment('ZEGO_APP_ID');
const String yourAppSign = String.fromEnvironment('ZEGO_APP_SIGN');
const bool zegoConfigured = yourAppID > 0 && yourAppSign != '';
