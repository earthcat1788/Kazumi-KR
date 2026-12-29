import 'package:flutter/foundation.dart';
import 'package:kazumi/modules/bangumi/bangumi_interest.dart';
import 'package:kazumi/utils/async_rate_limiter.dart';
import 'package:kazumi/services/storage/bangumi_interest_store.dart';
import 'package:kazumi/modules/collect/collect_sync_merger.dart';
import 'package:kazumi/services/storage/storage.dart';
import 'package:kazumi/services/logging/logger.dart';
import 'package:kazumi/modules/bangumi/sync_priority.dart';
import 'package:kazumi/request/apis/bangumi_api.dart';
import 'package:kazumi/request/core/network_exception.dart';
import 'package:kazumi/utils/async_serial_queue.dart';
import 'package:mobx/mobx.dart';

part 'bangumi_sync_service.g.dart';

class BangumiSyncService extends _BangumiSyncService with _$BangumiSyncService {
  BangumiSyncService._internal();
  static final BangumiSyncService _instance = BangumiSyncService._internal();
  factory BangumiSyncService() => _instance;

  static const describeError = _BangumiSyncService.describeError;
}

abstract class _BangumiSyncService with Store {
  @observable
  String _username = '';
  String get username => initialized ? _username : '';

  @observable
  String? _verifiedToken;
  bool get initialized =>
      _verifiedToken != null && _verifiedToken == _configuredToken;

  @readonly
  bool _isConnecting = false;

  @readonly
  String? _lastError;

  final _operations = AsyncSerialQueue();

  String get _configuredToken =>
      GStorage.getSetting(SettingsKeys.bangumiAccessToken).trim();

  @visibleForTesting
  void resetForTesting() {
    _verifiedToken = null;
    _username = '';
    _lastError = null;
  }

  Future<void> ping() => _operations.run(_connectConfiguredToken);

  Future<void> setEnabled(bool enabled) {
    return _operations.run(() async {
      if (enabled) {
        await _connectConfiguredToken();
      }
      await GStorage.putSetting(SettingsKeys.bangumiSyncEnable, enabled);
      if (!enabled) {
        await BangumiInterestStore.instance.clear();
      }
    });
  }

  Future<String> _validateToken(String token) async {
    if (token.isEmpty) {
      throw StateError('먼저 Bangumi 계정을 연결하세요');
    }
    final user = await BangumiApi.getCurrentUser(accessToken: token);
    final name = user?.username;
    if (name == null || name.trim().isEmpty) {
      throw const FormatException('Bangumi 사용자 정보가 불완전합니다');
    }
    return name;
  }

  Future<void> _connectConfiguredToken() async {
    _isConnecting = true;
    _lastError = null;
    try {
      final token = _configuredToken;
      final name = await _validateToken(token);
      await BangumiInterestStore.instance.setAccount(name);
      _verifiedToken = token;
      _username = name;
    } catch (e) {
      _verifiedToken = null;
      _username = '';
      _lastError = describeError(e);
      KazumiLogger().w('Bangumi: connection failed', error: e);
      rethrow;
    } finally {
      _isConnecting = false;
    }
  }

  // Validate draft credentials before exposing them to other requests.
  Future<void> saveToken(String value) {
    return _operations.run(() async {
      final token = value.trim();
      _isConnecting = true;
      try {
        final name = await _validateToken(token);
        await BangumiInterestStore.instance.setAccount(name,
            commit: () =>
                GStorage.putSetting(SettingsKeys.bangumiAccessToken, token));
        _verifiedToken = token;
        _username = name;
        _lastError = null;
      } catch (e) {
        if (token == _configuredToken) {
          _verifiedToken = null;
          _username = '';
          _lastError = describeError(e);
        }
        rethrow;
      } finally {
        _isConnecting = false;
      }
    });
  }

  static String describeError(Object error) {
    if (error is NetworkException) {
      switch (error.statusCode) {
        case 401:
          return 'Access Token 유효하지 않거나 만료되었습니다, 동기화 설정에서 변경하세요';
        case 403:
          return 'Bangumi 접근 거부. 토큰 권한을 확인하거나 잠시 후 다시 시도하세요';
        case 429:
          return 'Bangumi 요청이 너무 많습니다. 잠시 후 다시 시도하세요';
      }
      if (error.statusCode != null) {
        return 'Bangumi 서비스 요청 실패(HTTP ${error.statusCode}), 잠시 후 다시 시도하세요';
      }
      return error.message;
    }
    if (error is FormatException || error is TypeError) {
      return 'Bangumi 사용자 정보 형식 오류. 잠시 후 다시 시도하세요';
    }
    if (error is StateError) return error.message.toString();
    return 'Bangumi 작업 실패. 잠시 후 다시 시도하세요';
  }

  Future<bool> syncCollectibleWhenIdle(int bangumiId, int localType) {
    return _operations.run(() async {
      if (!initialized) await _connectConfiguredToken();
      return BangumiApi.updateBangumiByType(
        bangumiId,
        localType,
      );
    });
  }

