import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/network_mirror_settings.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/services/network/proxy_manager.dart';
import 'package:kazumi/services/storage/storage.dart';

class ProxySettingsPage extends StatefulWidget {
  const ProxySettingsPage({super.key});

  @override
  State<ProxySettingsPage> createState() => _ProxySettingsPageState();
}

class _ProxySettingsPageState extends State<ProxySettingsPage> {
  Future<void> _setProxyEnabled(bool value) async {
    if (value && !GStorage.getSetting(SettingsKeys.proxyConfigured)) {
      KazumiDialog.showToast(message: '먼저 프록시 설정에서 테스트를 완료하세요');
      return;
    }
    await GStorage.putSetting(SettingsKeys.proxyEnable, value);
    if (value) {
      ProxyManager.applyProxy();
    } else {
      ProxyManager.clearProxy();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final proxyEnabled = GStorage.getSetting(SettingsKeys.proxyEnable);
    return SettingsListPage(
      title: '네트워크',
      sections: [
        const NetworkMirrorSettings(),
        SettingsSection(
          title: const Text('프록시'),
          tiles: [
            SettingsTile.switchTile(
              onToggle: (value) => _setProxyEnabled(value ?? !proxyEnabled),
              title: const Text('프록시 사용'),
              initialValue: proxyEnabled,
            ),
            SettingsTile(
              onPressed: (_) async {
                await context.pushNamed('/settings/proxy/editor');
                if (mounted) setState(() {});
              },
              title: const Text('프록시 구성'),
              value: Text(
                GStorage.getSetting(SettingsKeys.proxyConfigured)
                    ? '설정됨'
                    : '미설정',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ],
    );
  }
}
