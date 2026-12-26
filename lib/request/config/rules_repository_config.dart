import 'package:kazumi/request/config/api_endpoints.dart';

class RulesRepositoryConfig {
  const RulesRepositoryConfig._();

  static String normalizeForStorage(String input) {
    if (input.trim().isEmpty) {
      return '';
    }
    final normalized = _baseUri(input).toString();
    return normalized == ApiEndpoints.pluginShop ? '' : normalized;
  }

  static Uri catalogUri(String repository) {
    return _baseUri(repository).resolve('index.json');
  }

  static Uri ruleUri(String repository, String ruleName) {
    return _baseUri(
      repository,
    ).resolveUri(Uri(pathSegments: ['$ruleName.json']));
  }

  static Uri _baseUri(String repository) {
    final value = repository.trim();
    if (value.isEmpty) {
      return Uri.parse(ApiEndpoints.pluginShop);
    }

    final uri = Uri.tryParse(value);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        !uri.hasAuthority ||
        uri.host.isEmpty) {
      throw const FormatException('규칙 저장소는 올바른 HTTP 또는 HTTPS URL');
    }
    if (uri.userInfo.isNotEmpty) {
      throw const FormatException('저장소 주소에 사용자 이름이나 비밀번호를 포함할 수 없습니다');
    }
    if (uri.hasQuery || uri.hasFragment) {
      throw const FormatException('저장소 주소에 쿼리나 프래그먼트를 포함할 수 없습니다');
    }
    if (uri.host == 'github.com') {
      throw const FormatException('GitHub 웹페이지 대신 raw 파일 주소를 사용하세요');
    }

    // Keep inner empty segments, e.g. in proxy prefixes like `/https://...`.
    final segments = [...uri.pathSegments];
    while (segments.isNotEmpty && segments.last.isEmpty) {
      segments.removeLast();
    }
    final last = segments.isEmpty ? null : segments.last;
    if (last?.toLowerCase() == 'index.json') {
      segments.removeLast();
    } else if (last != null && last.contains('.') && !uri.path.endsWith('/')) {
      throw const FormatException('저장소 주소는 디렉터리이거나 index.json 로 끝나야 합니다');
    }

    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      pathSegments: [...segments, ''],
    );
  }
}
