import 'dart:io';

import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/services/player/external_player.dart';

class ExternalPlaybackLauncher {
  final String Function() videoUrl;
  final String Function() referer;

  ExternalPlaybackLauncher({
    required this.videoUrl,
    required this.referer,
  });

  Future<void> launch() async {
    final currentVideoUrl = videoUrl();
    final currentReferer = referer();
    if ((Platform.isAndroid || Platform.isWindows) && currentReferer.isEmpty) {
      if (await ExternalPlayer.launchUrlWithMime(
          currentVideoUrl, 'video/mp4')) {
        KazumiDialog.showToast(
          message: '외부 플레이어 실행 중',
        );
      } else {
        KazumiDialog.showToast(
          message: '외부 플레이어 실행 실패',
        );
      }
    } else if (Platform.isMacOS || Platform.isIOS) {
      if (await ExternalPlayer.launchUrlWithReferer(
          currentVideoUrl, currentReferer)) {
        KazumiDialog.showToast(
          message: '외부 플레이어 실행 중',
        );
      } else {
        KazumiDialog.showToast(
          message: '외부 플레이어 실행 실패',
        );
      }
    } else if (Platform.isLinux && currentReferer.isEmpty) {
      final result =
          await ExternalPlayer.launchLinuxDesktopPlayer(currentVideoUrl);
      switch (result) {
        case LinuxExternalPlayerResult.launched:
          KazumiDialog.showToast(message: '외부 플레이어 실행 중');
        case LinuxExternalPlayerResult.cancelled:
          break;
        case LinuxExternalPlayerResult.unavailable:
          KazumiDialog.showToast(message: '시스템 앱 선택기를 사용할 수 없습니다');
        case LinuxExternalPlayerResult.failed:
          KazumiDialog.showToast(message: '외부 플레이어 실행 실패');
      }
    } else {
      if (currentReferer.isEmpty) {
        KazumiDialog.showToast(
          message: '이 기기는 아직 지원하지 않습니다',
        );
      } else {
        KazumiDialog.showToast(
          message: '이 규칙은 아직 지원하지 않습니다',
        );
      }
    }
  }
}