  Future<void> _applyLocalMutation(BangumiLocalMutation mutation) async {
    await GStorage.putCollectible(mutation.collectible);
    // Remote changes must also reach WebDAV's incremental change log.
    await GStorage.appendCollectChange(
      bangumiId: mutation.collectible.bangumiItem.id,
      action: mutation.changeAction,
      type: mutation.collectible.type,
    );
  }

  Future<void> syncCollectibles({
    void Function(String message, int current, int total)? onProgress,
  }) {
    return _operations.run(() async {
      try {
        if (!GStorage.getSetting(SettingsKeys.bangumiSyncEnable)) {
          throw StateError('먼저 Bangumi 동기화를 켜세요');
        }
        await _connectConfiguredToken();
        onProgress?.call('Bangumi 상태 동기화 시작', 0, 0);

        final priority = BangumiSyncPriority.fromValue(
          GStorage.getSetting(SettingsKeys.bangumiSyncPriority),
        );

        final interests = BangumiInterestStore.instance;
        final write = interests.begin();
        final session = interests.session;
        final cachedIds = GStorage.collectibles.values
            .where((entry) => entry.bangumiItem.type == 2 &&
                interests.get(entry.bangumiItem.id) != null)
            .map((entry) => entry.bangumiItem.id).toSet();
        final remoteCollection = await BangumiApi.getBangumiCollectibles(
          username: username,
          limit: 50,
          onProgress: onProgress,
        );

        final mergePlan = CollectSyncMerger.planBangumi(
          localCollectibles: GStorage.collectibles.values.toList(),
          remoteCollections: remoteCollection,
          priority: priority,
        );
        final totalOperations = mergePlan.totalOperations;

        int syncedCount = 0;
        if (mergePlan.localOnlyUploads.isNotEmpty) {
          onProgress?.call('기기에 추가된 상태 업로드 중', syncedCount, totalOperations);
          for (final upload in mergePlan.localOnlyUploads) {
            final updated = await BangumiApi.updateBangumiByType(
              upload.bangumiId,
              upload.type,
            );
            if (!updated) {
              onProgress?.call('기기에서 추가한 상태 업로드 실패', syncedCount, totalOperations);
              throw Exception('동기화 실패 · 항목 ${upload.bangumiId} Bangumi 업로드 실패');
            }
            syncedCount++;
            onProgress?.call('기기에 추가된 상태 업로드 중', syncedCount, totalOperations);
          }
        }

        if (mergePlan.remoteOnlyPuts.isNotEmpty) {
          onProgress?.call('기기에 없는 상태 보완 중', syncedCount, totalOperations);
          for (final mutation in mergePlan.remoteOnlyPuts) {
            await _applyLocalMutation(mutation);
            syncedCount++;
            onProgress?.call('기기에 없는 상태 보완 중', syncedCount, totalOperations);
          }
        }

        if (mergePlan.conflictUploads.isNotEmpty) {
          onProgress?.call(
              '${priority.label}: 충돌한 상태 업로드 중', syncedCount, totalOperations);
          for (final upload in mergePlan.conflictUploads) {
            final updated = await BangumiApi.updateBangumiByType(
              upload.bangumiId,
              upload.type,
            );
            if (!updated) {
              throw Exception('동기화 실패 · 항목 ${upload.bangumiId} Bangumi 업로드 실패');
            }
            syncedCount++;
            onProgress?.call(
                '${priority.label}: 충돌한 상태 업로드 중', syncedCount, totalOperations);
          }
        }
        if (mergePlan.conflictLocalUpdates.isNotEmpty) {
          onProgress?.call(
              '${priority.label}: 기기에서 충돌한 상태 갱신 중', syncedCount, totalOperations);
          for (final mutation in mergePlan.conflictLocalUpdates) {
            await _applyLocalMutation(mutation);
            syncedCount++;
            onProgress?.call(
                '${priority.label}: 기기에서 충돌한 상태 갱신 중', syncedCount, totalOperations);
          }
        }
        final updates = <int, BangumiInterest?>{
          for (final remote in remoteCollection) remote.bangumiId: remote.interest,
        };
        final missing = cachedIds.difference(updates.keys.toSet()).toList();
        final limiter = AsyncRateLimiter(const Duration(milliseconds: 200));
        for (var i = 0; i < missing.length; i++) {
          if (!session.isActive) break;
          onProgress?.call('내 평가 확인 중', i, missing.length);
          await limiter.acquire();
          final item = await BangumiApi.getBangumiInfoByID(missing[i], personal: true);
          if (item != null) updates[missing[i]] = item.interest;
        }
        await write.commit(updates);
        onProgress?.call('Bangumi 상태와 내 평가 동기화 완료', 1, 1);
      } catch (e) {
        KazumiLogger().e('Bangumi sync failed', error: e);
        rethrow;
      }
    });
  }
}
