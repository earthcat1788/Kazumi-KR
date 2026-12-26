import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/widget/loading_indicator.dart';
import 'package:kazumi/pages/plugin_editor/rule_management_widgets.dart';
import 'package:kazumi/plugins/plugins.dart';
import 'package:kazumi/plugins/plugins_controller.dart';
import 'package:kazumi/request/config/api_endpoints.dart';
import 'package:kazumi/services/plugin/plugin_import_parser.dart';
import 'package:kazumi/utils/encoding.dart';

enum RuleAddSource { catalog, clipboard, file, create }

Future<RuleAddSource?> showRuleAddDialog(BuildContext context) =>
    KazumiDialog.show<RuleAddSource>(
      context: context,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return _RuleDialog(
          title: '규칙 추가',
          icon: Icons.add_circle_outline_rounded,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final option in [
                (
                  RuleAddSource.catalog,
                  Icons.travel_explore_rounded,
                  '규칙 저장소 탐색',
                  '커뮤니티 규칙 찾기 및 설치'
                ),
                (
                  RuleAddSource.clipboard,
                  Icons.content_paste_rounded,
                  '클립보드에서 가져오기',
                  '규칙 링크 또는 JSON 붙여넣기'
                ),
                (
                  RuleAddSource.file,
                  Icons.file_open_outlined,
                  '파일에서 가져오기',
                  '기기의 JSON 규칙 파일 읽기'
                ),
                (
                  RuleAddSource.create,
                  Icons.edit_note_rounded,
                  '새 규칙',
                  '템플릿으로 시작'
                ),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: option.$1 == RuleAddSource.catalog
                        ? colors.secondaryContainer
                        : colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(
                        option.$1 == RuleAddSource.catalog ? 20 : 12),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      minVerticalPadding: 14,
                      leading: Icon(option.$2, color: colors.onSurfaceVariant),
                      title: Text(option.$3),
                      subtitle: Text(option.$4),
                      trailing:
                          const Icon(Icons.arrow_forward_rounded, size: 20),
                      onTap: () => Navigator.of(context).pop(option.$1),
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('취소')),
          ],
        );
      },
    );

Future<bool> confirmRuleDeletion(
        BuildContext context, Set<String> names) async =>
    await KazumiDialog.show<bool>(
      context: context,
      builder: (context) => _RuleDialog(
        title: names.length == 1 ? '이 규칙 삭제?' : '삭${names.length} 개 규칙?',
        icon: Icons.delete_outline_rounded,
        content: Text(names.take(5).join(', ') + (names.length > 5 ? ' 등' : ''),
            style: Theme.of(context).textTheme.titleMedium),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('유지')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
                minimumSize: const Size(88, 48)),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    ) ??
    false;

Future<void> showRuleShareDialog(BuildContext context, Plugin plugin) async {
  final link = jsonToKazumiBase64(jsonEncode(plugin.toJson()));
  await KazumiDialog.show<void>(
    context: context,
    builder: (context) => _RuleDialog(
      title: '규칙 공유',
      icon: Icons.ios_share_rounded,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(plugin.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('규칙 링크를 복사하세요. 상대방은 〈규칙 추가〉에서 클립보드로 가져올 수 있습니다.'),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16)),
            constraints: const BoxConstraints(maxHeight: 180),
            child: SingleChildScrollView(
              child: SelectableText(link,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontFamily: 'monospace')),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('닫기')),
        FilledButton.icon(
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('링크 복사'),
          onPressed: () async {
            try {
              await Clipboard.setData(ClipboardData(text: link));
              if (!context.mounted) return;
              KazumiDialog.dismiss(context: context);
              KazumiDialog.showToast(message: '규칙 링크를 복사했습니다');
            } catch (_) {
              if (context.mounted) {
                KazumiDialog.showToast(context: context, message: '복사 실패. 다시 시도하세요');
              }
            }
          },
        ),
      ],
    ),
  );
}

Future<void> showRuleImportDialog(
  BuildContext context,
  PluginsController controller, {
  String initialValue = '',
}) =>
    KazumiDialog.show<void>(
      context: context,
      clickMaskDismiss: false,
      builder: (context) =>
          _RuleImportDialog(controller: controller, initialValue: initialValue),
    );

class _RuleImportDialog extends StatefulWidget {
  const _RuleImportDialog(
      {required this.controller, required this.initialValue});
  final PluginsController controller;
  final String initialValue;

  @override
  State<_RuleImportDialog> createState() => _RuleImportDialogState();
}

