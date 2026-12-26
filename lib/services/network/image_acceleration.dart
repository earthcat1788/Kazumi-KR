import 'package:kazumi/services/network/acceleration_mode.dart';
import 'package:kazumi/services/storage/storage.dart';

enum ImageAcceleration implements AccelerationMode {
  direct,
  ech,
  mirror;

  static ImageAcceleration get current =>
      values.asNameMap()[GStorage.getSetting(SettingsKeys.imageAcceleration)] ??
      ech;

  @override
  String get label => switch (this) {
    direct => '직접 연결',
    ech => 'ECH',
    mirror => '미러',
  };

  @override
  String get description => switch (this) {
    direct => '원본 이미지 로딩',
    ech => '암호화 핸드셰이크(권장)',
    mirror => '이미지 미러 사용',
  };
}
