import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:kazumi/services/logging/logger.dart';

class MeteredNetworkService {
  MeteredNetworkService._();

  static final ValueNotifier<bool> _metered = ValueNotifier<bool>(false);
  static StreamSubscription<List<ConnectivityResult>>? _subscription;
  static int _revision = 0;

  static bool get _supported =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static bool get isMetered => _metered.value;

  static ValueListenable<bool> get listenable => _metered;

  static Future<void> refresh() async {
    if (!_supported) return;
    final revision = ++_revision;
    try {
      // Reset event deduplication after missed background network changes.
      final previous = _subscription;
      _subscription = null;
      await previous?.cancel();
      if (revision != _revision) return;
      _subscription = Connectivity().onConnectivityChanged.listen(
        (results) {
          _revision++;
          _apply(results);
        },
        onError: (Object error) {
          KazumiLogger().w('Network: 네트워크 유형 감지 중단 $error');
        },
      );
      final results = await Connectivity()
          .checkConnectivity()
          .timeout(const Duration(seconds: 3));
      // Discard queries superseded by a refresh or a network event.
      if (revision == _revision) {
        _apply(results);
      }
    } catch (error) {
      KazumiLogger().w('Network: 네트워크 유형 확인 실패. 이전 상태 유지 $error');
    }
  }

  static void _apply(List<ConnectivityResult> results) {
    final metered = _isMetered(results);
    if (metered == null || metered == _metered.value) {
      return;
    }
    KazumiLogger()
        .i(metered ? 'Network: 모바일 데이터로 전환' : 'Network: Wi-Fi 또는 로컬 네트워크로 전환');
    _metered.value = metered;
  }

  // WLAN wins during handovers; unknown transports retain the last known state.
  static bool? _isMetered(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      return false;
    }
    if (results.contains(ConnectivityResult.mobile)) {
      return true;
    }
    return null;
  }
}
