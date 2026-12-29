import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_large_app_bar.dart';
import 'package:kazumi/bean/widget/empty_state_widget.dart';
import 'package:kazumi/bean/widget/fab_menu.dart';
import 'package:kazumi/bean/widget/floating_toolbar.dart';
import 'package:kazumi/bean/widget/loading_indicator.dart';
import 'package:kazumi/bean/widget/split_list_row.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';
import 'package:kazumi/bean/widget/two_pane_layout.dart';
import 'package:kazumi/pages/plugin_editor/plugin_detail_view.dart';
import 'package:kazumi/pages/plugin_editor/plugin_update_actions.dart';
import 'package:kazumi/pages/plugin_editor/rule_dialogs.dart';
import 'package:kazumi/pages/plugin_editor/rule_management_widgets.dart';
import 'package:kazumi/plugins/plugins.dart';
import 'package:kazumi/plugins/plugins_controller.dart';
import 'package:kazumi/services/logging/logger.dart';
import 'package:kazumi/services/plugin/plugin_import_parser.dart';
import 'package:material_new_shapes/material_new_shapes.dart';

class PluginViewPage extends StatefulWidget {
  const PluginViewPage({super.key, required this.controller});
  final PluginsController controller;

  @override
  State<PluginViewPage> createState() => _PluginViewPageState();
}

class _PluginViewPageState extends State<PluginViewPage> {
  PluginsController get _controller => widget.controller;
  final _search = TextEditingController();
  final Set<String> _selectedKeys = {};
  bool _searching = false;
  bool _selecting = false;
  bool _updating = false;
  bool _deleting = false;
  bool _catalogFailed = false;
  String? _detailName;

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

