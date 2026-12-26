import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';
import 'package:kazumi/bean/widget/tonal_card.dart';
import 'package:kazumi/modules/bangumi/sync_priority.dart';
import 'package:kazumi/pages/settings/sync/sync_settings_widgets.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/services/sync/bangumi_sync_service.dart';

enum _BangumiAction { verify, connect, sync }

class BangumiSyncPage extends StatefulWidget {
  const BangumiSyncPage({super.key});

  @override
  State<BangumiSyncPage> createState() => _BangumiSyncPageState();
}

class _BangumiSyncPageState extends State<BangumiSyncPage> {
  final _tokenController = TextEditingController();
  final _bangumi = BangumiSyncService();
  bool _passwordVisible = false;
  _BangumiAction? _action;
  String? _tokenError;
  String? _tokenStatus;
  String? _message;
  bool _failed = false;
  double? _progress;

  bool get _busy => _action != null || _bangumi.isConnecting;

  @override
  void initState() {
    super.initState();
    _tokenController.text =
        GStorage.getSetting(SettingsKeys.bangumiAccessToken);
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _saveToken() async {
    if (_busy) return;
    if (_tokenController.text.trim().isEmpty) {
      setState(() => _tokenError = '액세스 토큰을 입력하세요');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _action = _BangumiAction.verify;
      _tokenError = null;
      _tokenStatus = null;
      _message = null;
      _failed = false;
    });
    try {
      await _bangumi.saveToken(_tokenController.text);
      if (mounted) {
        _tokenController.text =
            GStorage.getSetting(SettingsKeys.bangumiAccessToken);
        _tokenStatus = '연결됨 ${_bangumi.username}';
      }
    } catch (e) {
      if (mounted) {
        _tokenError = '${BangumiSyncService.describeError(e)}.변경 사항 미저장';
      }
    } finally {
      if (mounted) setState(() => _action = null);
    }
  }

