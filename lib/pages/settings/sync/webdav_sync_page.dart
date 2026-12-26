import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';
import 'package:kazumi/pages/settings/sync/sync_settings_widgets.dart';
import 'package:kazumi/services/logging/logger.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/services/sync/webdav.dart';
import 'package:kazumi/services/sync/danmaku_shield_sync_service.dart';

class WebDavSyncPage extends StatefulWidget {
  const WebDavSyncPage({super.key, required this.danmakuShieldSync});

  final DanmakuShieldSyncService danmakuShieldSync;

  @override
  State<WebDavSyncPage> createState() => _WebDavSyncPageState();
}

class _WebDavSyncPageState extends State<WebDavSyncPage> {
  bool _busy = false;
  bool _failed = false;
  String? _message;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
      _message = '연결 중 WebDAV…';
    });
    try {
      await action();
    } catch (e) {
      KazumiLogger().w('WebDAV settings operation failed', error: e);
      if (mounted) {
        _failed = true;
        _message = '네트워크 또는 서버 설정을 확인하고 다시 시도하세요.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setEnabled(bool enabled) => _run(() async {
        await WebDav().setEnabled(enabled);
        _message = null;
      });

  Future<void> _syncHistory() => _run(() async {
        final webDav = WebDav();
        if (!webDav.initialized) {
          await webDav.init();
        } else if (!webDav.isHistorySyncing) {
          await webDav.ping();
        }
        if (mounted) setState(() => _message = '시청 기록 동기화 중…');
        await webDav.syncHistory();
        _message = '시청 기록 동기화 완료';
      });

  Future<void> _configure() async {
    await context.pushNamed('/settings/webdav/editor');
    if (mounted) {
      setState(() {
        _message = null;
        _failed = false;
      });
    }
  }

  Future<void> _syncDanmakuShield() => _run(() async {
        if (mounted) setState(() => _message = '댓글 차단어 동기화 중…');
        await widget.danmakuShieldSync.sync();
        _message = '댓글 차단어 동기화 완료';
      });

  @override
  Widget build(BuildContext context) {
    final enabled = GStorage.getSetting(SettingsKeys.webDavEnable);
    final history = GStorage.getSetting(SettingsKeys.webDavEnableHistory);
    final collect = GStorage.getSetting(SettingsKeys.webDavEnableCollect);
    final shield = GStorage.getSetting(SettingsKeys.webDavEnableDanmakuShield);
    final url = GStorage.getSetting(SettingsKeys.webDavURL).trim();
    final configured = url.isNotEmpty;
    final host = Uri.tryParse(url)?.host;
    return PopScope(
      canPop: !_busy,
      child: SettingsDetailScaffold(
        title: const Text('기기 간 동기화'),
        body: SyncPageBody(
          maxWidth: 720,
          children: [
            const SyncPageIntro(
              icon: Icons.devices_rounded,
              title: 'WebDAV',
              description: '개인 클라우드에서 시청 기록, 즐겨찾기, 댓글 차단어 동기화.',
            ),
            SettingsSection(
              margin: EdgeInsets.zero,
              tiles: [
                SettingsTile(
                  leading: Icons.dns_rounded,
                  title: Text(configured ? '동기화 서버' : '개인 클라우드 연결'),
                  description: Text(configured
                      ? (host == null || host.isEmpty ? '서버 주소 저장됨' : host)
                      : 'WebDAV 지원 클라우드 또는 서버가 필요합니다'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  enabled: !_busy,
                  onPressed: (_) => _configure(),
                ),
                SettingsTile.switchTile(
                  leading: Icons.cloud_sync_rounded,
                  title: const Text('WebDAV 사용'),
                  description: configured ? null : const Text('먼저 서버를 설정하세요'),
                  initialValue: enabled,
                  enabled: configured && !_busy,
                  onToggle: (value) => _setEnabled(value ?? !enabled),
                ),
              ],
            ),
            SettingsSection(
              title: const Text('동기화 항목'),
              margin: EdgeInsets.zero,
              tiles: [
                SettingsTile.switchTile(
                  leading: Icons.history_rounded,
                  title: const Text('시청 기록'),
                  description: const Text('재생 위치와 기록 자동 동기화'),
                  initialValue: history,
                  enabled: enabled && !_busy,
                  onToggle: (value) async {
                    await GStorage.putSetting(
                        SettingsKeys.webDavEnableHistory, value ?? !history);
                    if (mounted) setState(() {});
                  },
                ),
                SettingsTile.switchTile(
                  leading: Icons.favorite_rounded,
                  title: const Text('즐겨찾기'),
                  description: const Text('즐겨찾기에서 모든 구독 분류 동기화'),
                  initialValue: collect,
                  enabled: enabled && !_busy,
                  onToggle: (value) async {
                    await GStorage.putSetting(
                        SettingsKeys.webDavEnableCollect, value ?? !collect);
                    if (mounted) setState(() {});
                  },
                ),
                SettingsTile.switchTile(
                  leading: Icons.filter_alt_rounded,
                  title: const Text('댓글 차단어'),
                  description: const Text('앱 시작 및 규칙 변경 후 키워드와 정규식 자동 동기화'),
                  initialValue: shield,
                  enabled: enabled && !_busy,
                  onToggle: (value) async {
                    final syncEnabled = value ?? !shield;
                    await GStorage.putSetting(
                        SettingsKeys.webDavEnableDanmakuShield, syncEnabled);
                    if (!mounted) return;
                    setState(() {});
                    if (syncEnabled) await _syncDanmakuShield();
                  },
                ),
              ],
            ),
            StateActionButton(
              onPressed: enabled && !_busy ? _syncHistory : null,
              text: _busy ? '잠시 기다려 주세요…' : '지금 시청 기록 동기화',
              icon: Icons.sync_rounded,
            ),
            StateActionButton.tonal(
              onPressed:
                  enabled && shield && !_busy ? _syncDanmakuShield : null,
              text: '지금 댓글 차단어 동기화',
              icon: Icons.sync_rounded,
            ),
            if (_message != null)
              SyncFeedback(message: _message!, error: _failed, busy: _busy),
          ],
        ),
      ),
    );
  }
}