  Future<void> _importFromClipboard() async {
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
        _selectedKeys.clear();
      });

  bool _isSelected(Plugin plugin) =>
      _selectedKeys.contains(pluginNameKey(plugin.name));

  Set<String> get _selectedNames => {
        for (final plugin in _controller.pluginList)
          if (_isSelected(plugin)) plugin.name,
      };

  void _toggleSelection(Plugin plugin) => setState(() {
        final key = pluginNameKey(plugin.name);
        if (!_selectedKeys.add(key)) _selectedKeys.remove(key);
      });

  Future<void> _deleteSelected() async {
    final names = _selectedNames;
    if (!await confirmRuleDeletion(context, names) || !mounted) return;
    setState(() => _deleting = true);
    final removed = await removePluginsWithFeedback(_controller, names);
    if (!mounted) return;
    setState(() => _deleting = false);
    if (removed) _leaveSelection();
  }

  void _toggleSelectAll(List<Plugin> visible) => setState(() {
        final keys = visible.map((plugin) => pluginNameKey(plugin.name));
        if (_selectedKeys.containsAll(keys)) {
          _selectedKeys.removeAll(keys);
        } else {
          _selectedKeys.addAll(keys);
        }
      });

  void _leaveSearch() => setState(() {
        _searching = false;
        _search.clear();
      });

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_selecting && !_searching,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _selecting ? _leaveSelection() : _leaveSearch();
        },
        child: LayoutBuilder(
          builder: (context, constraints) => Observer(builder: (context) {
            final all = _controller.pluginList.toList();
            if (all.isEmpty || !TwoPaneLayout.fits(constraints)) {
              return _buildList(all);
            }
            final current = _controller.pluginNamed(_detailName ?? '')?.name ??
                all.first.name;
            return TwoPaneLayout(
              leading: _buildList(all, current: current),
              detail: SingleChildScrollView(
                key: ValueKey(current),
                child: PluginDetailView(name: current, controller: _controller),
              ),
            );
          }),
        ),
      );

  /// [current] is the rule in the detail pane, null without one.
  Widget _buildList(List<Plugin> all, {String? current}) {
    final colors = Theme.of(context).colorScheme;
    final updates = all
        .where((plugin) =>
            _controller.pluginUpdateStatus(plugin) ==
            PluginUpdateAvailability.updatable)
        .toList();
    final query = _search.text.trim().toLowerCase();
    final visible = all
        .where((plugin) =>
            plugin.name.toLowerCase().contains(query) ||
            plugin.baseUrl.toLowerCase().contains(query))
        .toList();
    final canReorder = query.isEmpty && !_selecting;
    return Scaffold(
      floatingActionButtonLocation: _selecting
          ? FloatingActionButtonLocation.centerFloat
          : FloatingActionButtonLocation.endFloat,
      floatingActionButton: _selecting
          ? _buildSelectionToolbar(visible)
          : FabMenu(tooltip: '규칙 추가', items: [
              FabMenuItem(
                icon: Icons.edit_note_rounded,
                label: '새 규칙',
                onPressed: () => context.pushNamed('/settings/plugin/editor',
                    arguments: Plugin.fromTemplate()),
              ),
              FabMenuItem(
                icon: Icons.file_open_rounded,
                label: '파일에서 가져오기',
                onPressed: _importFromFile,
              ),
              FabMenuItem(
                icon: Icons.content_paste_rounded,
                label: '클립보드에서 가져오기',
                onPressed: _importFromClipboard,
              ),
              FabMenuItem(
                icon: Icons.storefront_rounded,
                label: '규칙 저장소',
                onPressed: () => context.pushNamed('/settings/plugin/shop'),
              ),
            ]),
      body: CustomScrollView(slivers: [
        SettingsLargeAppBar(
          title: '규칙',
          subtitle: all.isEmpty
              ? null
              : [
                  '${all.length} 개 재생 소스',
                  if (updates.isNotEmpty) '${updates.length} 개 업데이트 가능',
                ].join(' · '),
          searchField: _searching
              ? RuleSearchField(
                  controller: _search,
                  hint: '검색 규칙',
                  onChanged: (_) => setState(() {}),
                  onClose: _leaveSearch,
                )
              : null,
          actions: [
            if (!_searching && all.isNotEmpty) ...[
              IconButton(
                tooltip: '검색 규칙',
                onPressed: () => setState(() => _searching = true),
                icon: const Icon(Icons.search_rounded),
              ),
              IconButton(
                tooltip: '일괄 선택',
                onPressed:
                    _selecting ? null : () => setState(() => _selecting = true),
                icon: const Icon(Icons.checklist_rounded),
              ),
            ],
          ],
        ),
        SliverToBoxAdapter(
          child: AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubicEmphasized,
            alignment: Alignment.topCenter,
            child: _searching || (updates.isEmpty && !_catalogFailed)
                ? const SizedBox(width: double.infinity, height: 8)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: _buildUpdateRow(updates, primary: current == null),
                  ),
          ),
        ),
        if (visible.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: all.isEmpty
                ? GeneralEmptyState(
                    icon: Icons.extension_rounded,
                    title: '설치한 규칙이 없습니다',
                    actions: [
                      StateActionButton(
                        onPressed: () =>
                            context.pushNamed('/settings/plugin/shop'),
                        icon: Icons.storefront_rounded,
                        text: '규칙 저장소 탐색',
                      ),
                    ],
                  )
                : const GeneralEmptyState(
                    icon: Icons.search_off_rounded, title: '일치하는 규칙이 없습니다'),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 104),
            sliver: SliverReorderableList(
              itemCount: visible.length,
              proxyDecorator: (child, index, animation) => Material(
                elevation: 8,
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: child,
              ),
              onReorderItem: (oldIndex, newIndex) => unawaited(
                  reorderPluginWithFeedback(_controller, oldIndex, newIndex)),
              itemBuilder: (context, index) => Padding(
                key: ValueKey(visible[index].name),
                padding: const EdgeInsets.only(bottom: splitListRowGap),
                child: _buildRow(
                  visible[index],
                  index: index,
                  last: index == visible.length - 1,
                  canReorder: canReorder,
                  current: current,
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _buildUpdateRow(List<Plugin> updates, {required bool primary}) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final failed = updates.isEmpty;
    return Row(spacing: 16, children: [
      StateIconBadge(
        icon: failed ? Icons.cloud_off_rounded : Icons.sync_rounded,
        shape: MaterialShapes.sunny,
        size: 56,
        iconSize: 24,
        backgroundColor:
            failed ? colors.surfaceContainerHighest : colors.primaryContainer,
        foregroundColor:
            failed ? colors.onSurfaceVariant : colors.onPrimaryContainer,
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              failed ? '업데이트를 확인할 수 없습니다' : '${updates.length} 개 규칙 업데이트 가능',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              failed
                  ? '설치된 규칙은 계속 사용할 수 있습니다'
                  : updates.map((plugin) => plugin.name).join('、'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
      if (failed)
        StateActionButton.tonal(onPressed: _loadUpdateStatus, text: '다시 시도')
      else
        (primary ? FilledButton.new : FilledButton.tonal)(
          style: StateActionButton.styleOf(context),
          onPressed: _updating ? null : _updateAll,
          child:
              _updating ? const LoadingIndicator(size: 24) : const Text('업데이트'),
        ),
    ]);
  }

  Widget _buildRow(
    Plugin plugin, {
    required int index,
    required bool last,
    required bool canReorder,
    required String? current,
  }) {
    final colors = Theme.of(context).colorScheme;
    final name = plugin.name;
    final checked = _isSelected(plugin);
    final highlighted = _selecting ? checked : name == current;
    return SplitListRow(
      first: index == 0,
      last: last,
      selected: highlighted,
      onTap: _selecting
          ? () => _toggleSelection(plugin)
          : current != null
              ? () => setState(() => _detailName = name)
              : () =>
                  context.pushNamed('/settings/plugin/detail', arguments: name),
      onLongPress: _selecting
          ? null
          : () => setState(() {
                _selecting = true;
                _selectedKeys.add(pluginNameKey(name));
              }),
      child: Semantics(
        selected: highlighted,
        child: Padding(
          padding:
              EdgeInsetsDirectional.fromSTEB(16, 12, canReorder ? 4 : 16, 12),
          child: Row(children: [
            checked
                ? StateIconBadge(
                    icon: Icons.check_rounded,
                    shape: RuleAvatar.shapeOf(name),
                    size: 48,
                    iconSize: 24,
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                  )
                : RuleAvatar(
                    name: name,
                    size: 48,
                    color: highlighted ? colors.primary : null,
                    foreground: highlighted ? colors.onPrimary : null,
                  ),
            const SizedBox(width: 16),
            Expanded(
              child: RuleRowTitle(
                  name: name, subtitle: ruleHostOf(plugin.baseUrl)),
            ),
            if (_controller.validityTracker.isSearchValid(name))
              Tooltip(
                message: '검색 통과',
                child: Icon(Icons.verified_rounded,
                    size: 20, color: colors.tertiary),
              ),
            if (canReorder)
              Tooltip(
                message: '끌어서 정렬',
                child: ReorderableDragStartListener(
                  index: index,
                  child: SizedBox.square(
                    dimension: 48,
                    child: Icon(Icons.drag_handle_rounded,
                        color: colors.onSurfaceVariant),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _buildSelectionToolbar(List<Plugin> visible) {
    final count = _selectedNames.length;
    return SelectionToolbar(
      label: '선택됨 $count 건',
      allSelected: visible.every(_isSelected),
      onClose: _leaveSelection,
      onToggleAll: visible.isEmpty ? null : () => _toggleSelectAll(visible),
      onDelete: count == 0 || _deleting ? null : _deleteSelected,
    );
  }
}
