import 'package:flutter/material.dart';

import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/services/storage/storage.dart';

class UpdateSettingsPage extends StatefulWidget {
  const UpdateSettingsPage({super.key});

  @override
  State<UpdateSettingsPage> createState() => _UpdateSettingsPageState();
}

class _UpdateSettingsPageState extends State<UpdateSettingsPage> {
  bool _autoUpdate = GStorage.getSetting(SettingsKeys.autoUpdate);
  bool _pluginUpdate =
      GStorage.getSetting(SettingsKeys.checkPluginUpdateOnStartup);

  @override
  Widget build(BuildContext context) =>
      SettingsListPage(title: '업데이트', sections: [
        SettingsSection(
          tiles: [
            SettingsTile.switchTile(
              title: const Text('시작 시 Kazumi-KR 업데이트 확인'),
              initialValue: _autoUpdate,
              onToggle: (value) {
                setState(() => _autoUpdate = value ?? !_autoUpdate);
                GStorage.putSetting(SettingsKeys.autoUpdate, _autoUpdate);
              },
            ),
            SettingsTile.switchTile(
              title: const Text('시작 시 규칙 업데이트 확인'),
              initialValue: _pluginUpdate,
              onToggle: (value) {
                setState(() => _pluginUpdate = value ?? !_pluginUpdate);
                GStorage.putSetting(
                  SettingsKeys.checkPluginUpdateOnStartup,
                  _pluginUpdate,
                );
              },
            ),
          ],
        ),
      ]);
}
