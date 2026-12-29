import 'dart:io';

import 'package:flutter/material.dart';

import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/settings_list.dart';
import 'package:kazumi/bean/widget/loading_indicator.dart';
import 'package:kazumi/services/download/download_directory_service.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/utils/file_system.dart';

class DownloadSettingsPage extends StatefulWidget {
  const DownloadSettingsPage({super.key});

  @override
  State<DownloadSettingsPage> createState() => _DownloadSettingsPageState();
}

class _DownloadSettingsPageState extends State<DownloadSettingsPage> {
  final _directoryService = DownloadDirectoryService();
  late int parallelEpisodes;
  late int parallelSegments;
  late bool downloadDanmaku;
  String downloadDirectory = '';
  String defaultDownloadDirectory = '';
  bool isSelectingDirectory = false;

  @override
  void initState() {
    super.initState();
    parallelEpisodes =
        GStorage.getSetting(SettingsKeys.downloadParallelEpisodes);
    parallelSegments =
        GStorage.getSetting(SettingsKeys.downloadParallelSegments);
    downloadDanmaku = GStorage.getSetting(SettingsKeys.downloadDanmaku);
    downloadDirectory = _directoryService.customDirectory;
    _loadDefaultDownloadDirectory();
  }

  bool get _hasCustomDirectory => downloadDirectory.isNotEmpty;

  String get _effectiveDownloadDirectory =>
      _hasCustomDirectory ? downloadDirectory : defaultDownloadDirectory;

  Future<void> _loadDefaultDownloadDirectory() async {
    final directory = await getDefaultDownloadDirectory();
    if (!mounted) return;
    setState(() {
      defaultDownloadDirectory = directory;
    });
  }

  Future<void> _selectDownloadDirectory() async {
    if (isSelectingDirectory) return;

    setState(() => isSelectingDirectory = true);
    try {
      final selectedPath = await _directoryService.selectDirectory();
      if (selectedPath == null) return;
      if (mounted) {
        setState(() => downloadDirectory = selectedPath);
      }
      KazumiDialog.showToast(message: '다운로드 위치를 변경했습니다. 새 다운로드부터 적용됩니다');
    } on DownloadDirectoryException catch (e) {
      KazumiDialog.showToast(message: e.message);
    } on FileSystemException catch (e) {
      KazumiDialog.showToast(message: '이 폴더에 쓸 수 없습니다: ${e.message}');
    } catch (e) {
      KazumiDialog.showToast(message: '다운로드 위치 선택 실패: $e');
    } finally {
      if (mounted) {
        setState(() => isSelectingDirectory = false);
      }
    }
  }

  Future<void> _resetDownloadDirectory() async {
    await _directoryService.resetDirectory();
    if (mounted) {
      setState(() => downloadDirectory = '');
    }
    KazumiDialog.showToast(message: '기본 다운로드 위치로 복원했습니다. 새 다운로드부터 적용됩니다');
  }

  @override
  Widget build(BuildContext context) {
    return SettingsListPage(title: '다운로드', sections: [
      SettingsSection(
        tiles: [
          SettingsSliderTile(
            title: const Text('동시 다운로드 회차'),
            value: parallelEpisodes.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            valueLabel: '$parallelEpisodes화',
            onChanged: (value) {
              setState(() => parallelEpisodes = value.toInt());
              GStorage.putSetting(
                SettingsKeys.downloadParallelEpisodes,
                parallelEpisodes,
              );
            },
          ),
          SettingsSliderTile(
            title: const Text('회차별 분할 수'),
            value: parallelSegments.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            valueLabel: '$parallelSegments 개',
            onChanged: (value) {
              setState(() => parallelSegments = value.toInt());
              GStorage.putSetting(
                SettingsKeys.downloadParallelSegments,
                parallelSegments,
              );
            },
          ),
        ],
        bottomInfo: const Text('동시 요청이 많으면 서버에서 제한할 수 있습니다, 새 다운로드부터 적용됩니다'),
      ),
      SettingsSection(
        title: const Text('저장'),
        tiles: [
          SettingsTile(
            title: const Text('다운로드 위치'),
            description: Text(
              _effectiveDownloadDirectory.isEmpty
                  ? '기본 위치 읽는 중…'
                  : _effectiveDownloadDirectory,
            ),
            trailing: isSelectingDirectory
                ? const LoadingIndicator(size: 24)
                : _hasCustomDirectory
                    ? IconButton(
                        tooltip: '기본값 복원',
                        icon: const Icon(Icons.restore_rounded),
                        onPressed: _resetDownloadDirectory,
                      )
                    : const Icon(Icons.chevron_right_rounded),
            onPressed: (_) => _selectDownloadDirectory(),
          ),
          SettingsTile.switchTile(
            onToggle: (value) {
              setState(() => downloadDanmaku = value ?? !downloadDanmaku);
              GStorage.putSetting(
                  SettingsKeys.downloadDanmaku, downloadDanmaku);
            },
            title: const Text('화면 댓글도 함께 저장'),
            initialValue: downloadDanmaku,
          ),
        ],
      ),
    ]);
  }
}
