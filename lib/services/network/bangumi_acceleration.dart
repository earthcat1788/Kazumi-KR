import 'package:kazumi/services/network/acceleration_mode.dart';
import 'package:kazumi/services/storage/storage.dart';

enum BangumiAcceleration implements AccelerationMode {
  direct,
  ech,
  mirror;

  static BangumiAcceleration get current =>
      values.asNameMap()[GStorage.getSetting(
        SettingsKeys.bangumiAcceleration,
      )] ??
      (GStorage.getSetting(SettingsKeys.enableBangumiProxy) ? mirror : direct);

  @override
  String get label => switch (this) {
    direct => '직접 연결',
    ech => 'ECH',
    mirror => '미러',
  };

  @override
  String get description => switch (this) {
    direct => '공식 API 사용',
    ech => '암호화 핸드셰이크 사용',
    mirror => '미러 API',
  };
}
