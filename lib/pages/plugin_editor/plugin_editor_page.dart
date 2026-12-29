import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'package:kazumi/bean/settings/settings_large_app_bar.dart';
import 'package:kazumi/bean/widget/content_section.dart';
import 'package:kazumi/bean/widget/floating_toolbar.dart';
import 'package:kazumi/bean/widget/loading_indicator.dart';
import 'package:kazumi/bean/widget/split_list_row.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';
import 'package:kazumi/bean/widget/two_pane_layout.dart';
import 'package:kazumi/pages/plugin_editor/rule_dialogs.dart';
import 'package:kazumi/pages/plugin_editor/rule_management_widgets.dart';
import 'package:kazumi/pages/plugin_editor/editor_form_widgets.dart';
import 'package:kazumi/plugins/anti_crawler_config.dart';
import 'package:kazumi/plugins/api_rule_config.dart';
import 'package:kazumi/plugins/plugins.dart';
import 'package:kazumi/plugins/plugins_controller.dart';
import 'package:kazumi/request/config/api_endpoints.dart';
import 'package:kazumi/services/plugin/api_rule_engine.dart';

abstract final class _RuleEditorText {
  static const createRule = '새 규칙';
  static const editRule = '규칙 편집';
  static const testRule = '규칙 테스트';
  static const save = '저장';

  static const modeXPath = RuleModeText.xpath;
  static const modeApi = RuleModeText.api;
  static const methodGet = 'GET';
  static const methodPost = 'POST';
  static const bodyTypeNone = '없음';
  static const bodyTypeJson = 'JSON';
  static const bodyTypeForm = '양식';
  static const formatNested = '중첩 JSON';
  static const formatDelimited = '구분 문자열';

  static const legacyParser = '간편 분석';
  static const legacyParserDesc = '최신 분석기 대신 간편 분석기 사용';
  static const adBlocker = '광고 필터';
  static const adBlockerDesc = 'HLS 광고 필터 사용';

  static const antiCrawlerEnable = '자동 수집 차단 대응';
  static const antiCrawlerEnableDesc = '검색 실패 시 재시도 대신 인증 버튼 표시';
  static const captchaTypeLabel = '인증 유형';
  static const captchaTypeImage = CaptchaTypeText.image;
  static const captchaTypeAutoClick = CaptchaTypeText.autoClick;
  static const captchaTypeScript = CaptchaTypeText.script;
  static const captchaTypeImageDesc = '인증 이미지를 보고 직접 입력합니다';
  static const captchaTypeAutoClickDesc = '인증 버튼이 감지되면 자동으로 클릭합니다';
  static const captchaTypeScriptDesc = '페이지를 불러온 후 규칙의 인증 스크립트를 실행합니다';
  static const captchaTypeUnknownDesc = '알 수 없는 인증 유형';
  static const captchaDetectTypeLabel = '인증 페이지 감지 방법';
  static const captchaDetectTypeDesc = '이 표식을 우선 사용해 검색 응답이 인증 페이지인지 판단합니다';
  static const captchaDetectText = '텍스트';
  static const captchaDetectRegex = '정규식';
  static const captchaDetectValueHintText = '본인 인증';
  static const captchaDetectValueHintRegex = '본인 인증|smart_verify';
  static const captchaDetectValueHintXPath = '//button[@id="verify"]';
  static const captchaImageHint = '//img[@class="captcha"]';
  static const captchaInputHint = '//input[@name="captcha"]';
  static const captchaButtonHint = '//button[@type="submit"]';
  static const captchaScriptHint =
      'KazumiCaptcha.log("ready"); KazumiCaptcha.done();';

  static const groupNetwork = '네트워크 설정';
  static const groupAntiCrawler = '자동 수집 차단 대응';

  static const ruleName = '규칙 이름';
  static const ruleVersion = '규칙 버전';
  static const baseUrl = '기본 주소(URL)';
  static const searchRuleType = '검색 규칙 유형';
  static const chapterRuleType = '회차 규칙 유형';

  static const searchUrl = '검색 주소(URL)';
  static const searchListXPath = '검색 결과 목록(XPath)';
  static const itemNameXPath = '항목 이름(XPath)';
  static const itemLinkXPath = '항목 링크(XPath)';
  static const roadListXPath = '재생 경로 목록(XPath)';
  static const episodeListXPath = '회차 목록(XPath)';

  static const searchMethod = '검색 요청 방식';
  static const searchRequestUrl = '검색 요청 주소(URL)';
  static const searchHeaders = '검색 요청 헤더(JSON)';
  static const searchQuery = '검색 쿼리 매개변수(JSON)';
  static const searchBodyType = '검색 요청 본문 유형';
  static const searchBody = '검색 요청 본문(JSON)';
  static const searchListPath = '검색 결과 목록 경로(JSONPath)';
  static const itemNamePath = '항목 이름 경로(JSONPath, 항목 기준)';
  static const itemSourcePath = '항목 출처 경로(JSONPath, 항목 기준)';
  static const detailPageUrl = '상세 페이지 주소 양식(URL, 선택)';
  static const detailPageUrlHelper = '@source 항목 출처로 대체, 예시 https://site/GV@source';

