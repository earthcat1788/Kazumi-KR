import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/pages/download/download_detail_page.dart';
import 'package:kazumi/pages/download/download_page.dart';
import 'package:kazumi/pages/download/download_controller.dart';
import 'package:kazumi/pages/route_error_page.dart';

final downloadModule = createModule(
  path: '/download',
  register: (c) {
    c
      ..route(
        '/',
        child: (context, state) => DownloadPage(
          controller: inject<DownloadController>(),
        ),
      )
      ..route(
        '/detail',
        child: (context, state) {
          final recordKey = state.arguments;
          final controller = inject<DownloadController>();
          if (recordKey is! String ||
              controller.getRecordSnapshot(recordKey) == null) {
            return const RouteErrorPage(message: '다운로드 기록이 없습니다, 돌아가서 다시 시도하세요.');
          }
          return DownloadDetailPage(
            recordKey: recordKey,
            controller: controller,
          );
        },
      );
  },
);
