import 'dart:io';

enum SuperResolutionMode {
  off(
    storageValue: 1,
    label: '닫기',
  ),
  sharpen(
    storageValue: 4,
    label: '선명도만 개선',
    description: 'Anime4K S로 원래 해상도를 유지하면서 화질을 개선합니다',
  ),
  efficiency(
    storageValue: 2,
    label: '효율 우선',
    description: 'Anime4K S/M 모델 사용, 낮은 부하',
  ),
  quality(
    storageValue: 3,
    label: '화질 우선',
    description: 'Anime4K VL 모델 사용, 높은 그래픽 성능 필요',
  );

  const SuperResolutionMode({
    required this.storageValue,
    required this.label,
    this.description,
  });

  final int storageValue;
  final String label;
  final String? description;

  static SuperResolutionMode fromStorageValue(int value) {
    return SuperResolutionMode.values.firstWhere(
      (mode) => mode.storageValue == value,
      orElse: () => SuperResolutionMode.off,
    );
  }
}

enum SuperResolutionShader {
  fragment(
    storageValue: 1,
    label: '프래그먼트 셰이더',
    description: 'Anime4K 원본 방식으로 호환성이 가장 좋습니다',
  ),
  compute(
    storageValue: 2,
    label: '컴퓨트 셰이더',
    description: '원본과 같은 화질로 대체로 더 빠릅니다',
  );

  const SuperResolutionShader({
    required this.storageValue,
    required this.label,
    required this.description,
  });

  final int storageValue;
  final String label;
  final String description;

  /// Compute variants are offered on Windows, Linux, and Android.
  static bool get selectable =>
      Platform.isWindows || Platform.isLinux || Platform.isAndroid;

  static SuperResolutionShader fromStorageValue(int value) {
    if (!selectable) {
      return SuperResolutionShader.fragment;
    }
    return SuperResolutionShader.values.firstWhere(
      (shader) => shader.storageValue == value,
      orElse: () => SuperResolutionShader.fragment,
    );
  }
}
