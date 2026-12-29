import 'package:kazumi/request/config/api_endpoints.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/bean/widget/state_presentation.dart';

void _showMessage(BuildContext context, String message) {
  KazumiDialog.showToast(context: context, message: message);
}

Future<void> openAboutLink(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {}
  if (context.mounted) _showMessage(context, '링크를 열 수 없습니다. 잠시 후 다시 시도하세요');
}

class AboutContent extends StatelessWidget {
  const AboutContent({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      );
}

class AboutLinkTile extends StatelessWidget {
  const AboutLinkTile({
    super.key,
    required this.icon,
    required this.title,
    required String url,
    this.subtitle,
  })  : _url = url,
        _route = null;

  const AboutLinkTile.route({
    super.key,
    required this.icon,
    required this.title,
    required String route,
    this.subtitle,
  })  : _route = route,
        _url = null;

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? _url;
  final String? _route;

  @override
  Widget build(BuildContext context) => Semantics(
        link: _url != null,
        child: SettingsCategoryTile(
          icon: icon,
          title: title,
          description: subtitle,
          external: _url != null,
          onTap: () => _url != null
              ? openAboutLink(context, _url)
              : context.pushNamed(_route!),
        ),
      );
}

class CheckUpdateButton extends StatefulWidget {
  const CheckUpdateButton({super.key, required this.onCheckUpdate});

  final Future<bool> Function() onCheckUpdate;

  @override
  State<CheckUpdateButton> createState() => _CheckUpdateButtonState();
}

class _CheckUpdateButtonState extends State<CheckUpdateButton> {
  bool _checking = false;

  Future<void> _check() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      await widget.onCheckUpdate();
    } catch (_) {
      if (mounted) _showMessage(context, '업데이트를 확인하지 못했습니다. 잠시 후 다시 시도하세요');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) => StateActionButton(
        onPressed: _checking ? null : _check,
        text: _checking ? '확인 중…' : '업데이트 확인',
        reserveText: '확인 중…',
        icon: Icons.update_rounded,
      );
}

class IssueReportTile extends StatelessWidget {
  const IssueReportTile({super.key});

  @override
  Widget build(BuildContext context) => SettingsCategoryTile(
    icon: Icons.bug_report_rounded,
    title: '문제 신고',
    description: '신고할 프로젝트 선택',
    external: false,
    onTap: () async {
      final repo = await showDialog<String>(
        context: context,
        builder: (dialog) => SimpleDialog(
          title: const Text('어디에 문제를 신고할까요?'),
          children: [
            ListTile(
              leading: const Icon(Icons.translate_rounded),
              title: const Text('한글패치 프로젝트'),
              subtitle: const Text(ApiEndpoints.krRepo),
              onTap: () => Navigator.pop(dialog, ApiEndpoints.krUrl),
            ),
            ListTile(
              leading: const Icon(Icons.code_rounded),
              title: const Text('원본 프로젝트'),
              subtitle: const Text('Predidit/Kazumi'),
              onTap: () => Navigator.pop(dialog, ApiEndpoints.sourceUrl),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog),
              child: const Align(alignment: Alignment.centerRight, child: Text('취소')),
            ),
          ],
        ),
      );
      if (context.mounted && repo != null) await openAboutLink(context, '$repo/issues');
    },
  );
}
