import 'package:flutter/material.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/utils/constants.dart';
import 'package:kazumi/bean/settings/settings_list.dart';

class DecoderSettings extends StatefulWidget {
  const DecoderSettings({super.key});

  @override
  State<DecoderSettings> createState() => _DecoderSettingsState();
}

class _DecoderSettingsState extends State<DecoderSettings> {
  late String _decoder = GStorage.getSetting(SettingsKeys.hardwareDecoder);

  @override
  Widget build(BuildContext context) {
    return SettingsListPage(
      title: '하드웨어 디코더',
      subtitle: '지원하지 않는 디코더는 소프트웨어 디코딩으로 전환됩니다',
      sections: [
        SettingsRadioSection<String>(
          groupValue: _decoder,
          onChanged: (String? value) {
            if (value != null) {
              GStorage.putSetting<String>(SettingsKeys.hardwareDecoder, value);
              setState(() {
                _decoder = value;
              });
            }
          },
          tiles: hardwareDecodersList.entries
              .map((e) => SettingsTile<String>.radioTile(
                    title: Text(e.key),
                    description: Text(e.value),
                    radioValue: e.key,
                  ))
              .toList(),
        ),
      ],
    );
  }
}
