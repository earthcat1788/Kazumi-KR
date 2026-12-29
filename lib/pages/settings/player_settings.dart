import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_dropdown_tile.dart';
import 'package:kazumi/pages/player/controller/player_aspect_ratio.dart';
import 'package:kazumi/pages/player/controller/player_super_resolution.dart';
import 'package:kazumi/pages/settings/low_memory_mode_settings.dart';
import 'package:kazumi/utils/constants.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/services/player/pip_utils.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/utils/device.dart';

class PlayerSettingsPage extends StatefulWidget {
  const PlayerSettingsPage({super.key});

  @override
  State<PlayerSettingsPage> createState() => _PlayerSettingsPageState();
}

class _PlayerSettingsPageState extends State<PlayerSettingsPage> {
  static const double _minPlayerControllerLayerDisappearSeconds = 1;
  static const double _maxPlayerControllerLayerDisappearSeconds = 10;
  static const int _playerControllerLayerDisappearDivisions = 18;

  late double defaultPlaySpeed;
  late double defaultShortcutForwardPlaySpeed;
  late PlayerAspectRatio defaultAspectRatioMode;
  late bool hAenable;
  late bool androidEnableOpenSLES;
  late bool androidAutoEnterPIP;
  late bool playResume;
  late bool showPlayerError;
  late bool privateMode;
  late bool playerDebugMode;
  late bool playerDisableAnimations;
  late bool forceAdBlocker;
  late bool autoPlayNext;
  late bool backgroundPlayback;
  late bool brightnessVolumeGesture;
  late int playerButtonSkipTime;
  late int playerArrowKeySkipTime;
  late int playerLogLevel;
  late int playerControllerLayerDisappearTime;

  @override
  void initState() {
    super.initState();
    _loadSettingsFromStorage();
  }

  void _loadSettingsFromStorage() {
    defaultPlaySpeed =
        GStorage.getSetting<double>(SettingsKeys.defaultPlaySpeed);
    defaultShortcutForwardPlaySpeed = GStorage.getSetting<double>(
        SettingsKeys.defaultShortcutForwardPlaySpeed);
    defaultAspectRatioMode = PlayerAspectRatio.fromStorageValue(
      GStorage.getSetting<int>(SettingsKeys.defaultAspectRatioType),
    );
    hAenable = GStorage.getSetting<bool>(SettingsKeys.hAenable);
    androidEnableOpenSLES =
        GStorage.getSetting<bool>(SettingsKeys.androidEnableOpenSLES);
    androidAutoEnterPIP =
        GStorage.getSetting<bool>(SettingsKeys.androidAutoEnterPIP);
    playResume = GStorage.getSetting<bool>(SettingsKeys.playResume);
    privateMode = GStorage.getSetting<bool>(SettingsKeys.privateMode);
    showPlayerError = GStorage.getSetting<bool>(SettingsKeys.showPlayerError);
    playerDebugMode = GStorage.getSetting<bool>(SettingsKeys.playerDebugMode);
    autoPlayNext = GStorage.getSetting<bool>(SettingsKeys.autoPlayNext);
    backgroundPlayback =
        GStorage.getSetting<bool>(SettingsKeys.backgroundPlayback);
    playerDisableAnimations =
        GStorage.getSetting<bool>(SettingsKeys.playerDisableAnimations);
    forceAdBlocker = GStorage.getSetting<bool>(SettingsKeys.forceAdBlocker);
    playerLogLevel = GStorage.getSetting<int>(SettingsKeys.playerLogLevel);

    brightnessVolumeGesture =
        GStorage.getSetting<bool>(SettingsKeys.brightnessVolumeGesture);

    playerButtonSkipTime =
        GStorage.getSetting<int>(SettingsKeys.buttonSkipTime);
    playerArrowKeySkipTime =
        GStorage.getSetting<int>(SettingsKeys.arrowKeySkipTime);

    playerControllerLayerDisappearTime = GStorage.getSetting<int>(
        SettingsKeys.playerControllerLayerDisappearTime);
  }

