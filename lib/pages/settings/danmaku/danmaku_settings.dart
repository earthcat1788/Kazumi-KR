import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/pages/settings/danmaku/danmaku_ch_convert_tile.dart';
import 'package:kazumi/services/storage/storage.dart';

class DanmakuSettingsPage extends StatefulWidget {
  const DanmakuSettingsPage({super.key});

  @override
  State<DanmakuSettingsPage> createState() => _DanmakuSettingsPageState();
}

class _DanmakuSettingsPageState extends State<DanmakuSettingsPage> {
  late double defaultDanmakuArea;
  late double defaultDanmakuOpacity;
  late double defaultDanmakuFontSize;
  late int defaultDanmakuFontWeight;
  late double defaultDanmakuDuration;
  late double defaultDanmakuLineHeight;
  late double defaultdanmakuBorderSize;
  late bool danmakuBorder;
  late bool danmakuTop;
  late bool danmakuBottom;
  late bool danmakuScroll;
  late bool danmakuColor;
  late bool danmakuMassive;
  late bool danmakuDeduplication;
  late bool pauseOnDanmakuEdit;
  late bool danmakuBiliBiliSource;
  late bool danmakuGamerSource;
  late bool danmakuDanDanSource;
  late bool danmakuFollowSpeed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadSettingsFromStorage();
  }

  void _loadSettingsFromStorage() {
    final settingContext = SettingContext(
      compactLayout: MediaQuery.sizeOf(context).shortestSide < 600,
    );
    defaultDanmakuArea = GStorage.getSetting(SettingsKeys.danmakuArea);
    defaultDanmakuOpacity = GStorage.getSetting(SettingsKeys.danmakuOpacity);
    defaultDanmakuFontSize = GStorage.getSetting<double>(
        SettingsKeys.danmakuFontSize,
        context: settingContext);
    defaultDanmakuFontWeight =
        GStorage.getSetting(SettingsKeys.danmakuFontWeight);
    defaultDanmakuDuration = GStorage.getSetting(SettingsKeys.danmakuDuration);
    defaultDanmakuLineHeight =
        GStorage.getSetting(SettingsKeys.danmakuLineHeight);
    danmakuBorder = GStorage.getSetting(SettingsKeys.danmakuBorder);
    defaultdanmakuBorderSize =
        GStorage.getSetting(SettingsKeys.danmakuBorderSize);
    danmakuTop = GStorage.getSetting(SettingsKeys.danmakuTop);
    danmakuBottom = GStorage.getSetting(SettingsKeys.danmakuBottom);
    danmakuScroll = GStorage.getSetting(SettingsKeys.danmakuScroll);
    danmakuColor = GStorage.getSetting(SettingsKeys.danmakuColor);
    danmakuMassive = GStorage.getSetting(SettingsKeys.danmakuMassive);
    danmakuDeduplication =
        GStorage.getSetting<bool>(SettingsKeys.danmakuDeduplication);
    pauseOnDanmakuEdit =
        GStorage.getSetting<bool>(SettingsKeys.pauseOnDanmakuEdit);
    danmakuBiliBiliSource =
        GStorage.getSetting<bool>(SettingsKeys.danmakuBiliBiliSource);
    danmakuGamerSource =
        GStorage.getSetting<bool>(SettingsKeys.danmakuGamerSource);
    danmakuDanDanSource =
        GStorage.getSetting<bool>(SettingsKeys.danmakuDanDanSource);
    danmakuFollowSpeed =
        GStorage.getSetting<bool>(SettingsKeys.danmakuFollowSpeed);
  }

  Future<void> resetDanmakuSettings() async {
    final bool shouldReset = await KazumiDialog.show<bool>(
          builder: (context) => AlertDialog(
            title: const Text('화면 댓글 설정 초기화'),
            content: const Text('댓글 제공처, 표시, 스타일을 초기화합니다. 차단어 목록은 유지됩니다.'),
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

    await GStorage.resetDanmakuSettings();
    if (!mounted) return;
    setState(_loadSettingsFromStorage);
    KazumiDialog.showToast(message: '화면 댓글 설정을 초기화했습니다');
  }

  void updateDanmakuArea(double i) async {
    await GStorage.putSetting<double>(SettingsKeys.danmakuArea, i);
    setState(() {
      defaultDanmakuArea = i;
    });
  }

  void updateDanmakuOpacity(double i) async {
    await GStorage.putSetting<double>(SettingsKeys.danmakuOpacity, i);
    setState(() {
      defaultDanmakuOpacity = i;
    });
  }

  void updateDanmakuFontSize(double i) async {
    await GStorage.putSetting<double>(SettingsKeys.danmakuFontSize, i);
    setState(() {
      defaultDanmakuFontSize = i;
    });
  }

  void updateDanmakuDuration(double i) async {
    await GStorage.putSetting<double>(SettingsKeys.danmakuDuration, i);
    setState(() {
      defaultDanmakuDuration = i;
    });
  }

  void updateDanmakuLineHeight(double i) async {
    await GStorage.putSetting<double>(SettingsKeys.danmakuLineHeight, i);
    setState(() {
      defaultDanmakuLineHeight = i;
    });
  }

  void updateDanmakuFontWeight(int i) async {
    await GStorage.putSetting<int>(SettingsKeys.danmakuFontWeight, i);
    setState(() {
      defaultDanmakuFontWeight = i;
    });
  }

  void updateDanmakuBorderSize(double i) async {
    await GStorage.putSetting<double>(SettingsKeys.danmakuBorderSize, i);
    setState(() {
      defaultdanmakuBorderSize = i;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SettingsListPage(
      title: '화면 댓글',
      onReset: resetDanmakuSettings,
      sections: [
        SettingsSection(
          tiles: [
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuScroll = value ?? !danmakuScroll;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuScroll, danmakuScroll);
                setState(() {});
              },
              title: const Text('흐르는 댓글'),
              initialValue: danmakuScroll,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuTop = value ?? !danmakuTop;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuTop, danmakuTop);
                setState(() {});
              },
              title: const Text('상단 댓글'),
              initialValue: danmakuTop,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuBottom = value ?? !danmakuBottom;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuBottom, danmakuBottom);
                setState(() {});
              },
              title: const Text('하단 댓글'),
              initialValue: danmakuBottom,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuColor = value ?? !danmakuColor;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuColor, danmakuColor);
                setState(() {});
              },
              title: const Text('색상 화면 댓글'),
              initialValue: danmakuColor,
            ),
          ],
        ),
        SettingsSection(
          title: const Text('제공처'),
          tiles: [
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuBiliBiliSource = value ?? !danmakuBiliBiliSource;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuBiliBiliSource, danmakuBiliBiliSource);
                setState(() {});
              },
              title: const Text('BiliBili'),
              initialValue: danmakuBiliBiliSource,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuGamerSource = value ?? !danmakuGamerSource;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuGamerSource, danmakuGamerSource);
                setState(() {});
              },
              title: const Text('Gamer'),
              initialValue: danmakuGamerSource,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuDanDanSource = value ?? !danmakuDanDanSource;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuDanDanSource, danmakuDanDanSource);
                setState(() {});
              },
              title: const Text('단단play'),
              initialValue: danmakuDanDanSource,
            ),
            const DanmakuChConvertTile(),
          ],
        ),
        SettingsSection(
          title: const Text('필터'),
          tiles: [
            SettingsTile(
              onPressed: (_) {
                context.pushNamed('/settings/danmaku/shield');
              },
              title: const Text('키워드 차단'),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuDeduplication = value ?? !danmakuDeduplication;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuDeduplication, danmakuDeduplication);
                setState(() {});
              },
              title: const Text('중복 제거'),
              description: const Text('같은 내용을 하나로 합칩니다'),
              initialValue: danmakuDeduplication,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuMassive = value ?? !danmakuMassive;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuMassive, danmakuMassive);
                setState(() {});
              },
              title: const Text('대량 댓글'),
              description: const Text('너무 많으면 겹쳐서 표시합니다'),
              initialValue: danmakuMassive,
            ),
          ],
        ),
        SettingsSection(
          title: const Text('재생'),
          tiles: [
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuFollowSpeed = value ?? !danmakuFollowSpeed;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuFollowSpeed, danmakuFollowSpeed);
                setState(() {});
              },
              title: const Text('재생 속도에 맞춤'),
              initialValue: danmakuFollowSpeed,
            ),
            SettingsTile.switchTile(
              onToggle: (value) async {
                pauseOnDanmakuEdit = value ?? !pauseOnDanmakuEdit;
                await GStorage.putSetting<bool>(
                    SettingsKeys.pauseOnDanmakuEdit, pauseOnDanmakuEdit);
                setState(() {});
              },
              title: const Text('입력 중 재생 일시 정지'),
              description: const Text('함께 보기 방에서는 적용되지 않습니다'),
              initialValue: pauseOnDanmakuEdit,
            ),
          ],
        ),
        SettingsSection(
          title: const Text('위치'),
          tiles: [
            SettingsSliderTile(
              title: const Text('표시 영역'),
              value: defaultDanmakuArea,
              min: 0,
              max: 1,
              divisions: 8,
              valueLabel: '${(defaultDanmakuArea * 100).round()}%',
              onChanged: updateDanmakuArea,
            ),
            SettingsSliderTile(
              title: const Text('표시 시간'),
              value: defaultDanmakuDuration,
              min: 2,
              max: 16,
              divisions: 14,
              valueLabel: '${defaultDanmakuDuration.round()}초',
              onChanged: (value) =>
                  updateDanmakuDuration(value.roundToDouble()),
            ),
            SettingsSliderTile(
              title: const Text('줄 높이'),
              value: defaultDanmakuLineHeight,
              min: 0,
              max: 3,
              divisions: 30,
              valueLabel: defaultDanmakuLineHeight.toStringAsFixed(1),
              onChanged: (value) => updateDanmakuLineHeight(
                  double.parse(value.toStringAsFixed(1))),
            ),
          ],
        ),
        SettingsSection(
          title: const Text('글자'),
          tiles: [
            SettingsTile.switchTile(
              onToggle: (value) async {
                danmakuBorder = value ?? !danmakuBorder;
                await GStorage.putSetting<bool>(
                    SettingsKeys.danmakuBorder, danmakuBorder);
                setState(() {});
              },
              title: const Text('외곽선'),
              initialValue: danmakuBorder,
            ),
            SettingsSliderTile(
              title: const Text('외곽선 두께'),
              value: defaultdanmakuBorderSize,
              min: 0.1,
              max: 3,
              divisions: 29,
              valueLabel: defaultdanmakuBorderSize.toStringAsFixed(1),
              onChanged: (value) => updateDanmakuBorderSize(
                  double.parse(value.toStringAsFixed(1))),
            ),
            SettingsSliderTile(
              title: const Text('글자 크기'),
              value: defaultDanmakuFontSize,
              min: 10,
              max: 48,
              valueLabel: '${defaultDanmakuFontSize.floor()}',
              onChanged: (value) =>
                  updateDanmakuFontSize(value.floorToDouble()),
            ),
            SettingsSliderTile(
              title: const Text('글자 굵기'),
              value: defaultDanmakuFontWeight.toDouble(),
              min: 1,
              max: 9,
              divisions: 8,
              valueLabel: '$defaultDanmakuFontWeight',
              onChanged: (value) => updateDanmakuFontWeight(value.toInt()),
            ),
            SettingsSliderTile(
              title: const Text('불투명도'),
              value: defaultDanmakuOpacity,
              min: 0.1,
              max: 1,
              valueLabel: '${(defaultDanmakuOpacity * 100).round()}%',
              onChanged: (value) =>
                  updateDanmakuOpacity(double.parse(value.toStringAsFixed(2))),
            ),
          ],
        ),
      ],
    );
  }
}
