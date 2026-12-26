import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'package:kazumi/bean/widget/loading_indicator.dart';
import 'package:kazumi/modules/roads/road_module.dart';
import 'package:kazumi/modules/search/plugin_search_module.dart';
import 'package:kazumi/pages/plugin_editor/rule_management_widgets.dart';
import 'package:kazumi/plugins/api_rule_config.dart';
import 'package:kazumi/plugins/plugins.dart';
import 'package:kazumi/services/logging/logger.dart';

const _h8 = SizedBox(height: 8.0);
const _h12 = SizedBox(height: 12.0);

class PluginTestPage extends StatefulWidget {
  const PluginTestPage({
    super.key,
    required this.plugin,
  });

  final Plugin plugin;

  @override
  State<PluginTestPage> createState() => _PluginTestPageState();
}

class _PluginTestPageState extends State<PluginTestPage> {
  late final Plugin plugin;
  final testKeywordController = TextEditingController();
  final searchRawScrollController = ScrollController();
  final chapterScrollController = ScrollController();
  final fragmentScrollController = ScrollController();

  String searchRaw = "";
  String chapterRaw = "";
  PluginSearchResponse? searchRes;
  List<Road>? chapters;
  bool isTesting = false;
  bool _hasRun = false;
  int _runId = 0;
  String errorMsg = "";
  List<String> searchDiagnostics = [];
  List<String> chapterDiagnostics = [];
  final Map<int, String> _itemFragmentMap = {};
  int? _shownFragmentIndex;

  bool get _hasSearchRaw => searchRaw.isNotEmpty;

  bool get _hasSearchData => searchRes?.data.isNotEmpty ?? false;

  bool get _hasChapters => chapters?.isNotEmpty ?? false;

  bool get _needChapterParse =>
      plugin.chapterMode == RuleMode.api || plugin.chapterRoads.isNotEmpty;

  CancelToken? _testCancelToken;

  @override
  void initState() {
    super.initState();
    plugin = widget.plugin;
    testKeywordController.addListener(
        () => errorMsg.isNotEmpty ? setState(() => errorMsg = "") : null);
  }

  @override
  void dispose() {
    _testCancelToken?.cancel();
    testKeywordController.dispose();
    searchRawScrollController.dispose();
    chapterScrollController.dispose();
    fragmentScrollController.dispose();
    super.dispose();
  }

  void _resetState() => setState(() {
        _runId++;
        isTesting = false;
        _hasRun = false;
        _testCancelToken?.cancel();
        _testCancelToken = null;
        searchRaw = "";
        chapterRaw = "";
        searchRes = null;
        chapters = null;
        errorMsg = "";
        searchDiagnostics = [];
        chapterDiagnostics = [];
        _itemFragmentMap.clear();
        _shownFragmentIndex = null;
      });

  void _toggleFragment(int index) => setState(
      () => _shownFragmentIndex = _shownFragmentIndex == index ? null : index);

