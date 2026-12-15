import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

/// The official ZEGOCLOUD room UI is reused, not simulated.
class LivePage extends StatelessWidget {
  final String roomID, token, userID, userName;
  final bool isHost;
  final int appID;
  const LivePage({Key? key, required this.roomID, required this.token,
    required this.userID, required this.userName, required this.appID,
    this.isHost = false}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final config = isHost ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
      : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();
    config.turnOnMicrophoneWhenJoining = false;
    return SafeArea(child: ZegoUIKitPrebuiltLiveAudioRoom(
      appID: appID, token: token, userID: userID, userName: userName,
      roomID: roomID, config: config,
      events: ZegoUIKitPrebuiltLiveAudioRoomEvents(
        room: ZegoLiveAudioRoomRoomEvents(onTokenExpired: (remainedSeconds) {
          if (context.mounted) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
              content: Text('Test tokenının süresi doluyor. Çıkıp yeni tokenla katıl.')));
          }
        }),
      ),
    ));
  }
}
