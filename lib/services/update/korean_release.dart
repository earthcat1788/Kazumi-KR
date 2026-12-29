import 'package:kazumi/utils/version.dart';

/// Public tags may be aliases (e.g. catboo2). Only use the current version
/// field in the notes, never the previous version or unrelated dependencies.
String? newerKoreanRelease(Map<String, dynamic> data, String local, int build) {
  if (data['draft'] == true || data['prerelease'] == true) return null;
  final version = RegExp(
    r'(?:^|[^\d.])v?(\d+\.\d+\.\d+)(?:\s*(?:[-+_(]|build\s*)\s*(\d+)\)?)?(?!\d)',
    caseSensitive: false,
  );
  final field = RegExp(
    r'^[ \t*#-]*(?:앱\s*)?(?:버전|version|빌드 정보)[ *]*[:：][ *]*([^\r\n]+)',
    multiLine: true, caseSensitive: false,
  ).firstMatch(data['body']?.toString() ?? '')?.group(1);
  final sources = [
    data['tag_name'], field, data['name'],
    for (final asset in data['assets'] as List? ?? const [])
      if (asset is Map && asset['name'].toString().endsWith('.ipa')) asset['name'],
  ];
  String? remote;
  int? number;
  for (final source in sources) {
    if (source is! String) continue;
    final match = version.firstMatch(source.replaceAll('_KO_', '+').replaceAll('_KR_', '+'));
    if (match == null || (remote != null && remote != match[1])) continue;
    remote = match[1]!;
    number = int.tryParse(match[2] ?? '');
    if (number != null) break;
  }
  if (remote == null) throw const FormatException('한글판 버전 확인 실패');
  if (needUpdate(local, remote) || (local == remote && (number ?? 0) > build)) {
    return number == null ? remote : '$remote ($number)';
  }
  return null;
}
