/// Bangumi 收藏类型枚举
/// via: https://bangumi.github.io/api/#/model-CollectionType
enum BangumiCollectionType {
  unknown(0, '알 수 없음'),

  planToWatch(1, '보고 싶어요'),

  watched(2, '시청 완료'),

  watching(3, '시청 중'),

  onHold(4, '보류'),

  abandoned(5, '중단');

  const BangumiCollectionType(this.value, this.label);

  final int value;
  final String label;

  static BangumiCollectionType fromValue(int value) {
    return BangumiCollectionType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => BangumiCollectionType.unknown,
    );
  }
}
