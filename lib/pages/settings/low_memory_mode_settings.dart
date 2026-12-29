import 'package:flutter/material.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/bean/widget/split_list_row.dart';
import 'package:kazumi/services/network/metered_network_service.dart';
import 'package:kazumi/services/player/low_memory_mode.dart';

class LowMemoryModeSettingsTile extends StatelessWidget {
  const LowMemoryModeSettingsTile({super.key});

  @override
  Widget build(BuildContext context) {
    return _ModeBuilder(builder: (context, mode, isMetered) {
      return SettingsTile(
        title: const Text('저메모리 모드'),
        description: mode == LowMemoryMode.auto
            ? Text(isMetered ? '자동으로 켜졌습니다' : '자동으로 꺼졌습니다')
            : null,
        value: Text(mode.label),
        trailing: const Icon(Icons.arrow_drop_down_rounded),
        onPressed: (_) => KazumiDialog.show<void>(
          builder: (_) => const _LowMemoryModeDialog(),
        ),
      );
    });
  }
}

class _LowMemoryModeDialog extends StatefulWidget {
  const _LowMemoryModeDialog();

  @override
  State<_LowMemoryModeDialog> createState() => _LowMemoryModeDialogState();
}

class _LowMemoryModeDialogState extends State<_LowMemoryModeDialog> {
  bool _saving = false;

  Future<void> _selectMode(LowMemoryMode? mode) async {
    if (mode == null || _saving) return;
    setState(() => _saving = true);
    try {
      await mode.save();
      if (!mounted) return;
      KazumiDialog.dismiss(context: context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      KazumiDialog.showToast(context: context, message: '설정 저장 실패. 다시 시도하세요');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('저메모리 모드'),
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: _ModeBuilder(builder: (context, mode, isMetered) {
          final enabled = mode.isEnabled(isMetered: isMetered);
          final foreground =
              enabled ? colors.onSecondaryContainer : colors.onSurfaceVariant;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: enabled
                        ? colors.secondaryContainer
                        : colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        enabled
                            ? Icons.data_saver_on_rounded
                            : Icons.data_usage_rounded,
                        color: foreground,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          mode.statusDescription(isMetered),
                          style: textTheme.bodyMedium?.copyWith(
                            color: foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              RadioGroup<LowMemoryMode>(
                groupValue: mode,
                onChanged: _selectMode,
                child: SplitListGroup(
                  children: [
                    for (final option in LowMemoryMode.values)
                      SettingsTile<LowMemoryMode>.radioTile(
                        title: Text(option == LowMemoryMode.auto
                            ? '${option.label}(기본값)'
                            : option.label),
                        description: Text(option.description),
                        radioValue: option,
                        enabled: !_saving,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '캐시를 줄이면 메모리와 데이터 사용량이 줄지만 네트워크가 불안정할 때 버퍼링이 늘 수 있습니다.'
                '\n즉시 적용하고 선택을 저장합니다. 네트워크 자동 설정은 온라인 재생에만 적용됩니다.',
                style: textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          );
        }),
      ),
      actions: [
        TextButton(
          onPressed: () => KazumiDialog.dismiss(context: context),
          child: const Text('취소'),
        ),
      ],
    );
  }
}

class _ModeBuilder extends StatefulWidget {
  const _ModeBuilder({required this.builder});

  final Widget Function(BuildContext, LowMemoryMode, bool) builder;

  @override
  State<_ModeBuilder> createState() => _ModeBuilderState();
}

extension _ModePresentation on LowMemoryMode {
  String get label => switch (this) {
        LowMemoryMode.auto => '네트워크에 따라',
        LowMemoryMode.always => '항상 켜기',
        LowMemoryMode.never => '항상 끄기',
      };

  String get description => switch (this) {
        LowMemoryMode.auto => '모바일 데이터에서는 켜고 Wi-Fi 및 유선에서는 끕니다',
        LowMemoryMode.always => '모든 네트워크에서 캐시와 메모리 사용량을 줄입니다',
        LowMemoryMode.never => '모바일 데이터에서도 전체 캐시를 사용합니다',
      };

  String statusDescription(bool isMetered) => switch (this) {
        LowMemoryMode.auto =>
          isMetered ? '자동 켜짐 · 모바일 데이터에서 캐시 축소' : '자동 꺼짐 · 모바일 데이터 외에는 전체 캐시 사용',
        LowMemoryMode.always => '수동 켜짐 · 모든 네트워크에서 캐시 축소',
        LowMemoryMode.never =>
          isMetered ? '수동 꺼짐 · 모바일 데이터에서 전체 캐시 사용' : '수동 꺼짐 · 전체 캐시 사용',
      };
}

class _ModeBuilderState extends State<_ModeBuilder> {
  late final Stream<void> _settingsChanges = LowMemoryMode.watch();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<void>(
      stream: _settingsChanges,
      builder: (context, _) => ValueListenableBuilder<bool>(
        valueListenable: MeteredNetworkService.listenable,
        builder: (context, isMetered, _) =>
            widget.builder(context, LowMemoryMode.current, isMetered),
      ),
    );
  }
}
