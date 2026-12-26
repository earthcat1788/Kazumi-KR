import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';
import 'package:kazumi/pages/settings/sync/sync_settings_widgets.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/services/sync/bangumi_sync_service.dart';

enum _SyncStatus {
  unconnected('연결 안 됨', Icons.link_off_rounded),
  unconfigured('미설정', Icons.settings_outlined),
  connecting('연결 중', Icons.sync_rounded),
  connectionError('연결 오류', Icons.error_outline_rounded),
  enabled('켜짐', Icons.check_circle_outline_rounded),
  disabled('꺼짐', Icons.pause_circle_outline_rounded),
  contentRequired('항목 선택 필요', Icons.tune_rounded);

  const _SyncStatus(this.label, this.icon);

  final String label;
  final IconData icon;
}

class SyncSettingsPage extends StatefulWidget {
  const SyncSettingsPage({super.key});

  @override
  State<SyncSettingsPage> createState() => _SyncSettingsPageState();
}

class _SyncSettingsPageState extends State<SyncSettingsPage> {
  Future<void> _open(String route) async {
    await context.pushNamed(route);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => SettingsDetailScaffold(
        title: const Text('동기화 설정'),
        body: ListenableBuilder(
          listenable: BangumiSyncService(),
          builder: (context, _) {
            final bangumi = BangumiSyncService();
            final hasToken =
                GStorage.getSetting(SettingsKeys.bangumiAccessToken)
                    .trim()
                    .isNotEmpty;
            final bangumiEnabled =
                GStorage.getSetting(SettingsKeys.bangumiSyncEnable);
            final hasServer =
                GStorage.getSetting(SettingsKeys.webDavURL).trim().isNotEmpty;
            final webDavEnabled =
                GStorage.getSetting(SettingsKeys.webDavEnable);
            final hasSyncContent =
                GStorage.getSetting(SettingsKeys.webDavEnableHistory) ||
                    GStorage.getSetting(SettingsKeys.webDavEnableCollect) ||
                    GStorage.getSetting(SettingsKeys.webDavEnableDanmakuShield);
            final colors = Theme.of(context).colorScheme;
            final cards = [
              _SyncServiceCard(
                title: '구독 동기화',
                service: 'Bangumi',
                description: 'Bangumi와 시청 상태를 동일하게 유지.',
                content: '보고 싶어요 · 시청 중 · 완료 · 보류 · 중단',
                icon: Icons.bookmarks_rounded,
                color: colors.secondaryContainer,
                onColor: colors.onSecondaryContainer,
                status: bangumi.isConnecting
                    ? _SyncStatus.connecting
                    : bangumi.lastError != null
                        ? _SyncStatus.connectionError
                        : !hasToken
                            ? _SyncStatus.unconnected
                            : bangumiEnabled
                                ? _SyncStatus.enabled
                                : _SyncStatus.disabled,
                action: hasToken ? '구독 동기화 관리' : '연결 Bangumi',
                onPressed: () => _open('/settings/bangumi/'),
              ),
              _SyncServiceCard(
                title: '기기 간 동기화',
                service: 'WebDAV',
                description: '개인 클라우드를 통해 다른 기기에서 이어 보기.',
                content: '시청 기록 · 즐겨찾기 · 댓글 차단어',
                icon: Icons.devices_rounded,
                color: colors.tertiaryContainer,
                onColor: colors.onTertiaryContainer,
                status: !hasServer
                    ? _SyncStatus.unconfigured
                    : webDavEnabled
                        ? hasSyncContent
                            ? _SyncStatus.enabled
                            : _SyncStatus.contentRequired
                        : _SyncStatus.disabled,
                action: hasServer ? '기기 간 동기화 관리' : '설정 WebDAV',
                onPressed: () => _open('/settings/webdav/'),
              ),
            ];
            return SyncPageBody(
              children: [
                const SyncPageIntro(
                  icon: Icons.sync_rounded,
                  title: '구독 동기화 유지',
                  description: 'Bangumi WebDAV와 별도로 또는 함께 사용 가능',
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final largeText =
                        MediaQuery.textScalerOf(context).scale(16) > 22;
                    if (constraints.maxWidth >= 680 && !largeText) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: cards[0]),
                          const SizedBox(width: 16),
                          Expanded(child: cards[1]),
                        ],
                      );
                    }
                    return Column(spacing: 16, children: cards);
                  },
                ),
              ],
            );
          },
        ),
      );
}

class _SyncServiceCard extends StatelessWidget {
  const _SyncServiceCard({
    required this.title,
    required this.service,
    required this.description,
    required this.content,
    required this.icon,
    required this.color,
    required this.onColor,
    required this.status,
    required this.action,
    required this.onPressed,
  });

  final String title;
  final String service;
  final String description;
  final String content;
  final IconData icon;
  final Color color;
  final Color onColor;
  final _SyncStatus status;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StateIconBadge(
                icon: icon,
                size: 56,
                iconSize: 26,
                backgroundColor: color,
                foregroundColor: onColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _SyncStatusChip(status: status),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(service,
              style: theme.textTheme.labelLarge
                  ?.copyWith(color: theme.colorScheme.primary)),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(title,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 8),
          Text(description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          Text(content,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 24),
          StateActionButton.tonal(
            onPressed: onPressed,
            text: action,
            icon: Icons.arrow_forward_rounded,
          ),
        ],
      ),
    );
  }
}

class _SyncStatusChip extends StatelessWidget {
  const _SyncStatusChip({required this.status});

  final _SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      _SyncStatus.connectionError => (
          colors.errorContainer,
          colors.onErrorContainer
        ),
      _SyncStatus.enabled => (
          colors.primaryContainer,
          colors.onPrimaryContainer
        ),
      _ => (colors.surfaceContainerHighest, colors.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 16, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(status.label,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: foreground)),
          ),
        ],
      ),
    );
  }
}