  static const chapterMethod = '회차 요청 방식';
  static const chapterRequestUrl = '회차 요청 주소(URL)';
  static const chapterHeaders = '회차 요청 헤더(JSON)';
  static const chapterQuery = '회차 쿼리 매개변수(JSON)';
  static const chapterBodyType = '회차 요청 본문 유형';
  static const chapterBody = '회차 요청 본문(JSON)';
  static const chapterResponseFormat = '회차 응답 형식';
  static const roadListPath = '재생 경로 목록(JSONPath, 비우면 단일 경로)';
  static const roadNamePath = '경로 이름 위치(JSONPath, 경로 기준)';
  static const episodeListPath = '회차 목록 위치(JSONPath, 경로 기준)';
  static const episodeNamePath = '회차 이름 위치(JSONPath, 회차 기준)';
  static const playbackEntryPath = '재생 주소 위치(JSONPath, 재생 페이지 양식 사용 시 생략 가능)';
  static const playbackEntryPathHelper = '회차에서 WebView에 전달할 페이지 또는 미디어 직접 주소를 읽습니다.';
  static const roadNamesPath = '경로 이름 문자열 위치(JSONPath)';
  static const roadEpisodesPath = '회차 문자열 위치(JSONPath)';
  static const roadSeparator = '경로 구분자';
  static const episodeSeparator = '회차 구분자';
  static const fieldSeparator = '이름 및 주소 구분자';
  static const responseVariables = '응답 변수(JSON, 변수명 → JSONPath)';
  static const playPageUrl = '재생 페이지 주소 양식(URL, 선택)';
  static const playPageUrlHelper = '사용 가능 변수: @source, @episodeUrl, '
      '@roadIndex/@episodeIndex(0부터), @roadNumber/@episodeNumber(1부터)'
      ' 및 응답 변수.';
  static const playPageQuery = '재생 페이지 쿼리 매개변수(JSON)';
  static const playPageQueryHelper = '주소 양식과 같은 변수를 사용하며 최종 URL 쿼리에 병합됩니다.';

  static const userAgent = '사용자 에이전트(User-Agent)';
  static const userAgentHelper = '플레이어와 다운로더에만 적용.';
  static const referer = '재생 요청 출처(Referer)';
  static const refererHelper = '플레이어와 다운로더에만 적용.';

  static const captchaDetectValue = '인증 페이지 감지 값';
  static const captchaDetectValueHelper = '비우면 인증 이미지 또는 인증 버튼의 XPath로 감지합니다.';
  static const captchaImage = '인증 이미지(XPath)';
  static const captchaInput = '인증 코드 입력란(XPath)';
  static const captchaSubmitButton = '인증 제출 버튼(XPath)';
  static const verifyButton = '인증 버튼(XPath)';
  static const captchaScript = '인증 스크립트(JavaScript)';
  static const captchaScriptHelper =
      '호출 가능 KazumiCaptcha.log, clicked, done 및 fail.';
}

class PluginEditorPage extends StatefulWidget {
  const PluginEditorPage({
    super.key,
    required this.plugin,
    required this.controller,
  });

  final Plugin plugin;
  final PluginsController controller;

  @override
  State<PluginEditorPage> createState() => _PluginEditorPageState();
}

class _PluginEditorPageState extends State<PluginEditorPage> {
  PluginsController get pluginsController => widget.controller;
  final _formScroll = ScrollController();
  int _section = 0;
  bool _saving = false;
  String? _editorError;
  final TextEditingController nameController = TextEditingController();
  final TextEditingController versionController = TextEditingController();
  final TextEditingController userAgentController = TextEditingController();
  final TextEditingController baseURLController = TextEditingController();
  final TextEditingController searchURLController = TextEditingController();
  final TextEditingController searchListController = TextEditingController();
  final TextEditingController searchNameController = TextEditingController();
  final TextEditingController searchResultController = TextEditingController();
  final TextEditingController chapterRoadsController = TextEditingController();
  final TextEditingController chapterResultController = TextEditingController();
  final TextEditingController refererController = TextEditingController();
  final TextEditingController searchApiURLController = TextEditingController();
  final TextEditingController searchApiHeadersController =
      TextEditingController();
  final TextEditingController searchApiQueryController =
      TextEditingController();
  final TextEditingController searchApiBodyController = TextEditingController();
  final TextEditingController searchApiListPathController =
      TextEditingController();
  final TextEditingController searchApiNamePathController =
      TextEditingController();
  final TextEditingController searchApiSourcePathController =
      TextEditingController();
  final TextEditingController searchApiSourceTemplateController =
      TextEditingController();
  final TextEditingController chapterApiURLController = TextEditingController();
  final TextEditingController chapterApiHeadersController =
      TextEditingController();
  final TextEditingController chapterApiQueryController =
      TextEditingController();
  final TextEditingController chapterApiBodyController =
      TextEditingController();
  final TextEditingController chapterApiRoadsPathController =
      TextEditingController();
  final TextEditingController chapterApiRoadNamePathController =
      TextEditingController();
  final TextEditingController chapterApiEpisodesPathController =
      TextEditingController();
  final TextEditingController chapterApiEpisodeNamePathController =
      TextEditingController();
  final TextEditingController chapterApiEpisodeURLPathController =
      TextEditingController();
  final TextEditingController chapterApiRoadNamesPathController =
      TextEditingController();
  final TextEditingController chapterApiRoadEpisodesPathController =
      TextEditingController();
  final TextEditingController chapterApiRoadSeparatorController =
      TextEditingController();
  final TextEditingController chapterApiEpisodeSeparatorController =
      TextEditingController();
  final TextEditingController chapterApiFieldSeparatorController =
      TextEditingController();
  final TextEditingController chapterApiVariablesController =
      TextEditingController();
  final TextEditingController chapterApiPageURLController =
      TextEditingController();
  final TextEditingController chapterApiPageQueryController =
      TextEditingController();
  String searchMode = RuleMode.xpath;
  String chapterMode = RuleMode.xpath;
  String searchApiMethod = 'GET';
  String searchApiBodyType = ApiBodyType.none;
  String chapterApiMethod = 'GET';
  String chapterApiBodyType = ApiBodyType.none;
  String chapterApiFormat = ApiChapterFormat.nested;
  // Preserve legacy fields that the editor no longer exposes.
  late String _api;
  late String _type;
  late bool _muliSources;
  late bool _useWebview;
  late bool _useNativePlayer;
  bool usePost = false;
  bool useLegacyParser = false;
  bool adBlocker = false;