  Future<void> _startTest() async {
    if (isTesting) return;
    final keyword = testKeywordController.text.trim();
    if (keyword.isEmpty) {
      setState(() => errorMsg = '테스트할 작품명을 입력하세요.');
      return;
    }
    _resetState();
    // Ignore late responses when cancellation is not honored.
    final runId = _runId;
    final cancelToken = _testCancelToken = CancelToken();
    setState(() {
      isTesting = true;
      _hasRun = true;
    });
    try {
      final searchTrace =
          await plugin.traceSearch(keyword, cancelToken: cancelToken);
      if (!mounted || runId != _runId) return;
      setState(() {
        searchRaw = searchTrace.rawResponse;
        searchRes = searchTrace.response;
        searchDiagnostics = searchTrace.diagnostics;
        _itemFragmentMap.addAll(searchTrace.matchedFragments.asMap());
      });
      if (_hasSearchData && _needChapterParse) {
        final firstItem = searchRes!.data.first;
        if (firstItem.src.isNotEmpty) {
          final chapterTrace = await plugin.traceChapters(firstItem.src,
              cancelToken: cancelToken);
          if (!mounted || runId != _runId) return;
          setState(() {
            chapterRaw = chapterTrace.rawResponse;
            chapters = chapterTrace.roads;
            chapterDiagnostics = chapterTrace.diagnostics;
          });
        }
      }
    } catch (error, stack) {
      if (!mounted || runId != _runId) return;
      KazumiLogger()
          .e('PluginTest: test failed', error: error, stackTrace: stack);
      setState(() => errorMsg = error.toString());
    } finally {
      if (mounted && runId == _runId) setState(() => isTesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SettingsDetailScaffold(
      title: const Text('규칙 테스트'),
      actions: [
        IconButton(
          onPressed: _resetState,
          icon: const Icon(Icons.restart_alt_rounded),
          tooltip: '테스트 초기화',
        ),
        const SizedBox(width: 8),
      ],
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RulePageIntro(
                    title: plugin.name,
                    description: RuleModeText.summary(
                      host: Uri.tryParse(plugin.baseUrl)?.host,
                      searchMode: plugin.searchMode,
                      chapterMode: plugin.chapterMode,
                    ),
                    icon: Icons.science_outlined,
                  ),
                  const SizedBox(height: 20),
                  RuleSection(
                    title: '작품을 검색해 보세요',
                    description: '첫 검색 결과로 회차를 테스트합니다.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildKeywordInput(),
                        const SizedBox(height: 16),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                                minimumSize: const Size(132, 48)),
                            onPressed: isTesting ? _resetState : _startTest,
                            icon: Icon(isTesting
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded),
                            label: Text(isTesting ? '테스트 중지' : '테스트 시작'),
                          ),
                        ),
                        if (isTesting) ...[
                          const SizedBox(height: 16),
                          const LinearProgressIndicator(),
                        ],
                      ],
                    ),
                  ),
                  if (errorMsg.isNotEmpty && !isTesting) ...[
                    const SizedBox(height: 16),
                    _buildErrorWidget(theme),
                  ],
                  const SizedBox(height: 20),
                  _buildExpansionTile(
                      theme: theme,
                      number: 1,
                      title: '검색 요청',
                      subtitle: _getSearchSubtitle(),
                      completed: _hasSearchRaw,
                      expanded: false,
                      child: _buildSearchContent(theme)),
                  _h12,
                  _buildExpansionTile(
                      theme: theme,
                      number: 2,
                      title: '결과 분석',
                      subtitle: _getParseSubtitle(),
                      completed: _hasSearchData,
                      expanded: _hasSearchData,
                      child: _buildParseContent(theme)),
                  _h12,
                  _buildExpansionTile(
                      theme: theme,
                      number: 3,
                      title: '재생 경로',
                      subtitle: _getChapterSubtitle(),
                      completed: _hasChapters,
                      expanded: _hasChapters,
                      child: _buildChapterContent(theme)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpansionTile({
    required ThemeData theme,
    required int number,
    required String title,
    required String subtitle,
    required bool completed,
    required bool expanded,
    required Widget child,
  }) {
    final colors = theme.colorScheme;
    final failed = _hasRun &&
        !isTesting &&
        !completed &&
        switch (number) {
          1 => true,
          2 => _hasSearchRaw,
          _ => _hasSearchData && _needChapterParse,
        };
    final foreground = completed
        ? colors.onTertiaryContainer
        : failed
            ? colors.onErrorContainer
            : colors.onSurfaceVariant;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: ValueKey('$number-$_hasRun-$completed'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: completed
                  ? colors.tertiaryContainer
                  : failed
                      ? colors.errorContainer
                      : colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(completed ? 20 : 12)),
          child: Center(
              child: completed
                  ? Icon(Icons.check_rounded, color: foreground)
                  : failed
                      ? Icon(Icons.error_outline_rounded, color: foreground)
                      : Text('$number',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(color: foreground))),
        ),
        title: Text(title,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant)),
        initiallyExpanded: expanded,
        shape: const Border(),
        collapsedShape: const Border(),
        children: [child],
      ),
    );
  }

  Widget _buildKeywordInput() => TextField(
        controller: testKeywordController,
        decoration: ruleInputDecoration(context,
            label: '테스트 검색어',
            hint: '작품명 입력',
            prefix: const Icon(Icons.search_rounded)),
        enabled: !isTesting,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _startTest(),
      );

  Widget _buildErrorWidget(ThemeData theme) => Container(
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.error_outline, color: theme.colorScheme.error, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(errorMsg,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onErrorContainer)),
              _h8,
              TextButton(
                onPressed: _startTest,
                style: TextButton.styleFrom(
                    backgroundColor:
                        theme.colorScheme.error.withValues(alpha: 0.1)),
                child: Text('다시 테스트',
                    style:
                        TextStyle(color: theme.colorScheme.onErrorContainer)),
              ),
            ]),
          ),
        ]),
      );

  Widget _buildLoading(ThemeData theme) => Center(
        child: LoadingIndicator(
          color: theme.colorScheme.primary,
        ),
      );

  Widget _buildEmpty(String text, ThemeData theme, {bool isError = false}) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isError
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );

  String _getSearchSubtitle() {
    if (isTesting && !_hasSearchRaw) return '사이트 요청 중…';
    if (!_hasSearchRaw) return _hasRun ? '응답 없음' : '시작 대기 중';
    return '${plugin.searchMode == RuleMode.api ? 'JSON' : 'HTML'}길이: ${searchRaw.length} 문자';
  }

  Widget _codePanel(String raw, ThemeData theme,
      {ScrollController? controller}) {
    return Container(
      decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 4, top: 4),
            child: Row(children: [
              Expanded(child: Text('응답 내용', style: theme.textTheme.labelLarge)),
              IconButton(
                  tooltip: '응답 복사',
                  onPressed: () async {
                    try {
                      await Clipboard.setData(ClipboardData(text: raw));
                      if (mounted) {
                        KazumiDialog.showToast(
                            context: context, message: '응답을 복사했습니다');
                      }
                    } catch (_) {
                      if (mounted) {
                        KazumiDialog.showToast(
                            context: context, message: '복사 실패. 다시 시도하세요');
                      }
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18)),
            ]),
          ),
          SizedBox(
            height: 220,
            child: Scrollbar(
              controller: controller,
              child: SingleChildScrollView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: SelectableText(raw,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(fontFamily: 'monospace')),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchContent(ThemeData theme) {
    if (isTesting && !_hasSearchRaw) return _buildLoading(theme);
    if (!_hasSearchRaw) return _buildEmpty('검색어 입력 후 누르세요 · 〈테스트 시작〉.', theme);
    return _codePanel(
        _formattedRaw(searchRaw, isJson: plugin.searchMode == RuleMode.api),
        theme,
        controller: searchRawScrollController);
  }

  String _getParseSubtitle() {
    if (isTesting && !_hasSearchRaw) return '검색 응답 대기 중';
    if (!_hasSearchRaw) return _hasRun ? '유효한 응답 대기 중' : '시작 대기 중';
    if (!_hasSearchData) return '분석 결과 없음';
    final skipped =
        searchDiagnostics.isEmpty ? '' : ', 건너뛰기 ${searchDiagnostics.length} 건';
    return '분석 결과 ${searchRes?.data.length ?? 0} 건$skipped';
  }

  Widget _buildParseContent(ThemeData theme) {
    if (isTesting && !_hasSearchRaw) return _buildLoading(theme);
    if (!_hasSearchRaw) return _buildEmpty('먼저 검색 요청 테스트를 완료하세요', theme);
    if (!_hasSearchData) return _buildEmpty('검색 결과를 분석하지 못했습니다', theme, isError: true);

    return Column(children: [
      _buildDiagnosticsWidget(searchDiagnostics, theme),
      ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: searchRes!.data.length,
        itemBuilder: (_, i) =>
            _buildSearchItemCard(searchRes!.data[i], i, theme),
      ),
      _h8,
    ]);
  }

  Widget _buildDiagnosticsWidget(List<String> diagnostics, ThemeData theme) {
    if (diagnostics.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.warning_amber_outlined,
                color: theme.colorScheme.error, size: 20),
            const SizedBox(width: 8.0),
            Expanded(
                child: Text('일부 노드를 건너뛰었습니다(${diagnostics.length})',
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w500))),
          ]),
          _h8,
          ...diagnostics.map(
            (message) => Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: SelectableText(message,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onErrorContainer)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchItemCard(SearchItem item, int i, ThemeData theme) {
    final isShowingFragment = _shownFragmentIndex == i;
    final fragment = _itemFragmentMap[i] ?? '일치하는 부분 없음';

    return Column(children: [
      Card(
        margin: const EdgeInsets.only(bottom: 8.0),
        elevation: 0,
        color: theme.colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(
                child: Text(
                  '${i + 1}：${item.name}',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w500),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: isTesting ? null : () => _toggleFragment(i),
                icon: Icon(
                  isShowingFragment ? Icons.keyboard_arrow_up : Icons.code,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                tooltip: isShowingFragment ? '일치 부분 숨기기' : '일치 부분 보기',
              ),
            ]),
            _h8,
            Text('링크: ${item.src}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ]),
        ),
      ),
      if (isShowingFragment)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child:
              _codePanel(fragment, theme, controller: fragmentScrollController),
        ),
    ]);
  }

  String _getChapterSubtitle() {
    if (!_hasRun) return '시작 대기 중';
    if (isTesting) return _hasSearchData ? '재생 경로 가져오는 중…' : '검색 결과 대기 중';
    if (!_hasSearchData) return '유효한 검색 결과 대기 중';
    if (!_needChapterParse) return '회차 분석 불필요';
    if (chapters == null) return '회차 데이터 없음';
    final skipped =
        chapterDiagnostics.isEmpty ? '' : ', 건너뛰기 ${chapterDiagnostics.length} 건';
    return '가져옴 · ${chapters?.length ?? 0} 개 재생 경로$skipped';
  }

  Widget _buildChapterContent(ThemeData theme) {
    if (!_needChapterParse) return _buildEmpty('회차 규칙 미입력', theme);
    if (isTesting) return _buildLoading(theme);
    if (!_hasSearchData) return _buildEmpty('먼저 유효한 결과를 분석하세요', theme);
    if (chapters == null) return _buildEmpty('회차 데이터 없음', theme, isError: true);
    if (!_hasChapters) return _buildEmpty('사용 가능한 회차 없음', theme, isError: true);

    return Column(
      children: [
        _buildDiagnosticsWidget(chapterDiagnostics, theme),
        if (chapterRaw.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _codePanel(
                _formattedRaw(chapterRaw,
                    isJson: plugin.chapterMode == RuleMode.api),
                theme),
          ),
        Container(
          padding: const EdgeInsets.all(8.0),
          height: 280,
          child: ListView.builder(
            controller: chapterScrollController,
            itemCount: chapters?.length ?? 0,
            itemBuilder: (_, i) => _buildChapterCard(chapters![i], i, theme),
          ),
        ),
      ],
    );
  }

  String _formattedRaw(String raw, {required bool isJson}) {
    if (!isJson) return raw;
    try {
      return const JsonEncoder.withIndent('  ').convert(jsonDecode(raw));
    } catch (_) {
      return raw;
    }
  }

  Widget _buildChapterCard(Road road, int i, ThemeData theme) => Card(
        margin: const EdgeInsets.only(bottom: 8.0),
        elevation: 0,
        color: theme.colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '재생 경로 ${i + 1}: ${road.name}',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w500),
                ),
                _h8,
                Text('회차 수: ${road.data.length}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                _h8,
                SizedBox(
                  width: double.infinity,
                  height: 120,
                  child: SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...road.identifier.asMap().entries.map(
                                (e) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: SelectableText(
                                    '${e.key + 1}. ${e.value}\n'
                                    '${e.key < road.data.length ? road.data[e.key] : ''}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                              ),
                        ]),
                  ),
                ),
              ]),
        ),
      );
}
