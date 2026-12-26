/// 收藏类型枚举
///
/// 用于标识番剧的收藏状态
enum CollectType {
  /// 未收藏
  none(0, '미등록'),

  /// 在看
  watching(1, '시청 중'),

  /// 想看
  planToWatch(2, '보고 싶어요'),

  /// 搁置
  onHold(3, '보류'),

  /// 看过
  watched(4, '시청 완료'),

  /// 抛弃
  abandoned(5, '중단');

  const CollectType(this.value, this.label);

  /// 数值表示
  final int value;

  /// 显示标签
  final String label;

  /// 根据数值获取枚举
  static CollectType fromValue(int value) {
    return CollectType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => CollectType.none,
    );
  }

  /// 是否为有效的收藏状态（排除未收藏）
  bool get isCollected => this != CollectType.none;
}
