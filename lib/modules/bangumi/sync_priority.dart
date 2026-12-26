enum BangumiSyncPriority {
  localFirst(0, '로컬 우선'),
  bangumiFirst(1, 'Bangumi우선'),
  timeFirst(2, '최신순');

  const BangumiSyncPriority(this.value, this.label);

  final int value;
  final String label;

  static BangumiSyncPriority fromValue(int value) {
    return BangumiSyncPriority.values.firstWhere(
      (item) => item.value == value,
      orElse: () => BangumiSyncPriority.localFirst,
    );
  }
}
