import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/pages/settings/sync/sync_settings_widgets.dart';
import 'package:kazumi/services/logging/logger.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/services/sync/webdav.dart';

class WebDavServerPage extends StatefulWidget {
  const WebDavServerPage({super.key});

  @override
  State<WebDavServerPage> createState() => _WebDavServerPageState();
}

class _WebDavServerPageState extends State<WebDavServerPage> {
  final _formKey = GlobalKey<FormState>();
  final _url =
      TextEditingController(text: GStorage.getSetting(SettingsKeys.webDavURL));
  final _username = TextEditingController(
      text: GStorage.getSetting(SettingsKeys.webDavUsername));
  final _password = TextEditingController(
      text: GStorage.getSetting(SettingsKeys.webDavPassword));
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await GStorage.putSetting(SettingsKeys.webDavURL, _url.text.trim());
      await GStorage.putSetting(
          SettingsKeys.webDavUsername, _username.text.trim());
      await GStorage.putSetting(SettingsKeys.webDavPassword, _password.text);
      await WebDav().init();
    } catch (e) {
      KazumiLogger().w('WebDAV configuration failed', error: e);
      await WebDav().setEnabled(false);
      _error = '연결 실패, 동기화 꺼짐. 서버 주소와, 계정 및 비밀번호를 확인하고 다시 시도하세요';
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (_error != null) return;
    KazumiDialog.showToast(message: '연결됨 WebDAV');
    context.pop();
  }

  String? _validateUrl(String? value) {
    final uri = Uri.tryParse(value?.trim() ?? '');
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      return 'http:// 또는 https://로 시작하는 전체 주소를 입력하세요';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => SyncPageScaffold(
        title: 'WebDAV',
        subtitle: '인증 정보는 이 기기에만 저장됩니다',
        canPop: !_saving,
        content: Form(
          key: _formKey,
          onChanged: () {
            if (_error != null && !_saving) setState(() => _error = null);
          },
          child: SyncForm(
            error: _error,
            fields: [
              SyncTextField(
                controller: _url,
                label: '주소',
                hint: 'https://example.com/dav/',
                enabled: !_saving,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                validator: _validateUrl,
              ),
              SyncTextField(
                controller: _username,
                label: '사용자 이름',
                enabled: !_saving,
                textInputAction: TextInputAction.next,
              ),
              SyncTextField(
                controller: _password,
                label: '비밀번호 또는 앱 인증 코드',
                secret: true,
                enabled: !_saving,
                onSubmitted: (_) => _save(),
              ),
            ],
            actions: [
              SyncActionButton(
                label: '연결 및 저장',
                icon: Icons.check_rounded,
                onPressed: _saving ? null : _save,
                primary: true,
                busy: _saving,
              ),
            ],
          ),
        ),
      );
}