  final TextEditingController captchaImageController = TextEditingController();
  final TextEditingController captchaInputController = TextEditingController();
  final TextEditingController captchaButtonController = TextEditingController();
  final TextEditingController captchaDetectValueController =
      TextEditingController();
  final TextEditingController captchaScriptController = TextEditingController();
  bool antiCrawlerEnabled = false;
  int captchaType = CaptchaType.imageCaptcha;
  int captchaDetectType = CaptchaDetectType.xpath;

  static const List<ButtonSegment<String>> _ruleModeSegments = [
    ButtonSegment(
      value: RuleMode.xpath,
      label: Text(_RuleEditorText.modeXPath),
    ),
    ButtonSegment(value: RuleMode.api, label: Text(_RuleEditorText.modeApi)),
  ];

  static const List<ButtonSegment<String>> _methodSegments = [
    ButtonSegment(value: 'GET', label: Text(_RuleEditorText.methodGet)),
    ButtonSegment(value: 'POST', label: Text(_RuleEditorText.methodPost)),
  ];

  static const List<ButtonSegment<String>> _bodyTypeSegments = [
    ButtonSegment(
      value: ApiBodyType.none,
      label: Text(_RuleEditorText.bodyTypeNone),
    ),
    ButtonSegment(
      value: ApiBodyType.json,
      label: Text(_RuleEditorText.bodyTypeJson),
    ),
    ButtonSegment(
      value: ApiBodyType.form,
      label: Text(_RuleEditorText.bodyTypeForm),
    ),
  ];

  @override
  void initState() {
    super.initState();
    final Plugin plugin = widget.plugin;
    _api = plugin.api;
    _type = plugin.type;
    nameController.text = plugin.name;
    versionController.text = plugin.version;
    userAgentController.text = plugin.userAgent;
    baseURLController.text = plugin.baseUrl;
    searchURLController.text = plugin.searchURL;
    searchListController.text = plugin.searchList;
    searchNameController.text = plugin.searchName;
    searchResultController.text = plugin.searchResult;
    chapterRoadsController.text = plugin.chapterRoads;
    chapterResultController.text = plugin.chapterResult;
    refererController.text = plugin.referer;
    searchMode = plugin.searchMode;
    chapterMode = plugin.chapterMode;
    searchApiMethod = plugin.searchApiConfig.request.method;
    searchApiBodyType = plugin.searchApiConfig.request.bodyType;
    searchApiURLController.text = plugin.searchApiConfig.request.url;
    searchApiHeadersController.text =
        _prettyJson(plugin.searchApiConfig.request.headers);
    searchApiQueryController.text =
        _prettyJson(plugin.searchApiConfig.request.query);
    searchApiBodyController.text =
        _prettyJson(plugin.searchApiConfig.request.body);
    searchApiListPathController.text = plugin.searchApiConfig.listPath;
    searchApiNamePathController.text = plugin.searchApiConfig.namePath;
    searchApiSourcePathController.text = plugin.searchApiConfig.sourcePath;
    searchApiSourceTemplateController.text =
        plugin.searchApiConfig.sourceTemplate;
    chapterApiMethod = plugin.chapterApiConfig.request.method;
    chapterApiBodyType = plugin.chapterApiConfig.request.bodyType;
    chapterApiFormat = plugin.chapterApiConfig.format;
    chapterApiURLController.text = plugin.chapterApiConfig.request.url;
    chapterApiHeadersController.text =
        _prettyJson(plugin.chapterApiConfig.request.headers);
    chapterApiQueryController.text =
        _prettyJson(plugin.chapterApiConfig.request.query);
    chapterApiBodyController.text =
        _prettyJson(plugin.chapterApiConfig.request.body);
    chapterApiRoadsPathController.text = plugin.chapterApiConfig.roadsPath;
    chapterApiRoadNamePathController.text =
        plugin.chapterApiConfig.roadNamePath;
    chapterApiEpisodesPathController.text =
        plugin.chapterApiConfig.episodesPath;
    chapterApiEpisodeNamePathController.text =
        plugin.chapterApiConfig.episodeNamePath;
    chapterApiEpisodeURLPathController.text =
        plugin.chapterApiConfig.episodeUrlPath;
    chapterApiRoadNamesPathController.text =
        plugin.chapterApiConfig.roadNamesPath;
    chapterApiRoadEpisodesPathController.text =
        plugin.chapterApiConfig.roadEpisodesPath;
    chapterApiRoadSeparatorController.text =
        plugin.chapterApiConfig.roadSeparator;
    chapterApiEpisodeSeparatorController.text =
        plugin.chapterApiConfig.episodeSeparator;
    chapterApiFieldSeparatorController.text =
        plugin.chapterApiConfig.fieldSeparator;
    chapterApiVariablesController.text =
        _prettyJson(plugin.chapterApiConfig.variables);
    chapterApiPageURLController.text =
        plugin.chapterApiConfig.episodePage?.url ?? '';
    chapterApiPageQueryController.text =
        _prettyJson(plugin.chapterApiConfig.episodePage?.query);
    _muliSources = plugin.muliSources;
    _useWebview = plugin.useWebview;
    _useNativePlayer = plugin.useNativePlayer;
    usePost = plugin.usePost;
    useLegacyParser = plugin.useLegacyParser;
    adBlocker = plugin.adBlocker;
    antiCrawlerEnabled = plugin.antiCrawlerConfig.enabled;
    captchaType = plugin.antiCrawlerConfig.captchaType;
    captchaImageController.text = plugin.antiCrawlerConfig.captchaImage;
    captchaInputController.text = plugin.antiCrawlerConfig.captchaInput;
    captchaButtonController.text = plugin.antiCrawlerConfig.captchaButton;
    captchaDetectType = plugin.antiCrawlerConfig.captchaDetectType;
    captchaDetectValueController.text =
        plugin.antiCrawlerConfig.captchaDetectValue;
    captchaScriptController.text = plugin.antiCrawlerConfig.captchaScript;
  }

