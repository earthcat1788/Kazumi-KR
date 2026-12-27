import 'dart:io';
import 'package:kazumi/korean/ko.dart';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kazumi/bean/dialog/dialog.dart';
import 'package:kazumi/bean/widget/kazumi_menu.dart';
import 'package:kazumi/modules/bangumi/bangumi_item.dart';
import 'package:kazumi/services/logging/logger.dart';
import 'package:kazumi/utils/device.dart';
import 'package:saver_gallery/saver_gallery.dart';
import 'package:url_launcher/url_launcher.dart';

class InfoActionsMenu extends StatefulWidget {
  const InfoActionsMenu({super.key, required this.bangumiItem});

  final BangumiItem bangumiItem;

  @override
  State<InfoActionsMenu> createState() => _InfoActionsMenuState();
}

class _InfoActionsMenuState extends State<InfoActionsMenu> {
  bool _savingCover = false;

  String get _title => widget.bangumiItem.nameCn.trim().isEmpty
      ? widget.bangumiItem.name
      : widget.bangumiItem.nameCn;

  void _notify(String message) {
    if (mounted) KazumiDialog.showToast(context: context, message: message);
  }

  Future<void> _copyTitle() async {
    try {
      await Clipboard.setData(ClipboardData(text: _title));
      _notify('제목을 복사했습니다');
    } catch (error) {
      KazumiLogger().w('InfoActionsMenu: failed to copy title', error: error);
      _notify('복사 실패. 다시 시도하세요');
    }
  }

  Future<void> _openExternally() async {
    try {
      if (await launchUrl(
        Uri.https('bangumi.tv', '/subject/${widget.bangumiItem.id}'),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (error) {
      KazumiLogger().w('InfoActionsMenu: failed to open browser', error: error);
    }
    _notify('브라우저를 열 수 없습니다');
  }

  Future<void> _saveCover() async {
    if (_savingCover) return;
    final item = widget.bangumiItem;
    final imageUrl = ['large', 'common', 'medium', 'small', 'grid']
        .map((size) => item.images[size]?.trim() ?? '')
        .firstWhere((url) => url.isNotEmpty, orElse: () => '');
    final poster=await LocalKo.poster(item);
    if(!mounted)return;
    if (imageUrl.isEmpty && poster==null) {
      _notify('표지 없음');
      return;
    }
    final fileName = _coverFileName(_title, item.id);
    setState(() => _savingCover = true);
    try {
      final bytes = await _loadCoverPng(imageUrl,poster);
      if (!mounted) return;

      if (isDesktop()) {
        final path = await FilePicker.platform.saveFile(
          dialogTitle: '표지 저장',
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: const ['png'],
          bytes: bytes,
          lockParentWindow: true,
        );
        if (path != null) _notify('표지를 저장했습니다');
        return;
      }

      final result = await SaverGallery.saveImage(
        bytes,
        fileName: fileName,
        skipIfExists: false,
      );
      if (!result.isSuccess) {
        throw StateError(result.errorMessage ?? 'Gallery save failed');
      }
      _notify('사진 앱에 저장했습니다');
    } catch (error) {
      KazumiLogger().w('InfoActionsMenu: failed to save cover', error: error);
      _notify('표지 저장 실패. 다시 시도하세요');
    } finally {
      if (mounted) setState(() => _savingCover = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KazumiMenuButton(
      menuChildren: [
        KazumiMenuItem(
          onPressed: _savingCover ? null : _saveCover,
          label: _savingCover ? '저장 중…' : '표지 저장',
        ),
        KazumiMenuItem(
          onPressed: _title.trim().isEmpty ? null : _copyTitle,
          label: '제목 복사',
        ),
        KazumiMenuItem(
          onPressed: _openExternally,
          label: '외부에서 열기',
        ),
      ],
      builder: (context, toggle) => IconButton(
        tooltip: '더보기',
        icon: const Icon(Icons.more_horiz_rounded),
        onPressed: toggle,
      ),
    );
  }
}

String _coverFileName(String title, int subjectId) {
  final safeTitle = String.fromCharCodes(
    title
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_')
        .trim()
        .runes
        .take(60),
  );
  return '${safeTitle.isEmpty ? '표지' : safeTitle}-$subjectId.png';
}

Future<Uint8List> _loadCoverPng(String imageUrl,File? poster) async {
  final file = poster??await CachedNetworkImageProvider.defaultCacheManager
      .getSingleFile(imageUrl)
      .timeout(const Duration(seconds: 30));
  final codec = await ui.instantiateImageCodec(await file.readAsBytes());
  try {
    final frame = await codec.getNextFrame();
    try {
      // Normalize cached formats to PNG without downscaling.
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Could not encode cover');
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      frame.image.dispose();
    }
  } finally {
    codec.dispose();
  }
}
