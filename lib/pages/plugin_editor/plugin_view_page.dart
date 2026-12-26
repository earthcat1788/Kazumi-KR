import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/bean/card/rule_card.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'package:kazumi/bean/widget/kazumi_menu.dart';
import 'package:kazumi/bean/widget/loading_indicator.dart';
import 'package:kazumi/bean/widget/empty_state_widget.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';
import 'package:kazumi/pages/plugin_editor/plugin_update_actions.dart';
import 'package:kazumi/pages/plugin_editor/rule_dialogs.dart';
import 'package:kazumi/pages/plugin_editor/rule_management_widgets.dart';
import 'package:kazumi/plugins/plugins.dart';
import 'package:kazumi/plugins/plugins_controller.dart';
import 'package:kazumi/services/logging/logger.dart';
import 'package:kazumi/services/plugin/plugin_import_parser.dart';

class PluginViewPage extends StatefulWidget {
  const PluginViewPage({super.key, required this.controller});
  final PluginsController controller;

  @override
  State<PluginViewPage> createState() => _PluginViewPageState();
}

class _PluginViewPageState extends State<PluginViewPage> {
  PluginsController get _controller => widget.controller;
  final _search = TextEditingController();
  final Set<String> _selected = {};
  final Set<String> _updatingNames = {};
  bool _selecting = false;
  bool _updatesOnly = false;
  bool _updating = false;
  bool _deleting = false;
  bool _catalogFailed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadUpdateStatus());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadUpdateStatus() async {
    try {
      await _controller.ensurePluginCatalog();
      if (mounted) setState(() => _catalogFailed = false);
    } catch (_) {
      if (mounted) setState(() => _catalogFailed = true);
    }
  }

  Future<void> _updateAll() async {
    if (_updating) return;
    setState(() => _updating = true);
    await updateAllPluginsWithFeedback(_controller, ensureCatalog: true);
    if (mounted) {
      setState(() {
        _updating = false;
        _catalogFailed = !_controller.isPluginCatalogFresh;
      });
    }
  }

  Future<void> _add() async {
    final source = await showRuleAddDialog(context);
    if (!mounted || source == null) return;
    switch (source) {
      case RuleAddSource.catalog:
        context.pushNamed('/settings/plugin/shop');
      case RuleAddSource.create:
        context.pushNamed('/settings/plugin/editor',
            arguments: Plugin.fromTemplate());
      case RuleAddSource.clipboard:
        String? initialValue;
        try {
          initialValue = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
        } catch (_) {
          initialValue = null;
        }
        if (mounted) {
          await showRuleImportDialog(context, _controller,
              initialValue: initialValue ?? '');
        }
      case RuleAddSource.file:
        await _importFromFile();
    }
  }

  Future<void> _importFromFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['json'],
          withData: true);
      if (result == null) return;
      final file = result.files.single;
      final bytes = file.bytes ??
          (file.path == null ? null : await File(file.path!).readAsBytes());
      if (bytes == null) throw const FileSystemException('선택한 파일을 읽을 수 없습니다');
      final parsed = PluginImportParser.parse(utf8.decode(bytes));
      if (parsed.plugins.isEmpty) {
        KazumiDialog.showToast(
            message: parsed.failures.isEmpty
                ? '가져올 규칙이 없습니다'
                : parsed.failures.first);
        return;
      }
      await _controller.updatePlugins(parsed.plugins);
      KazumiDialog.showToast(
          message: '가져옴 · ${parsed.plugins.length} 개 규칙, '
              '중복 건너뜀 ${parsed.duplicateCount} 개, 실패 ${parsed.failureCount} 건');
    } catch (error, stackTrace) {
      KazumiLogger().e('Plugin: failed to import rules from file',
          error: error, stackTrace: stackTrace);
      KazumiDialog.showToast(message: '규칙 파일 가져오기 실패: $error');
    }
  }

  void _leaveSelection() => setState(() {
        _selecting = false;
        _selected.clear();
      });

  void _toggleSelection(String name) => setState(() {
        if (!_selected.add(name)) _selected.remove(name);
      });

  Future<void> _delete(Set<String> names) async {
    if (_deleting || names.isEmpty) return;
    setState(() => _deleting = true);
    final confirmed = await confirmRuleDeletion(context, names);
    if (!mounted) return;
    if (!confirmed) {
      setState(() => _deleting = false);
      return;
    }
    try {
      await _controller.removePlugins(names);
      if (mounted) _leaveSelection();
      KazumiDialog.showToast(message: '삭제됨 · ${names.length} 개 규칙');
    } catch (_) {
      KazumiDialog.showToast(message: '규칙 삭제 실패. 다시 시도하세요');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    try {
      await _controller.onReorder(oldIndex, newIndex);
    } catch (_) {
      KazumiDialog.showToast(message: '규칙 순서 저장 실패');
    }
  }

  Future<void> _updateOne(Plugin plugin) async {
    if (_updating || !_updatingNames.add(plugin.name)) return;
    setState(() {});
    try {
      await _controller.ensurePluginCatalog();
      final state = _controller.pluginUpdateStatus(plugin);
      if (state == PluginUpdateAvailability.updatable) {
        await updatePluginWithFeedback(_controller, plugin.name,
            installing: false);
      } else {
        KazumiDialog.showToast(
            message: state == PluginUpdateAvailability.notInCatalog
                ? '저장소에 이 규칙이 없습니다'
                : '최신 규칙입니다');
      }
    } catch (_) {
      KazumiDialog.showToast(message: '규칙 업데이트 확인 실패');
    } finally {
      if (mounted) setState(() => _updatingNames.remove(plugin.name));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_selecting,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _selecting) _leaveSelection();
        },
        child: SettingsDetailScaffold(
          title: Text(_selecting ? '선택됨 · ${_selected.length} 건' : '규칙 관리'),
          leading: _selecting
              ? IconButton(
                  tooltip: '다중 선택 종료',
                  onPressed: _leaveSelection,
                  icon: const Icon(Icons.close_rounded))
              : null,
          actions: [
            if (_selecting)
              IconButton(
                tooltip: '선택한 규칙 삭제',
                onPressed: _selected.isEmpty || _deleting
                    ? null
                    : () => _delete(Set.of(_selected)),
                icon: const Icon(Icons.delete_outline_rounded),
              )
            else
              IconButton(
                tooltip: '일괄 선택',
                onPressed: () => setState(() => _selecting = true),
                icon: const Icon(Icons.checklist_rounded),
              ),
            const SizedBox(width: 8),
          ],
          body: SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Observer(builder: (context) {
                  final colors = Theme.of(context).colorScheme;
                  final all = _controller.pluginList.toList();
                  final updates = all
                      .where((p) =>
                          _controller.pluginUpdateStatus(p) ==
                          PluginUpdateAvailability.updatable)
                      .length;
                  final query = _search.text.trim().toLowerCase();
                  final visible = all
                      .where((p) =>
                          (p.name.toLowerCase().contains(query) ||
                              p.baseUrl.toLowerCase().contains(query)) &&
                          (!_updatesOnly ||
                              _controller.pluginUpdateStatus(p) ==
                                  PluginUpdateAvailability.updatable))
                      .toList();
                  final canReorder =
                      query.isEmpty && !_updatesOnly && !_selecting;
                  return ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    buildDefaultDragHandles: false,
                    proxyDecorator: (child, index, animation) => Material(
                        elevation: 0, color: Colors.transparent, child: child),
                    onReorderItem: (oldIndex, newIndex) =>
                        unawaited(_reorder(oldIndex, newIndex)),
                    header: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        RulePageIntro(
                          title: '내 규칙',
                          description: '목록 순서대로 제공처가 표시됩니다',
                          icon: Icons.extension_rounded,
                          actions: [
                            FilledButton.icon(
                                style: FilledButton.styleFrom(
                                    minimumSize: const Size(120, 48)),
                                onPressed: _add,
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('규칙 추가')),
                            FilledButton.tonalIcon(
                                style: FilledButton.styleFrom(
                                    minimumSize: const Size(120, 48)),
                                onPressed: () =>
                                    context.pushNamed('/settings/plugin/shop'),
                                icon: const Icon(Icons.travel_explore_rounded),
                                label: const Text('규칙 저장소')),
                          ],
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          decoration: ruleInputDecoration(context,
                              hint: '이름 또는 사이트 검색',
                              prefix: const Icon(Icons.search_rounded),
                              suffix: query.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: '검색어 지우기',
                                      onPressed: () => setState(_search.clear),
                                      icon: const Icon(Icons.close_rounded))),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            FilterChip(
                                label: Text('전체 ${all.length}'),
                                selected: !_updatesOnly,
                                onSelected: (_) =>
                                    setState(() => _updatesOnly = false)),
                            FilterChip(
                                label: Text('업데이트 가능 $updates'),
                                selected: _updatesOnly,
                                onSelected: (value) =>
                                    setState(() => _updatesOnly = value)),
                            TextButton.icon(
                                onPressed:
                                    _updating || _updatingNames.isNotEmpty
                                        ? null
                                        : _updateAll,
                                icon: _updating
                                    ? const LoadingIndicator(size: 20)
                                    : const Icon(Icons.sync_rounded, size: 20),
                                label: Text(_updating ? '업데이트 중' : '모두 업데이트')),
                            if (_selecting)
                              TextButton(
                                  onPressed: () => setState(() {
                                        if (visible.every((p) =>
                                            _selected.contains(p.name))) {
                                          _selected.removeAll(
                                              visible.map((p) => p.name));
                                        } else {
                                          _selected.addAll(
                                              visible.map((p) => p.name));
                                        }
                                      }),
                                  child: Text(visible.isNotEmpty &&
                                          visible.every(
                                              (p) => _selected.contains(p.name))
                                      ? '전체 선택 해제'
                                      : '현재 목록 전체 선택')),
                          ],
                        ),
                        if (_catalogFailed)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text('업데이트를 확인할 수 없습니다. 설치된 규칙은 계속 사용할 수 있습니다.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                          color: colors.onSurfaceVariant))),
                        const SizedBox(height: 8),
                      ],
                    ),
                    footer: all.isEmpty
                        ? const GeneralEmptyState(
                            icon: Icons.extension_rounded,
                            title: '설치한 규칙이 없습니다',
                          )
                        : visible.isEmpty
                            ? GeneralEmptyState(
                                icon: Icons.search_off_rounded,
                                title: _updatesOnly && query.isEmpty
                                    ? '업데이트할 규칙이 없습니다'
                                    : '조건에 맞는 규칙이 없습니다',
                                actions: [
                                  StateActionButton.tonal(
                                      onPressed: () => setState(() {
                                            _search.clear();
                                            _updatesOnly = false;
                                          }),
                                      text: '전체 규칙 보기'),
                                ],
                              )
                            : null,
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final plugin = visible[index];
                      final actualIndex = all.indexOf(plugin);
                      final updatable =
                          _controller.pluginUpdateStatus(plugin) ==
                              PluginUpdateAvailability.updatable;
                      return RuleCard(
                        key: ValueKey(plugin.name),
                        title: plugin.name,
                        subtitle: Uri.tryParse(plugin.baseUrl)?.host ??
                            plugin.baseUrl,
                        selected: _selected.contains(plugin.name),
                        onTap: () {
                          if (_selecting) {
                            _toggleSelection(plugin.name);
                          } else {
                            context.pushNamed('/settings/plugin/editor',
                                arguments: plugin);
                          }
                        },
                        onLongPress: () => setState(() {
                          _selecting = true;
                          _selected.add(plugin.name);
                        }),
                        tags: [
                          RuleTag(
                              label: plugin.version,
                              background: colors.surfaceContainerHighest,
                              foreground: colors.onSurfaceVariant),
                          if (updatable)
                            RuleTag(
                                label: '업데이트 가능',
                                background: colors.secondaryContainer,
                                foreground: colors.onSecondaryContainer),
                          if (_controller.validityTracker
                              .isSearchValid(plugin.name))
                            RuleTag(
                                label: '검색 통과',
                                background: colors.tertiaryContainer,
                                foreground: colors.onTertiaryContainer),
                        ],
                        trailing:
                            Row(mainAxisSize: MainAxisSize.min, children: [
                          if (_selecting)
                            Checkbox(
                                value: _selected.contains(plugin.name),
                                semanticLabel: '선택 ${plugin.name}',
                                onChanged: (_) => _toggleSelection(plugin.name))
                          else if (_updatingNames.contains(plugin.name))
                            const Padding(
                                padding: EdgeInsets.all(12),
                                child: LoadingIndicator(size: 24))
                          else
                            _menu(plugin, actualIndex),
                          if (canReorder)
                            Tooltip(
                              message: '끌어서 정렬',
                              child: ReorderableDragStartListener(
                                index: index,
                                child: const SizedBox.square(
                                    dimension: 48,
                                    child: Icon(Icons.drag_indicator_rounded)),
                              ),
                            ),
                        ]),
                      );
                    },
                  );
                }),
              ),
            ),
          ),
        ),
      );

  Widget _menu(Plugin plugin, int index) => KazumiMenuButton(
        style: MenuStyle(
          shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
        ),
        builder: (context, toggle) => IconButton(
            tooltip: '${plugin.name} 추가 작업',
            onPressed: toggle,
            icon: const Icon(Icons.more_horiz_rounded)),
        menuChildren: [
          KazumiMenuItem(
              onPressed: () => context.pushNamed('/settings/plugin/editor',
                  arguments: plugin),
              label: '규칙 편집'),
          KazumiMenuItem(
              onPressed: () =>
                  context.pushNamed('/settings/plugin/test', arguments: plugin),
              label: '규칙 테스트'),
          KazumiMenuItem(
              onPressed: _updating ? null : () => _updateOne(plugin),
              label: '업데이트 확인'),
          KazumiMenuItem(
              onPressed: () => showRuleShareDialog(context, plugin),
              label: '규칙 공유'),
          const Divider(),
          KazumiMenuItem(
              onPressed: index == 0 ? null : () => _reorder(index, index - 1),
              label: '위로'),
          KazumiMenuItem(
              onPressed: index == _controller.pluginList.length - 1
                  ? null
                  : () => _reorder(index, index + 1),
              label: '아래로'),
          const Divider(),
          KazumiMenuItem(
              destructive: true,
              onPressed: _deleting ? null : () => _delete({plugin.name}),
              label: '규칙 삭제'),
        ],
      );
}
