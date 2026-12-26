import 'package:cached_network_image/cached_network_image.dart';
import 'package:kazumi/request/core/dio_factory.dart';
import 'package:kazumi/request/core/ech_transport.dart';
import 'package:kazumi/services/logging/logger.dart';
import 'package:kazumi/services/network/proxy_aware_image_cache_manager.dart';

// WebView proxies are configured separately by their platform controllers.
class ProxyManager {
  ProxyManager._();

  static void applyProxy() {
    _resetClients();
    KazumiLogger().i('Proxy: 네트워크 설정 갱신 완료');
  }

  static void clearProxy() {
    _resetClients();
    KazumiLogger().i('Proxy: 네트워크 프록시 초기화 완료');
  }

  static void _resetClients() {
    DioFactory.reset();
    EchTransport.reset();
    CachedNetworkImageProvider.defaultCacheManager =
        ProxyAwareImageCacheManager.instance;
  }
}
