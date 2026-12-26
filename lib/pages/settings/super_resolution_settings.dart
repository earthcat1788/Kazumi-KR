import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kazumi/bean/settings/settings_detail_scaffold.dart';
import 'package:kazumi/pages/player/controller/player_super_resolution.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/bean/settings/settings_list.dart';

class SuperResolutionSettings extends StatefulWidget {
  const SuperResolutionSettings({super.key});

  @override
  State<SuperResolutionSettings> createState() =>
      _SuperResolutionSettingsState();
}

class _SuperResolutionSettingsState extends State<SuperResolutionSettings> {
  late SuperResolutionMode superResolutionMode;
  late SuperResolutionShader superResolutionShader;

  @override
  void initState() {
    super.initState();
    superResolutionMode = SuperResolutionMode.fromStorageValue(
      GStorage.getSetting<int>(SettingsKeys.defaultSuperResolutionMode),
    );
    superResolutionShader = SuperResolutionShader.fromStorageValue(
      GStorage.getSetting<int>(SettingsKeys.superResolutionShader),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hint =
        Text(Platform.isAndroid ? '하드웨어 디코딩을 켜세요. 그래도 안 되면 다음 렌더러로 변경하세요 · gpu' : '하드웨어 디코딩을 켜세요');
    return SettingsDetailScaffold(
      title: const Text('초해상도'),
      body: SettingsList(
        sections: [
          SettingsRadioSection<SuperResolutionMode>(
            title: Text('단계'),
            bottomInfo: SuperResolutionShader.selectable ? null : hint,
            groupValue: superResolutionMode,
            onChanged: (SuperResolutionMode? value) {
              if (value == null) return;
              GStorage.putSetting<int>(
                SettingsKeys.defaultSuperResolutionMode,
                value.storageValue,
              );
              setState(() {
                superResolutionMode = value;
              });
            },
            tiles: [
              for (final mode in SuperResolutionMode.values)
                SettingsTile<SuperResolutionMode>.radioTile(
                  title: Text(mode.label),
                  description:
                      mode.description == null ? null : Text(mode.description!),
                  radioValue: mode,
                ),
            ],
          ),
          if (SuperResolutionShader.selectable)
            SettingsRadioSection<SuperResolutionShader>(
              title: Text('셰이더'),
              bottomInfo: hint,
              groupValue: superResolutionShader,
              onChanged: (SuperResolutionShader? value) {
                if (value == null) return;
                GStorage.putSetting<int>(
                  SettingsKeys.superResolutionShader,
                  value.storageValue,
                );
                setState(() {
                  superResolutionShader = value;
                });
              },
              tiles: [
                for (final shader in SuperResolutionShader.values)
                  SettingsTile<SuperResolutionShader>.radioTile(
                    title: Text(shader.label),
                    description: Text(shader.description),
                    radioValue: shader,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
