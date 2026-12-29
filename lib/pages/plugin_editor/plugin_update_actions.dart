import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/plugins/plugins_controller.dart';

Future<void> updateAllPluginsWithFeedback(
  PluginsController controller, {
  required bool ensureCatalog,
}) async {
  KazumiDialog.showToast(message: '업데이트 중');
  try {
    final result = await controller.tryUpdateAllPlugin(
      ensureCatalog: ensureCatalog,
    );
    KazumiDialog.showToast(message: _batchUpdateMessage(result));
  } catch (_) {
    KazumiDialog.showToast(message: '규칙 업데이트 실패');
  }
}

Future<PluginUpdateResult> updatePluginWithFeedback(
  PluginsController controller,
  String name, {
  required bool installing,
}) async {
  KazumiDialog.showToast(message: installing ? '가져오는 중' : '업데이트 중');
  late final PluginUpdateResult result;
  try {
    result = await controller.tryUpdatePluginByName(name);
  } catch (_) {
    KazumiDialog.showToast(message: '규칙 저장 실패');
    return PluginUpdateResult.failed;
  }
  final message = switch (result) {
    PluginUpdateResult.updated => installing ? '가져오기 성공' : '업데이트 완료',
    PluginUpdateResult.requiresNewerClient => '더 높은 버전의 앱이 필요합니다',
    PluginUpdateResult.failed => installing ? '규칙 가져오기 실패' : '규칙 업데이트 실패',
    PluginUpdateResult.notNewer => '서버 규칙이 더 새롭지 않아 건너뛰었습니다',
  };
  KazumiDialog.showToast(message: message);
  return result;
}

Future<void> reorderPluginWithFeedback(
  PluginsController controller,
  int oldIndex,
  int newIndex,
) async {
  try {
    await controller.onReorder(oldIndex, newIndex);
  } catch (_) {
    KazumiDialog.showToast(message: '규칙 순서 저장 실패');
  }
}

/// Returns whether the rules were removed.
Future<bool> removePluginsWithFeedback(
  PluginsController controller,
  Set<String> names,
) async {
  try {
    await controller.removePlugins(names);
  } catch (_) {
    KazumiDialog.showToast(message: '규칙 삭제 실패, 다시 시도하세요');
    return false;
  }
  KazumiDialog.showToast(
    message: '삭제됨 ·  ${names.length == 1 ? names.first : '${names.length} 개 규칙'}',
  );
  return true;
}

String _batchUpdateMessage(PluginBatchUpdateResult result) {
  if (result.hasNoCandidates) {
    return '업데이트할 규칙이 없습니다';
  }
  if (result.failed == 0 &&
      result.requiresNewerClient == 0 &&
      result.notNewer == 0) {
    return '업데이트 완료 ${result.updated} 건';
  }

  final parts = <String>['성공 ${result.updated} 건'];
  if (result.requiresNewerClient > 0) {
    parts.add('호환되지 않음 ${result.requiresNewerClient} 건');
  }
  if (result.notNewer > 0) {
    parts.add('건너뜀 ${result.notNewer} 건');
  }
  if (result.failed > 0) {
    parts.add('실패 ${result.failed} 건');
  }
  return '업데이트 완료: ${parts.join(', ')}';
}
