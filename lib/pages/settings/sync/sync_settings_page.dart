import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/bean/widget/split_list_row.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';
import 'package:kazumi/pages/settings/sync/sync_settings_controller.dart';
import 'package:kazumi/pages/settings/sync/sync_settings_widgets.dart';
import 'package:kazumi/services/sync/bangumi_sync_service.dart';

class SyncSettingsPage extends StatefulWidget {
  const SyncSettingsPage({super.key, required this.controller});

  final SyncSettingsController controller;

  @override
  State<SyncSettingsPage> createState() => _SyncSettingsPageState();
}

class _SyncSettingsPageState extends State<SyncSettingsPage> {
  final _bangumi = BangumiSyncService();

  SyncSettingsController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.attach();
  }

  @override
  void dispose() {
    _controller.detach();
    super.dispose();
  }

  Future<void> _open(String route) async {
    await context.pushNamed(route);
    _controller.clearResult();
  }

  @override
  Widget build(BuildContext context) => Observer(
        builder: (context) {
          final connected =
              _controller.hasToken || _controller.webDavUrl.isNotEmpty;
          return SyncPageScaffold(
            title: '동기화',
            subtitle: _controller.status,
            content: connected ? _buildContent() : _buildServices(),
            supporting: connected ? _buildServices() : null,
            supportingTitle: '서비스',
          );
        },
      );

  Widget _buildContent() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SplitListGroup(children: [
            if (_controller.hasToken) _buildItem(SyncItem.bangumi),
            if (_controller.webDavUrl.isNotEmpty)
              ...SyncItem.webDav.map(_buildItem),
          ]),
          SyncButton(
            progress: _controller.progress,
            onPressed: _controller.canSync ? _controller.sync : null,
          ),
        ],
      );

  Widget _buildItem(SyncItem item) {
    final enabled = _controller.isEnabled(item);
    final error = _controller.errorOf(item);
    return SettingsTile.switchTile(
      title: Text(item.label),
      description: error != null
          ? _errorText(error)
          : Text(_controller.descriptionOf(item)),
      initialValue: enabled,
      onToggle: _controller.isLocked(item)
          ? null
          : (value) => _controller.toggle(item, value ?? !enabled),
    );
  }

  Widget _buildServices() {
    final hasToken = _controller.hasToken;
    final webDavUrl = _controller.webDavUrl;
    final host = Uri.tryParse(webDavUrl)?.host ?? '';
    return SplitListGroup(children: [
      _buildService(
        title: 'Bangumi',
        route: '/settings/sync/bangumi',
        connected: hasToken,
        error: hasToken ? _bangumi.lastError : null,
        description: !hasToken
            ? '시청 상태 동기화'
            : _bangumi.isConnecting
                ? '연결 중…'
                : _bangumi.initialized
                    ? _bangumi.username
                    : '미인증',
      ),
      _buildService(
        title: 'WebDAV',
        route: '/settings/sync/webdav',
        connected: webDavUrl.isNotEmpty,
        error: _controller.webDavError,
        description: webDavUrl.isEmpty
            ? '시청 기록 동기화, 화면 댓글 차단 단어 및 즐겨찾기'
            : _controller.connectingWebDav
                ? '연결 중…'
                : host.isEmpty
                    ? webDavUrl
                    : host,
      ),
    ]);
  }

  Widget _buildService({
    required String title,
    required String route,
    required bool connected,
    required String description,
    String? error,
  }) =>
      SettingsTile(
        title: Text(title),
        description: error == null ? Text(description) : _errorText(error),
        trailing: connected
            ? const Icon(Icons.chevron_right_rounded)
            : StateActionButton.tonal(
                onPressed: () => _open(route), text: '연결'),
        onPressed: (_) => _open(route),
      );

  Widget _errorText(String message) => Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
}