  Future<void> _connect(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _action = _BangumiAction.connect;
      _message = null;
      _failed = false;
    });
    try {
      await action();
    } catch (e) {
      _message = BangumiSyncService.describeError(e);
      _failed = true;
    } finally {
      if (mounted) setState(() => _action = null);
    }
  }

  Future<void> _getToken() async {
    bool opened;
    try {
      opened = await launchUrl(
        Uri.parse('https://next.bgm.tv/demo/access-token'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      setState(() => _tokenError = '브라우저를 열 수 없습니다. 잠시 후 다시 시도하세요');
    }
  }

  Future<void> _sync() async {
    if (_busy) return;
    if (_tokenController.text.trim() !=
        GStorage.getSetting(SettingsKeys.bangumiAccessToken).trim()) {
      setState(() {
        _failed = true;
        _message = '계정 정보가 변경되었습니다. 인증 후 저장하세요.';
      });
      return;
    }
    setState(() {
      _action = _BangumiAction.sync;
      _failed = false;
      _progress = null;
      _message = '연결 중 Bangumi…';
    });
    try {
      await _bangumi.syncCollectibles(
        onProgress: (message, current, total) {
          if (!mounted) return;
          setState(() {
            _message = total > 0 ? '$message · $current / $total' : message;
            _progress =
                total > 0 ? (current / total).clamp(0.0, 1.0).toDouble() : null;
          });
        },
      );
      _message = '시청 상태 동기화 완료';
    } catch (e) {
      _failed = true;
      _message = BangumiSyncService.describeError(e);
    } finally {
      if (mounted) setState(() => _action = null);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _bangumi,
        builder: (context, _) {
          final configured =
              GStorage.getSetting(SettingsKeys.bangumiAccessToken)
                  .trim()
                  .isNotEmpty;
          final enabled = GStorage.getSetting(SettingsKeys.bangumiSyncEnable);
          final priority = BangumiSyncPriority.fromValue(
              GStorage.getSetting(SettingsKeys.bangumiSyncPriority));
          final showToast =
              GStorage.getSetting(SettingsKeys.bangumiImmediateSyncToastEnable);
          final message =
              _message ?? (_tokenError == null ? _bangumi.lastError : null);
          return PopScope(
            canPop: !_busy,
            child: SettingsDetailScaffold(
              title: const Text('구독 동기화'),
              body: SyncPageBody(
                maxWidth: 720,
                children: [
                  const SyncPageIntro(
                    icon: Icons.bookmarks_rounded,
                    title: 'Bangumi',
                    description: '보고 싶어요, 시청 중, 시청 완료 등 상태 동기화.',
                  ),
                  _accountCard(configured),
                  _syncControls(configured, enabled),
                  StateActionButton(
                    onPressed: enabled && configured && !_busy ? _sync : null,
                    text: _action == _BangumiAction.sync ? '구독 동기화 중…' : '지금 구독 동기화',
                    icon: Icons.sync_rounded,
                  ),
                  if (message != null)
                    SyncFeedback(
                      message: message,
                      error: _failed || _bangumi.lastError != null,
                      busy: _action == _BangumiAction.sync,
                      progress: _progress,
                    ),
                  TonalCard(
                    child: ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      leading: const Icon(Icons.tune_rounded),
                      title: const Text('동기화 환경설정'),
                      subtitle: Text('상태 충돌 시: ${priority.label}'),
                      tilePadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 4),
                      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      children: [
                        RadioGroup<BangumiSyncPriority>(
                          groupValue: priority,
                          onChanged: (value) async {
                            if (value == null || _busy) return;
                            await GStorage.putSetting(
                                SettingsKeys.bangumiSyncPriority, value.value);
                            if (mounted) setState(() {});
                          },
                          child: Column(
                            children: [
                              for (final option in BangumiSyncPriority.values)
                                RadioListTile<BangumiSyncPriority>(
                                  value: option,
                                  enabled: !_busy,
                                  title: Text(switch (option) {
                                    BangumiSyncPriority.localFirst => '기기 우선',
                                    BangumiSyncPriority.bangumiFirst =>
                                      'Bangumi 우선',
                                    BangumiSyncPriority.timeFirst => '최근 변경 유지',
                                  }),
                                  subtitle: Text(switch (option) {
                                    BangumiSyncPriority.localFirst =>
                                      '기기 상태로 업데이트 · Bangumi',
                                    BangumiSyncPriority.bangumiFirst =>
                                      'Bangumi 상태를 기기에 적용',
                                    BangumiSyncPriority.timeFirst =>
                                      '양쪽의 수정 시간 비교',
                                  }),
                                ),
                            ],
                          ),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        SwitchListTile(
                          title: const Text('동기화 결과 알림'),
                          subtitle: const Text('상태 변경 후 동기화 결과 표시'),
                          value: showToast,
                          onChanged: _busy
                              ? null
                              : (value) async {
                                  await GStorage.putSetting(
                                    SettingsKeys
                                        .bangumiImmediateSyncToastEnable,
                                    value,
                                  );
                                  if (mounted) setState(() {});
                                },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _syncControls(bool configured, bool enabled) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSection(
            margin: EdgeInsets.zero,
            tiles: [
              SettingsTile.switchTile(
                leading: Icons.sync_rounded,
                title: const Text('구독 자동 동기화'),
                description:
                    Text(configured ? '시청 상태 변경 시 동기화 · Bangumi' : '먼저 Bangumi 계정을 연결하세요'),
                initialValue: enabled,
                enabled: configured && !_busy,
                onToggle: (value) =>
                    _connect(() => _bangumi.setEnabled(value ?? !enabled)),
              ),
            ],
          ),
          if (configured)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _action == _BangumiAction.connect || _bangumi.isConnecting
                          ? '연결 중…'
                          : _bangumi.initialized
                              ? '연결됨 · ${_bangumi.username}'
                              : '연결 확인 전',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _busy ? null : () => _connect(_bangumi.ping),
                    child: Text(_bangumi.lastError != null ? '다시 연결' : '연결 테스트'),
                  ),
                ],
              ),
            ),
        ],
      );

  Widget _accountCard(bool configured) => TonalCard(
        child: ExpansionTile(
          initiallyExpanded: !configured,
          maintainState: true,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          leading: const Icon(Icons.account_circle_outlined),
          title: Text(configured ? 'Bangumi 계정' : 'Bangumi 계정 연결'),
          subtitle: Text(_bangumi.initialized
              ? _bangumi.username
              : configured
                  ? '인증 정보를 저장했습니다'
                  : '액세스 토큰으로 인증'),
          children: [
            const SizedBox(height: 12),
            TextField(
              controller: _tokenController,
              enabled: !_busy,
              obscureText: !_passwordVisible,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) => setState(() {
                _tokenError = null;
                _tokenStatus = null;
              }),
              onSubmitted: (_) => _saveToken(),
              decoration: InputDecoration(
                labelText: 'Access Token',
                errorText: _tokenError,
                errorMaxLines: 5,
                helperText:
                    _action == _BangumiAction.verify ? '인증 중…' : _tokenStatus,
                helperMaxLines: 3,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: _passwordVisible ? '인증 코드 숨기기' : '인증 코드 표시',
                  onPressed: () =>
                      setState(() => _passwordVisible = !_passwordVisible),
                  icon: Icon(_passwordVisible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 12,
              runSpacing: 8,
              children: [
                TextButton.icon(
                  onPressed: _busy ? null : _getToken,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('인증 코드 받기'),
                ),
                StateActionButton.tonal(
                  onPressed: _busy ? null : _saveToken,
                  text: _action == _BangumiAction.verify ? '인증 중…' : '인증 및 저장',
                  icon: Icons.check_rounded,
                ),
              ],
            ),
          ],
        ),
      );
}
