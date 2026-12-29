import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/services/storage/image_cache_service.dart';

class StorageSettingsPage extends StatefulWidget {
  const StorageSettingsPage({super.key});

  @override
  State<StorageSettingsPage> createState() => _StorageSettingsPageState();
}

class _StorageSettingsPageState extends State<StorageSettingsPage> {
  final _cache = ImageCacheService();
  late Future<int> _cacheSize = _cache.sizeInBytes();
  bool _clearing = false;

  void _refreshSize() => setState(() => _cacheSize = _cache.sizeInBytes());

  void _message(String message) {
    KazumiDialog.showToast(context: context, message: message);
  }

  Future<void> _confirmClear() async {
    if (_clearing) return;
    final confirmed = await KazumiDialog.show<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.cleaning_services_rounded),
        title: const Text('이미지 캐시 삭제?'),
        content: const Text('이미지는 다음에 다시 다운로드됩니다. 영상과 기록, 설정은 유지됩니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('캐시 삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _clearing = true);
    try {
      await _cache.clear();
      if (!mounted) return;
      _message('이미지 캐시를 삭제했습니다');
      _refreshSize();
    } catch (_) {
      if (mounted) _message('삭제 실패. 잠시 후 다시 시도하세요');
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  String _cacheDescription(AsyncSnapshot<int> snapshot) {
    if (_clearing) return '삭제 중…';
    if (snapshot.connectionState != ConnectionState.done) return '계산 중…';
    if (snapshot.hasError) return '계산 실패';
    return '${(snapshot.requireData / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<int>(
        future: _cacheSize,
        builder: (context, snapshot) {
          final ready =
              snapshot.connectionState == ConnectionState.done && !_clearing;
          return SettingsListPage(title: '저장소 및 로그', sections: [
            SettingsSection(tiles: [
              SettingsTile(
                title: const Text('이미지 캐시 삭제'),
                value: Text(_cacheDescription(snapshot)),
                enabled: ready,
                onPressed: (_) => _confirmClear(),
                trailing: ready && snapshot.hasError
                    ? IconButton(
                        tooltip: '다시 계산',
                        onPressed: _refreshSize,
                        icon: const Icon(Icons.refresh_rounded),
                      )
                    : null,
              ),
              SettingsTile(
                title: const Text('오류 로그'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onPressed: (_) => context.pushNamed('/settings/storage/logs'),
              ),
            ]),
          ]);
        },
      );
}