  @override
  void dispose() {
    _formScroll.dispose();
    nameController.dispose();
    versionController.dispose();
    userAgentController.dispose();
    baseURLController.dispose();
    searchURLController.dispose();
    searchListController.dispose();
    searchNameController.dispose();
    searchResultController.dispose();
    chapterRoadsController.dispose();
    chapterResultController.dispose();
    refererController.dispose();
    searchApiURLController.dispose();
    searchApiHeadersController.dispose();
    searchApiQueryController.dispose();
    searchApiBodyController.dispose();
    searchApiListPathController.dispose();
    searchApiNamePathController.dispose();
    searchApiSourcePathController.dispose();
    searchApiSourceTemplateController.dispose();
    chapterApiURLController.dispose();
    chapterApiHeadersController.dispose();
    chapterApiQueryController.dispose();
    chapterApiBodyController.dispose();
    chapterApiRoadsPathController.dispose();
    chapterApiRoadNamePathController.dispose();
    chapterApiEpisodesPathController.dispose();
    chapterApiEpisodeNamePathController.dispose();
    chapterApiEpisodeURLPathController.dispose();
    chapterApiRoadNamesPathController.dispose();
    chapterApiRoadEpisodesPathController.dispose();
    chapterApiRoadSeparatorController.dispose();
    chapterApiEpisodeSeparatorController.dispose();
    chapterApiFieldSeparatorController.dispose();
    chapterApiVariablesController.dispose();
    chapterApiPageURLController.dispose();
    chapterApiPageQueryController.dispose();
    captchaImageController.dispose();
    captchaInputController.dispose();
    captchaButtonController.dispose();
    captchaDetectValueController.dispose();
    captchaScriptController.dispose();
    super.dispose();
  }

  static String _prettyJson(Object? value) {
    if (value == null) return '';
    if (value is Map && value.isEmpty) return '{}';
    return const JsonEncoder.withIndent('  ').convert(value);
  }