  Future<void> resetPlayerSettings() async {
    final bool shouldReset = await KazumiDialog.show<bool>(
          builder: (context) => AlertDialog(
            title: const Text('재생 설정 초기화'),
            content: const Text('재생, 하드웨어 디코더, 렌더러 및 초해상도 설정을 초기화합니다.'),
            actions: [
              TextButton(
                onPressed: () => KazumiDialog.dismiss(popWith: false),
                child: Text('취소'),
              ),
              TextButton(
                onPressed: () => KazumiDialog.dismiss(popWith: true),
                child: Text('기본값 복원'),
              ),
            ],
          ),
        ) ??
        false;
    if (!shouldReset) return;

    await GStorage.resetPlayerSettings();
    if (Platform.isAndroid) {
      await PipUtils.setAndroidAutoEnterPIPEnabled(false);
    }
    if (!mounted) return;
    setState(_loadSettingsFromStorage);
    KazumiDialog.showToast(message: '재생 설정을 초기화했습니다');
  }

  void updateDefaultPlaySpeed(double speed) {
    GStorage.putSetting<double>(SettingsKeys.defaultPlaySpeed, speed);
    setState(() {
      defaultPlaySpeed = speed;
    });
  }

  void updateDefaultShortcutForwardPlaySpeed(double speed) {
    GStorage.putSetting<double>(
        SettingsKeys.defaultShortcutForwardPlaySpeed, speed);
    setState(() {
      defaultShortcutForwardPlaySpeed = speed;
    });
  }

  void updatePlayerLogLevel(int level) {
    GStorage.putSetting<int>(SettingsKeys.playerLogLevel, level);
    setState(() {
      playerLogLevel = level;
    });
  }

  void updateDefaultAspectRatioMode(PlayerAspectRatio mode) {
    GStorage.putSetting<int>(
      SettingsKeys.defaultAspectRatioType,
      mode.storageValue,
    );
    setState(() {
      defaultAspectRatioMode = mode;
    });
  }

  Future<void> updateButtonSkipTime() async {
    final int? newButtonSkipTime = await _showSkipTimeChangeDialog(
        title: '건너뛰기 버튼 표시 시간', initialValue: playerButtonSkipTime.toString());

    if (newButtonSkipTime != null &&
        newButtonSkipTime != playerButtonSkipTime) {
      GStorage.putSetting<int>(SettingsKeys.buttonSkipTime, newButtonSkipTime);
      setState(() {
        playerButtonSkipTime = newButtonSkipTime;
      });
    }
  }