class _RuleImportDialogState extends State<_RuleImportDialog> {
  late final _text = TextEditingController(text: widget.initialValue);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    if (_saving) return;
    final result = PluginImportParser.parse(_text.text);
    if (result.plugins.isEmpty) {
      setState(() => _error = result.failures.isEmpty
          ? '규칙을 찾지 못했습니다. 규칙 링크나 JSON을 붙여 넣으세요.'
          : result.failures.first);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.updatePlugins(result.plugins);
      if (!mounted) return;
      KazumiDialog.dismiss(context: context);
      KazumiDialog.showToast(
          message: '가져옴 · ${result.plugins.length} 개 규칙'
              ', 중복 건너뜀 ${result.duplicateCount} 개, 실패 ${result.failureCount} 건');
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '저장 실패. 입력 내용은 유지됩니다. 다시 시도하세요.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_saving,
        child: _RuleDialog(
          title: '규칙 가져오기',
          icon: Icons.content_paste_go_rounded,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('여러 개의 kazumi:// 링크, 단일 JSON 또는 JSON 배열을 지원합니다. 같은 이름의 규칙은 대체됩니다.'),
              const SizedBox(height: 20),
              TextField(
                controller: _text,
                enabled: !_saving,
                minLines: 4,
                maxLines: 8,
                onChanged: (_) => setState(() => _error = null),
                decoration: ruleInputDecoration(context,
                        label: '규칙 내용', hint: '규칙 링크나 JSON을 붙여 넣으세요')
                    .copyWith(
                        alignLabelWithHint: true,
                        errorText: _error,
                        errorMaxLines: 4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              child: const Text('취소'),
            ),
            FilledButton.icon(
              onPressed: _saving || _text.text.trim().isEmpty ? null : _import,
              icon: _saving
                  ? const LoadingIndicator(size: 20)
                  : const Icon(Icons.download_rounded, size: 18),
              label: Text(_saving ? '가져오는 중' : '규칙 가져오기'),
            ),
          ],
        ),
      );
}

Future<void> showRuleRepositoryDialog(
        BuildContext context, PluginsController controller) =>
    KazumiDialog.show<void>(
      context: context,
      builder: (context) => _RuleRepositoryDialog(controller: controller),
    );

class _RuleRepositoryDialog extends StatefulWidget {
  const _RuleRepositoryDialog({required this.controller});
  final PluginsController controller;

  @override
  State<_RuleRepositoryDialog> createState() => _RuleRepositoryDialogState();
}

class _RuleRepositoryDialogState extends State<_RuleRepositoryDialog> {
  late final _text =
      TextEditingController(text: widget.controller.ruleRepository);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    late final bool changed;
    try {
      changed = await widget.controller.setRuleRepository(_text.text);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
      return;
    } catch (_) {
      if (mounted) setState(() => _error = '저장 실패. 다시 시도하세요.');
      return;
    }
    if (!mounted) return;
    KazumiDialog.dismiss(context: context);
    if (changed) {
      KazumiDialog.showToast(
          message: widget.controller.ruleRepository.isEmpty
              ? '기본 규칙 저장소로 복원했습니다'
              : '규칙 저장소를 변경했습니다');
    }
  }

  @override
  Widget build(BuildContext context) => _RuleDialog(
        title: '규칙 저장소 주소',
        icon: Icons.link_rounded,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('신뢰할 수 있는 저장소만 추가하세요. 외부 규칙은 임의의 사이트에 접속하고 스크립트를 실행할 수 있습니다.'),
            const SizedBox(height: 20),
            TextField(
              controller: _text,
              autofocus: true,
              keyboardType: TextInputType.url,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _save(),
              decoration: ruleInputDecoration(context,
                      label: '저장소 주소', hint: ApiEndpoints.pluginShop)
                  .copyWith(
                      helperText: 'index.json이 있는 폴더를 입력하세요. 비우면 기본 저장소를 사용합니다',
                      errorText: _error,
                      errorMaxLines: 2),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          FilledButton(onPressed: _save, child: const Text('저장')),
        ],
      );
}

class _RuleDialog extends StatelessWidget {
  const _RuleDialog({
    required this.title,
    required this.icon,
    required this.content,
    required this.actions,
  });

  final String title;
  final IconData icon;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      backgroundColor: colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      constraints: const BoxConstraints(maxWidth: 560),
      insetPadding: const EdgeInsets.all(24),
      scrollable: true,
      icon: Icon(icon, color: colors.secondary, size: 32),
      title: Text(title),
      content: SizedBox(width: 480, child: content),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      actionsOverflowButtonSpacing: 8,
      actions: actions,
    );
  }
}