  void _testRule() {
    final editedPlugin = _tryBuildEditedPlugin();
    if (editedPlugin == null) return;
    context.pushNamed('/settings/plugin/test', arguments: editedPlugin);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (nameController.text.trim().isEmpty) {
      _selectSection(0);
      _showEditorError(const FormatException('규칙 이름을 입력하세요'));
      return;
    }
    final editedPlugin = _tryBuildEditedPlugin();
    if (editedPlugin == null) return;
    setState(() => _editorError = null);
    final existing = pluginsController.pluginNamed(editedPlugin.name);
    final renamed =
        pluginNameKey(editedPlugin.name) != pluginNameKey(widget.plugin.name);
    if (existing != null && renamed) {
      if (!await confirmRuleOverwrite(context, existing.name) || !mounted) {
        return;
      }
    }
    setState(() => _saving = true);
    try {
      await pluginsController.updatePlugin(editedPlugin);
      if (mounted) context.pop();
    } catch (error) {
      _showEditorError(error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static const _sections = [
    (icon: Icons.badge_rounded, title: '기본'),
    (icon: Icons.search_rounded, title: '검색'),
    (icon: Icons.video_library_rounded, title: '회차 선택'),
    (icon: Icons.tune_rounded, title: '고급'),
  ];

  String _summaryOf(int section) => switch (section) {
        0 => ruleHostOf(baseURLController.text),
        1 => [
            RuleModeText.labelOf(searchMode),
            searchMode == RuleMode.api
                ? searchApiMethod
                : usePost
                    ? _RuleEditorText.methodPost
                    : _RuleEditorText.methodGet,
          ].join(' · '),
        2 => RuleModeText.labelOf(chapterMode),
        _ => [
            if (adBlocker) _RuleEditorText.adBlocker,
            if (antiCrawlerEnabled) _RuleEditorText.groupAntiCrawler,
            if (useLegacyParser) _RuleEditorText.legacyParser,
          ].join(' · '),
      };

  void _selectSection(int section) {
    if (section == _section) return;
    setState(() => _section = section);
    if (_formScroll.hasClients && _formScroll.offset > 0) {
      _formScroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final twoPane = TwoPaneLayout.fits(constraints);
          final creating = widget.plugin.name.isEmpty;
          final appBar = SettingsLargeAppBar(
            title: creating ? _RuleEditorText.createRule : widget.plugin.name,
            subtitle: creating ? null : _RuleEditorText.editRule,
            actions: [
              if (!twoPane)
                IconButton(
                  tooltip: _RuleEditorText.testRule,
                  onPressed: _saving ? null : _testRule,
                  icon: const Icon(Icons.play_arrow_rounded),
                ),
            ],
          );
          if (!twoPane) {
            return Scaffold(
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.centerFloat,
              floatingActionButton: _buildToolbar(),
              body: CustomScrollView(controller: _formScroll, slivers: [
                appBar,
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
                  sliver: SliverToBoxAdapter(child: _buildForm()),
                ),
              ]),
            );
          }
          return TwoPaneLayout(
            leading: CustomScrollView(slivers: [
              appBar,
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                sliver: SliverToBoxAdapter(child: _buildSectionList()),
              ),
            ]),
            detail: SingleChildScrollView(
              controller: _formScroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: _buildForm(),
                ),
              ),
            ),
          );
        },
      );

  Widget _buildToolbar() {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
        Flexible(
          child: FloatingToolbarTabs(
            tabs: _sections,
            selected: _section,
            onSelected: _selectSection,
          ),
        ),
        FloatingActionButton(
          heroTag: null,
          tooltip: _saving ? '저장 중' : '규칙 저장',
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          onPressed: _saving ? null : _save,
          child: _saving
              ? LoadingIndicator(size: 32, color: colors.onPrimary)
              : const Icon(Icons.check_rounded),
        ),
      ]),
    );
  }

  Widget _buildSectionList() {
    final colors = Theme.of(context).colorScheme;
    final style = StateActionButton.styleOf(context, medium: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, section) in _sections.indexed) ...[
          if (index > 0) const SizedBox(height: splitListRowGap),
          SplitListRow(
            first: index == 0,
            last: index == _sections.length - 1,
            selected: _section == index,
            onTap: () => _selectSection(index),
            child: Semantics(
              selected: _section == index,
              child: Builder(
                builder: (context) => ListTile(
                  minTileHeight: 72,
                  leading: Icon(section.icon,
                      color: SplitListRow.contentColorOf(
                          context, colors.onSurfaceVariant)),
                  title: Text(section.title),
                  subtitle: _summaryOf(index).isEmpty
                      ? null
                      : Text(_summaryOf(index),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        SpringButtonShape(
          style: style,
          builder: (style, states) => FilledButton.icon(
            style: style,
            statesController: states,
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const LoadingIndicator(size: 24)
                : const Icon(Icons.check_rounded),
            label: Text(_saving ? '저장 중' : _RuleEditorText.save),
          ),
        ),
        const SizedBox(height: 8),
        SpringButtonShape(
          style: style,
          builder: (style, states) => FilledButton.tonalIcon(
            style: style,
            statesController: states,
            onPressed: _saving ? null : _testRule,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text(_RuleEditorText.testRule),
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        if (_editorError != null)
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(16)),
              child: Text(_editorError!,
                  style: TextStyle(color: colors.onErrorContainer)),
            ),
          ),
        ...switch (_section) {
          0 => _buildBasicGroups(),
          1 => _buildSearchGroups(),
          2 => _buildChapterGroups(),
          _ => _buildAdvancedGroups(),
        },
      ],
    );
  }

  List<Widget> _buildBasicGroups() => [
        SplitListGroup(children: [
          EditorTextField(
              controller: nameController, label: _RuleEditorText.ruleName),
          EditorTextField(
              controller: versionController,
              label: _RuleEditorText.ruleVersion),
        ]),
        ContentSection.group(title: '사이트', children: [
          EditorTextField(
              controller: baseURLController, label: _RuleEditorText.baseUrl),
        ]),
      ];

  Widget _buildModeField({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) =>
      EditorSegmentedField<String>(
        label: label,
        value: value,
        segments: _ruleModeSegments,
        description: (mode) =>
            mode == RuleMode.api ? 'API 요청 후 JSON 응답에서 데이터를 추출합니다' : '웹페이지 HTML 에서 콘텐츠를 찾아 추출합니다',
        onChanged: onChanged,
      );

  List<Widget> _buildSearchGroups() {
    final api = searchMode == RuleMode.api;
    return [
      SplitListGroup(children: [
        _buildModeField(
          label: _RuleEditorText.searchRuleType,
          value: searchMode,
          onChanged: (value) => setState(() => searchMode = value),
        ),
        ...api ? _buildApiSearchRequest() : _buildXPathSearchRequest(),
      ]),
      ContentSection.group(
        title: '결과 분석',
        children: api ? _buildApiSearchParsing() : _buildXPathSearchParsing(),
      ),
    ];
  }

  List<Widget> _buildChapterGroups() {
    final modeField = _buildModeField(
      label: _RuleEditorText.chapterRuleType,
      value: chapterMode,
      onChanged: (value) => setState(() => chapterMode = value),
    );
    if (chapterMode != RuleMode.api) {
      return [
        SplitListGroup(children: [
          modeField,
          EditorTextField(
            controller: chapterRoadsController,
            label: _RuleEditorText.roadListXPath,
          ),
          EditorTextField(
            controller: chapterResultController,
            label: _RuleEditorText.episodeListXPath,
          ),
        ]),
      ];
    }
    return [
      SplitListGroup(children: [modeField, ..._buildApiChapterRequest()]),
      ContentSection.group(title: '재생 경로 분석', children: _buildApiChapterParsing()),
      ContentSection.group(title: '재생 페이지', children: [
        EditorTextField(
          controller: chapterApiVariablesController,
          label: _RuleEditorText.responseVariables,
          maxLines: 5,
        ),
        EditorTextField(
          controller: chapterApiPageURLController,
          label: _RuleEditorText.playPageUrl,
          helper: _RuleEditorText.playPageUrlHelper,
        ),
        EditorTextField(
          controller: chapterApiPageQueryController,
          label: _RuleEditorText.playPageQuery,
          helper: _RuleEditorText.playPageQueryHelper,
          maxLines: 5,
        ),
      ]),
    ];
  }

  List<Widget> _buildAdvancedGroups() => [
        SplitListGroup(children: [
          EditorSwitchField(
            title: _RuleEditorText.adBlocker,
            description: _RuleEditorText.adBlockerDesc,
            value: adBlocker,
            onChanged: (value) => setState(() => adBlocker = value),
          ),
          EditorSwitchField(
            title: _RuleEditorText.legacyParser,
            description: _RuleEditorText.legacyParserDesc,
            value: useLegacyParser,
            onChanged: (value) => setState(() => useLegacyParser = value),
          ),
        ]),
        ContentSection.group(title: _RuleEditorText.groupNetwork, children: [
          EditorTextField(
            controller: userAgentController,
            label: _RuleEditorText.userAgent,
            helper: _RuleEditorText.userAgentHelper,
          ),
          EditorTextField(
            controller: refererController,
            label: _RuleEditorText.referer,
            helper: _RuleEditorText.refererHelper,
          ),
        ]),
        if (searchMode == RuleMode.xpath)
          ContentSection.group(
              title: _RuleEditorText.groupAntiCrawler,
              children: [
                EditorSwitchField(
                  title: _RuleEditorText.antiCrawlerEnable,
                  description: _RuleEditorText.antiCrawlerEnableDesc,
                  value: antiCrawlerEnabled,
                  onChanged: (value) =>
                      setState(() => antiCrawlerEnabled = value),
                ),
                if (antiCrawlerEnabled) ..._buildAntiCrawlerFields(),
              ]),
      ];

  List<Widget> _buildAntiCrawlerFields() => [
        EditorSegmentedField<int>(
          label: _RuleEditorText.captchaTypeLabel,
          value: captchaType,
          segments: const [
            ButtonSegment(
              value: CaptchaType.imageCaptcha,
              label: Text(_RuleEditorText.captchaTypeImage),
            ),
            ButtonSegment(
              value: CaptchaType.autoClickButton,
              label: Text(_RuleEditorText.captchaTypeAutoClick),
            ),
            ButtonSegment(
              value: CaptchaType.customJavaScript,
              label: Text(_RuleEditorText.captchaTypeScript),
            ),
          ],
          onChanged: (value) => setState(() => captchaType = value),
          description: (value) => switch (value) {
            CaptchaType.imageCaptcha => _RuleEditorText.captchaTypeImageDesc,
            CaptchaType.autoClickButton =>
              _RuleEditorText.captchaTypeAutoClickDesc,
            CaptchaType.customJavaScript =>
              _RuleEditorText.captchaTypeScriptDesc,
            _ => _RuleEditorText.captchaTypeUnknownDesc,
          },
        ),
        EditorSegmentedField<int>(
          label: _RuleEditorText.captchaDetectTypeLabel,
          value: captchaDetectType,
          segments: const [
            ButtonSegment(
              value: CaptchaDetectType.xpath,
              label: Text(_RuleEditorText.modeXPath),
            ),
            ButtonSegment(
              value: CaptchaDetectType.text,
              label: Text(_RuleEditorText.captchaDetectText),
            ),
            ButtonSegment(
              value: CaptchaDetectType.regex,
              label: Text(_RuleEditorText.captchaDetectRegex),
            ),
          ],
          onChanged: (value) => setState(() => captchaDetectType = value),
          description: (_) => _RuleEditorText.captchaDetectTypeDesc,
        ),
        EditorTextField(
          controller: captchaDetectValueController,
          label: _RuleEditorText.captchaDetectValue,
          hint: captchaDetectType == CaptchaDetectType.text
              ? _RuleEditorText.captchaDetectValueHintText
              : captchaDetectType == CaptchaDetectType.regex
                  ? _RuleEditorText.captchaDetectValueHintRegex
                  : _RuleEditorText.captchaDetectValueHintXPath,
          helper: _RuleEditorText.captchaDetectValueHelper,
        ),
        if (captchaType == CaptchaType.imageCaptcha) ...[
          EditorTextField(
            controller: captchaImageController,
            label: _RuleEditorText.captchaImage,
            hint: _RuleEditorText.captchaImageHint,
          ),
          EditorTextField(
            controller: captchaInputController,
            label: _RuleEditorText.captchaInput,
            hint: _RuleEditorText.captchaInputHint,
          ),
        ],
        if (captchaType != CaptchaType.customJavaScript)
          EditorTextField(
            controller: captchaButtonController,
            label: captchaType == CaptchaType.imageCaptcha
                ? _RuleEditorText.captchaSubmitButton
                : _RuleEditorText.verifyButton,
            hint: _RuleEditorText.captchaButtonHint,
          ),
        if (captchaType == CaptchaType.customJavaScript)
          EditorTextField(
            controller: captchaScriptController,
            label: _RuleEditorText.captchaScript,
            hint: _RuleEditorText.captchaScriptHint,
            helper: _RuleEditorText.captchaScriptHelper,
            maxLines: 8,
          ),
      ];

  List<Widget> _buildXPathSearchRequest() => [
        EditorSegmentedField<String>(
          label: _RuleEditorText.searchMethod,
          value: usePost ? 'POST' : 'GET',
          segments: _methodSegments,
          onChanged: (value) => setState(() => usePost = value == 'POST'),
        ),
        EditorTextField(
          controller: searchURLController,
          label: _RuleEditorText.searchUrl,
        ),
      ];

  List<Widget> _buildXPathSearchParsing() => [
        EditorTextField(
          controller: searchListController,
          label: _RuleEditorText.searchListXPath,
        ),
        EditorTextField(
          controller: searchNameController,
          label: _RuleEditorText.itemNameXPath,
        ),
        EditorTextField(
          controller: searchResultController,
          label: _RuleEditorText.itemLinkXPath,
        ),
      ];

  List<Widget> _buildApiSearchRequest() => [
        EditorSegmentedField<String>(
          label: _RuleEditorText.searchMethod,
          value: searchApiMethod,
          segments: _methodSegments,
          onChanged: (value) => setState(() => searchApiMethod = value),
        ),
        EditorTextField(
          controller: searchApiURLController,
          label: _RuleEditorText.searchRequestUrl,
        ),
        EditorTextField(
          controller: searchApiHeadersController,
          label: _RuleEditorText.searchHeaders,
          maxLines: 4,
        ),
        EditorTextField(
          controller: searchApiQueryController,
          label: _RuleEditorText.searchQuery,
          maxLines: 4,
        ),
        EditorSegmentedField<String>(
          label: _RuleEditorText.searchBodyType,
          value: searchApiBodyType,
          segments: _bodyTypeSegments,
          onChanged: (value) => setState(() => searchApiBodyType = value),
        ),
        if (searchApiBodyType != ApiBodyType.none)
          EditorTextField(
            controller: searchApiBodyController,
            label: _RuleEditorText.searchBody,
            maxLines: 5,
          ),
      ];

  List<Widget> _buildApiSearchParsing() => [
        EditorTextField(
          controller: searchApiListPathController,
          label: _RuleEditorText.searchListPath,
        ),
        EditorTextField(
          controller: searchApiNamePathController,
          label: _RuleEditorText.itemNamePath,
        ),
        EditorTextField(
          controller: searchApiSourcePathController,
          label: _RuleEditorText.itemSourcePath,
        ),
        EditorTextField(
          controller: searchApiSourceTemplateController,
          label: _RuleEditorText.detailPageUrl,
          helper: _RuleEditorText.detailPageUrlHelper,
        ),
      ];

  List<Widget> _buildApiChapterRequest() => [
        EditorSegmentedField<String>(
          label: _RuleEditorText.chapterMethod,
          value: chapterApiMethod,
          segments: _methodSegments,
          onChanged: (value) => setState(() => chapterApiMethod = value),
        ),
        EditorTextField(
          controller: chapterApiURLController,
          label: _RuleEditorText.chapterRequestUrl,
        ),
        EditorTextField(
          controller: chapterApiHeadersController,
          label: _RuleEditorText.chapterHeaders,
          maxLines: 4,
        ),
        EditorTextField(
          controller: chapterApiQueryController,
          label: _RuleEditorText.chapterQuery,
          maxLines: 4,
        ),
        EditorSegmentedField<String>(
          label: _RuleEditorText.chapterBodyType,
          value: chapterApiBodyType,
          segments: _bodyTypeSegments,
          onChanged: (value) => setState(() => chapterApiBodyType = value),
        ),
        if (chapterApiBodyType != ApiBodyType.none)
          EditorTextField(
            controller: chapterApiBodyController,
            label: _RuleEditorText.chapterBody,
            maxLines: 5,
          ),
      ];

  List<Widget> _buildApiChapterParsing() => [
        EditorSegmentedField<String>(
          label: _RuleEditorText.chapterResponseFormat,
          value: chapterApiFormat,
          segments: const [
            ButtonSegment(
              value: ApiChapterFormat.nested,
              label: Text(_RuleEditorText.formatNested),
            ),
            ButtonSegment(
              value: ApiChapterFormat.delimited,
              label: Text(_RuleEditorText.formatDelimited),
            ),
          ],
          onChanged: (value) => setState(() => chapterApiFormat = value),
        ),
        ...chapterApiFormat == ApiChapterFormat.nested
            ? [
                EditorTextField(
                  controller: chapterApiRoadsPathController,
                  label: _RuleEditorText.roadListPath,
                ),
                EditorTextField(
                  controller: chapterApiRoadNamePathController,
                  label: _RuleEditorText.roadNamePath,
                ),
                EditorTextField(
                  controller: chapterApiEpisodesPathController,
                  label: _RuleEditorText.episodeListPath,
                ),
                EditorTextField(
                  controller: chapterApiEpisodeNamePathController,
                  label: _RuleEditorText.episodeNamePath,
                ),
                EditorTextField(
                  controller: chapterApiEpisodeURLPathController,
                  label: _RuleEditorText.playbackEntryPath,
                  helper: _RuleEditorText.playbackEntryPathHelper,
                ),
              ]
            : [
                EditorTextField(
                  controller: chapterApiRoadNamesPathController,
                  label: _RuleEditorText.roadNamesPath,
                ),
                EditorTextField(
                  controller: chapterApiRoadEpisodesPathController,
                  label: _RuleEditorText.roadEpisodesPath,
                ),
                EditorTextField(
                  controller: chapterApiRoadSeparatorController,
                  label: _RuleEditorText.roadSeparator,
                ),
                EditorTextField(
                  controller: chapterApiEpisodeSeparatorController,
                  label: _RuleEditorText.episodeSeparator,
                ),
                EditorTextField(
                  controller: chapterApiFieldSeparatorController,
                  label: _RuleEditorText.fieldSeparator,
                ),
              ],
      ];

  Plugin? _tryBuildEditedPlugin() {
    try {
      return _buildEditedPlugin();
    } catch (error) {
      _showEditorError(error);
      return null;
    }
  }

  Plugin _buildEditedPlugin() {
    final searchConfig = _buildSearchApiConfig();
    final chapterConfig = _buildChapterApiConfig();
    return Plugin(
      api: searchMode == RuleMode.api || chapterMode == RuleMode.api
          ? ApiEndpoints.apiLevel.toString()
          : _api,
      type: _type,
      name: nameController.text,
      version: versionController.text,
      muliSources: _muliSources,
      useWebview: _useWebview,
      useNativePlayer: _useNativePlayer,
      usePost: usePost,
      useLegacyParser: useLegacyParser,
      adBlocker: adBlocker,
      userAgent: userAgentController.text,
      baseUrl: baseURLController.text,
      searchURL: searchURLController.text,
      searchList: searchListController.text,
      searchName: searchNameController.text,
      searchResult: searchResultController.text,
      chapterRoads: chapterRoadsController.text,
      chapterResult: chapterResultController.text,
      referer: refererController.text,
      searchMode: searchMode,
      chapterMode: chapterMode,
      searchApiConfig: searchConfig,
      chapterApiConfig: chapterConfig,
      antiCrawlerConfig: AntiCrawlerConfig(
        enabled: antiCrawlerEnabled,
        captchaType: captchaType,
        captchaImage: captchaImageController.text,
        captchaInput: captchaInputController.text,
        captchaButton: captchaButtonController.text,
        captchaDetectType: captchaDetectType,
        captchaDetectValue: captchaDetectValueController.text,
        captchaScript: captchaScriptController.text,
      ),
    );
  }

  ApiSearchConfig _buildSearchApiConfig() {
    final shouldValidate = searchMode == RuleMode.api;
    String valueOf(TextEditingController controller) =>
        shouldValidate ? controller.text.trim() : controller.text;
    final config = ApiSearchConfig(
      request: ApiRequestConfig(
        method: searchApiMethod,
        url: valueOf(searchApiURLController),
        headers: _parseJsonMap(searchApiHeadersController, '검색 요청 헤더'),
        query: _parseJsonMap(searchApiQueryController, '검색 쿼리 매개변수'),
        bodyType: searchApiBodyType,
        body: _parseBody(
          searchApiBodyController,
          searchApiBodyType,
          '검색 요청 본문',
        ),
      ),
      listPath: valueOf(searchApiListPathController),
      namePath: valueOf(searchApiNamePathController),
      sourcePath: valueOf(searchApiSourcePathController),
      sourceTemplate: valueOf(searchApiSourceTemplateController),
    );
    if (!shouldValidate) return config;
    if (config.request.url.isEmpty) {
      throw const FormatException('검색 요청 주소를 입력하세요');
    }
    const ApiRuleStrategy()
      ..prepareRequest(config.request, const {'keyword': 'test'})
      ..validateSearchConfig(config);
    return config;
  }

  ApiChapterConfig _buildChapterApiConfig() {
    final pageUrl = chapterApiPageURLController.text.trim();
    final variablesRaw = _parseJsonMap(
      chapterApiVariablesController,
      '회차 응답 변수',
    );
    final config = ApiChapterConfig(
      request: ApiRequestConfig(
        method: chapterApiMethod,
        url: chapterApiURLController.text.trim(),
        headers: _parseJsonMap(chapterApiHeadersController, '회차 요청 헤더'),
        query: _parseJsonMap(chapterApiQueryController, '회차 쿼리 매개변수'),
        bodyType: chapterApiBodyType,
        body: _parseBody(
          chapterApiBodyController,
          chapterApiBodyType,
          '회차 요청 본문',
        ),
      ),
      format: chapterApiFormat,
      roadsPath: chapterApiRoadsPathController.text.trim(),
      roadNamePath: chapterApiRoadNamePathController.text.trim(),
      episodesPath: chapterApiEpisodesPathController.text.trim(),
      episodeNamePath: chapterApiEpisodeNamePathController.text.trim(),
      episodeUrlPath: chapterApiEpisodeURLPathController.text.trim(),
      roadNamesPath: chapterApiRoadNamesPathController.text.trim(),
      roadEpisodesPath: chapterApiRoadEpisodesPathController.text.trim(),
      roadSeparator: chapterApiRoadSeparatorController.text,
      episodeSeparator: chapterApiEpisodeSeparatorController.text,
      fieldSeparator: chapterApiFieldSeparatorController.text,
      variables: variablesRaw.map(
        (key, value) => MapEntry(key, value.toString()),
      ),
      episodePage: pageUrl.isEmpty
          ? null
          : ApiEpisodePageConfig(
              url: pageUrl,
              query: _parseJsonMap(
                chapterApiPageQueryController,
                '재생 페이지 쿼리 매개변수',
              ),
            ),
    );
    if (chapterMode != RuleMode.api) return config;
    if (config.request.url.isEmpty) {
      throw const FormatException('회차 요청 주소를 입력하세요');
    }
    const ApiRuleStrategy()
      ..prepareRequest(config.request, const {'source': 'test'})
      ..validateChapterConfig(config);
    return config;
  }

  Map<String, dynamic> _parseJsonMap(
    TextEditingController controller,
    String label,
  ) {
    final text = controller.text.trim();
    if (text.isEmpty) return <String, dynamic>{};
    final value = jsonDecode(text);
    if (value is! Map) throw FormatException('$label 값은 JSON 객체여야 합니다');
    return value.map((key, value) => MapEntry(key.toString(), value));
  }

  dynamic _parseBody(
    TextEditingController controller,
    String bodyType,
    String label,
  ) {
    if (bodyType == ApiBodyType.none) return null;
    final text = controller.text.trim();
    if (text.isEmpty) return <String, dynamic>{};
    final dynamic value;
    try {
      value = jsonDecode(text);
    } on FormatException catch (error) {
      throw FormatException('$label 형식이 올바르지 않습니다. 필요 형식 · JSON: ${error.message}');
    }
    if (bodyType == ApiBodyType.form && value is! Map) {
      throw FormatException('$label 값은 양식 모드에서 JSON 객체여야 합니다');
    }
    return value;
  }

  void _showEditorError(Object error) {
    if (!mounted) return;
    setState(() => _editorError =
        error is FormatException ? error.message : error.toString());
    if (_formScroll.hasClients) {
      _formScroll.animateTo(0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic);
    }
  }
}