  Future<int?> _showSkipTimeChangeDialog(
      {required String title, required String initialValue}) async {
    return KazumiDialog.show<int>(builder: (context) {
      String input = "";
      return AlertDialog(
        title: Text(title),
        content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
          return TextField(
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: InputDecoration(
              floatingLabelBehavior: FloatingLabelBehavior.never,
              labelText: initialValue,
            ),
            onChanged: (value) {
              input = value;
            },
          );
        }),
        actions: <Widget>[
          TextButton(
            onPressed: () => KazumiDialog.dismiss(),
            child: Text(
              '취소',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () async {
              final int? newValue = int.tryParse(input);

              if (newValue == null) {
                KazumiDialog.showToast(message: '숫자를 입력하세요');
                return;
              }

              if (newValue <= 0) {
                KazumiDialog.showToast(message: '0보다 큰 숫자를 입력하세요');
                return;
              }
              KazumiDialog.dismiss(popWith: newValue);
            },
            child: const Text('확인'),
          ),
        ],
      );
    });
  }

  double get playerControllerLayerDisappearSeconds =>
      (playerControllerLayerDisappearTime / Duration.millisecondsPerSecond)
          .clamp(_minPlayerControllerLayerDisappearSeconds,
              _maxPlayerControllerLayerDisappearSeconds)
          .toDouble();

  String formatPlayerControllerLayerDisappearSeconds(double seconds) {
    if (seconds == seconds.roundToDouble()) {
      return '${seconds.toInt()}초';
    }
    return '${seconds.toStringAsFixed(1)}초';
  }

  void updatePlayerControllerLayerDisappearSeconds(double seconds) {
    final int newDisappearTime =
        (seconds * Duration.millisecondsPerSecond).round();
    if (newDisappearTime == playerControllerLayerDisappearTime) {
      return;
    }
    GStorage.putSetting<int>(
        SettingsKeys.playerControllerLayerDisappearTime, newDisappearTime);
    setState(() {
      playerControllerLayerDisappearTime = newDisappearTime;
    });
  }

  Future<void> _openPage(String route) async {
    await context.pushNamed(route);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return SettingsListPage(
      title: '재생',
      onReset: resetPlayerSettings,
      sections: [
        SettingsSection(
          tiles: [
            SettingsTile.switchTile(
              onToggle: (value) async {
                playResume = value ?? !playResume;
                await GStorage.putSetting<bool>(
                    SettingsKeys.playResume, playResume);
                setState(() {});
              },
              title: const Text('이전 재생 이어보기'),
              initialValue: playResume,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                autoPlayNext = value ?? !autoPlayNext;
                await GStorage.putSetting<bool>(
                    SettingsKeys.autoPlayNext, autoPlayNext);
                setState(() {});
              },
              title: const Text('자동 재생'),
              initialValue: autoPlayNext,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                backgroundPlayback = value ?? !backgroundPlayback;
                await GStorage.putSetting<bool>(
                    SettingsKeys.backgroundPlayback, backgroundPlayback);
                setState(() {});
              },
              title: const Text('백그라운드 재생'),
              description: const Text('화면이 꺼지거나 백그라운드로 전환해도 오디오 재생'),
              initialValue: backgroundPlayback,
            ),
            if (Platform.isAndroid)
              SettingsTile.switchTile(
                onToggle: (value) async {
                  androidAutoEnterPIP = value ?? !androidAutoEnterPIP;
                  await GStorage.putSetting<bool>(
                      SettingsKeys.androidAutoEnterPIP, androidAutoEnterPIP);
                  await PipUtils.setAndroidAutoEnterPIPEnabled(
                      androidAutoEnterPIP);
                  setState(() {});
                },
                title: const Text('자동 화면 속 화면'),
                description: const Text('백그라운드로 전환 시'),
                initialValue: androidAutoEnterPIP,
              ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                forceAdBlocker = value ?? !forceAdBlocker;
                await GStorage.putSetting<bool>(
                    SettingsKeys.forceAdBlocker, forceAdBlocker);
                setState(() {});
              },
              title: const Text('광고 필터'),
              description: const Text('강제 차단 HLS 광고, 규칙 설정 무시'),
              initialValue: forceAdBlocker,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                privateMode = value ?? !privateMode;
                await GStorage.putSetting<bool>(
                    SettingsKeys.privateMode, privateMode);
                setState(() {});
              },
              title: const Text('시크릿 모드'),
              description: const Text('시청 기록을 남기지 않습니다'),
              initialValue: privateMode,
            ),
            SettingsDropdownTile<PlayerAspectRatio>(
              title: const Text('화면 비율'),
              value: defaultAspectRatioMode,
              options: {
                for (final mode in PlayerAspectRatio.values) mode: mode.label,
              },
              onChanged: updateDefaultAspectRatioMode,
            ),
            SettingsSliderTile(
              title: const Text('기본 재생 속도'),
              value: defaultPlaySpeed,
              min: 0.25,
              max: 3,
              divisions: 11,
              valueLabel: '${defaultPlaySpeed}x',
              onChanged: (value) => updateDefaultPlaySpeed(
                  double.parse(value.toStringAsFixed(2))),
            ),
          ],
        ),
        SettingsSection(
          title: const Text('조작'),
          tiles: [
            if (!isDesktop())
              SettingsTile.switchTile(
                onToggle: (value) async {
                  brightnessVolumeGesture = value ?? !brightnessVolumeGesture;
                  await GStorage.putSetting<bool>(
                      SettingsKeys.brightnessVolumeGesture,
                      brightnessVolumeGesture);
                  setState(() {});
                },
                title: const Text('쓸어넘기기'),
                description: const Text('위아래로 밀어 음량과 밝기 조절'),
                initialValue: brightnessVolumeGesture,
              ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                playerDisableAnimations = value ?? !playerDisableAnimations;
                await GStorage.putSetting<bool>(
                    SettingsKeys.playerDisableAnimations,
                    playerDisableAnimations);
                setState(() {});
              },
              title: const Text('플레이어 애니메이션 끄기'),
              initialValue: playerDisableAnimations,
            ),
            SettingsTile(
              onPressed: (_) async {
                await updateButtonSkipTime();
              },
              title: const Text('건너뛰기 버튼 표시 시간'),
              value: Text('$playerButtonSkipTime초'),
              trailing: const Icon(Icons.arrow_drop_down_rounded),
            ),
            SettingsSliderTile(
              title: const Text('길게 누를 때 속도'),
              value: defaultShortcutForwardPlaySpeed,
              min: 1.25,
              max: 3,
              divisions: 7,
              valueLabel: '${defaultShortcutForwardPlaySpeed}x',
              onChanged: (value) => updateDefaultShortcutForwardPlaySpeed(
                  double.parse(value.toStringAsFixed(2))),
            ),
            SettingsSliderTile(
              title: const Text('방향키로 이동'),
              value: playerArrowKeySkipTime.toDouble(),
              min: 0,
              max: 15,
              divisions: 15,
              valueLabel: '$playerArrowKeySkipTime초',
              onChanged: (value) {
                final newArrowKeySkipTime = value.toInt();
                if (newArrowKeySkipTime == playerArrowKeySkipTime) {
                  return;
                }
                GStorage.putSetting<int>(
                    SettingsKeys.arrowKeySkipTime, newArrowKeySkipTime);
                setState(() {
                  playerArrowKeySkipTime = newArrowKeySkipTime;
                });
              },
            ),
            SettingsSliderTile(
              title: const Text('컨트롤 표시 시간'),
              value: playerControllerLayerDisappearSeconds,
              min: _minPlayerControllerLayerDisappearSeconds,
              max: _maxPlayerControllerLayerDisappearSeconds,
              divisions: _playerControllerLayerDisappearDivisions,
              valueLabel: formatPlayerControllerLayerDisappearSeconds(
                  playerControllerLayerDisappearSeconds),
              onChanged: updatePlayerControllerLayerDisappearSeconds,
            ),
          ],
        ),
        SettingsSection(
          title: const Text('디코딩 및 렌더링'),
          tiles: [
            SettingsTile.switchTile(
              onToggle: (value) async {
                hAenable = value ?? !hAenable;
                await GStorage.putSetting<bool>(
                    SettingsKeys.hAenable, hAenable);
                setState(() {});
              },
              title: const Text('하드웨어 디코딩'),
              initialValue: hAenable,
            ),
            SettingsTile(
              onPressed: (_) => _openPage('/settings/player/decoder'),
              title: const Text('하드웨어 디코더'),
              value: Text(GStorage.getSetting(SettingsKeys.hardwareDecoder)),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
            if (Platform.isAndroid) ...[
              SettingsTile(
                onPressed: (_) => _openPage('/settings/player/renderer'),
                title: const Text('영상 렌더러'),
                value: Text(
                    GStorage.getSetting(SettingsKeys.androidVideoRenderer)),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              SettingsTile.switchTile(
                onToggle: (value) async {
                  androidEnableOpenSLES = value ?? !androidEnableOpenSLES;
                  await GStorage.putSetting<bool>(
                      SettingsKeys.androidEnableOpenSLES,
                      androidEnableOpenSLES);
                  setState(() {});
                },
                title: const Text('저지연 오디오'),
                description: const Text('사용 OpenSL ES 출력'),
                initialValue: androidEnableOpenSLES,
              ),
            ],
            SettingsTile(
              onPressed: (_) => _openPage('/settings/player/super'),
              title: const Text('초해상도'),
              value: Text(SuperResolutionMode.fromStorageValue(
                      GStorage.getSetting(
                          SettingsKeys.defaultSuperResolutionMode))
                  .label),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
            const LowMemoryModeSettingsTile(),
          ],
        ),
        SettingsSection(
          title: const Text('진단'),
          tiles: [
            SettingsTile.switchTile(
              onToggle: (value) async {
                showPlayerError = value ?? !showPlayerError;
                await GStorage.putSetting<bool>(
                    SettingsKeys.showPlayerError, showPlayerError);
                setState(() {});
              },
              title: const Text('플레이어 오류 표시'),
              initialValue: showPlayerError,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                playerDebugMode = value ?? !playerDebugMode;
                await GStorage.putSetting<bool>(
                    SettingsKeys.playerDebugMode, playerDebugMode);
                setState(() {});
              },
              title: const Text('디버그 로그 기록'),
              initialValue: playerDebugMode,
            ),
            SettingsDropdownTile<int>(
              title: const Text('로그 수준'),
              value: playerLogLevel,
              options: playerLogLevelMap,
              fallbackLabel: '???',
              onChanged: updatePlayerLogLevel,
            ),
          ],
        ),
      ],
    );
  }
}
