import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:mobx/mobx.dart' as mobx;
import 'package:url_launcher/url_launcher.dart';

import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/bean/widget/content_section.dart';
import 'package:kazumi/bean/widget/split_list_row.dart';
import 'package:kazumi/modules/bangumi/sync_priority.dart';
import 'package:kazumi/pages/settings/sync/sync_settings_widgets.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/services/sync/bangumi_sync_service.dart';

class BangumiSyncPage extends StatefulWidget {
  const BangumiSyncPage({super.key});

  @override
  State<BangumiSyncPage> createState() => _BangumiSyncPageState();
}

class _BangumiSyncPageState extends State<BangumiSyncPage> {
  final _token = TextEditingController(
      text: GStorage.getSetting(SettingsKeys.bangumiAccessToken));
  final _bangumi = BangumiSyncService();
  late final bool _connected = _token.text.trim().isNotEmpty;
  late String? _error = _bangumi.lastError;
  late final mobx.ReactionDisposer _stopWatchingErrors;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _stopWatchingErrors = mobx.reaction(
      (_) => _bangumi.lastError,
      (error) => setState(() => _error = error),
    );
  }

  @override
  void dispose() {
    _stopWatchingErrors();
    _token.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_token.text.trim().isEmpty) {
      setState(() => _error = '입력하세요 ·  Access Token');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _bangumi.saveToken(_token.text);
    } catch (e) {
      _error = '${BangumiSyncService.describeError(e)}. 변경 사항 미저장';
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (_error != null) return;
    KazumiDialog.showToast(message: '연결됨 ${_bangumi.username}');
    context.pop();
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
      setState(() => _error = '브라우저를 열 수 없습니다, 잠시 후 다시 시도하세요');
    }
  }

  Future<void> _put<T>(SettingKey<T> key, T value) async {
    await GStorage.putSetting(key, value);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Observer(builder: _buildPage);

  Widget _buildPage(BuildContext context) => SyncPageScaffold(
        title: 'Bangumi',
        subtitle: _bangumi.initialized
            ? _bangumi.username
            : _connected
                ? '미인증'
                : '연결 안 됨',
        canPop: !_saving,
        content: _connected ? _buildOptions() : _buildForm(),
        supporting: _connected ? _buildForm() : null,
        supportingTitle: '인증 코드',
      );

  Widget _buildOptions() {
    final showToast =
        GStorage.getSetting(SettingsKeys.bangumiImmediateSyncToastEnable);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        SplitListGroup(children: [
          SettingsTile.switchTile(
            title: const Text('동기화 결과 알림'),
            description: const Text('시청 상태 변경 시 표시'),
            initialValue: showToast,
            onToggle: (value) => _put(
                SettingsKeys.bangumiImmediateSyncToastEnable,
                value ?? !showToast),
          ),
        ]),
        RadioGroup<BangumiSyncPriority>(
          groupValue: BangumiSyncPriority.fromValue(
              GStorage.getSetting(SettingsKeys.bangumiSyncPriority)),
          onChanged: (value) {
            if (value != null) {
              _put(SettingsKeys.bangumiSyncPriority, value.value);
            }
          },
          child: const ContentSection.group(title: '상태 충돌 시', children: [
            SettingsTile<BangumiSyncPriority>.radioTile(
              title: Text('최근 변경 유지'),
              description: Text('양쪽의 수정 시간 비교'),
              radioValue: BangumiSyncPriority.timeFirst,
            ),
            SettingsTile<BangumiSyncPriority>.radioTile(
              title: Text('이 기기 우선'),
              description: Text('덮어쓰기 Bangumi 의 상태'),
              radioValue: BangumiSyncPriority.localFirst,
            ),
            SettingsTile<BangumiSyncPriority>.radioTile(
              title: Text('유지 Bangumi'),
              description: Text('이 기기의 상태 덮어쓰기'),
              radioValue: BangumiSyncPriority.bangumiFirst,
            ),
          ]),
        ),
      ],
    );
  }

  Widget _buildForm() => SyncForm(
        fields: [
          SyncTextField(
            controller: _token,
            label: 'Access Token',
            secret: true,
            enabled: !_saving,
            errorText: _error,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _save(),
          ),
        ],
        actions: [
          SyncActionButton(
            label: '인증 코드 받기',
            icon: Icons.open_in_new_rounded,
            onPressed: _saving ? null : _getToken,
          ),
          SyncActionButton(
            label: '인증 및 저장',
            icon: Icons.check_rounded,
            onPressed: _saving ? null : _save,
            primary: true,
            busy: _saving,
          ),
        ],
      );
}
