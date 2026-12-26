part of 'timeline_page.dart';

const _timelineOptionsTitle = '정렬 및 필터';

extension _TimelineSortLabel on TimelineSort {
  String get label => switch (this) {
        TimelineSort.popularity => '인기순',
        TimelineSort.rating => '평점순',
        TimelineSort.defaultOrder => '기본순',
      };
}

class _TimelineOptionsButton extends StatelessWidget {
  const _TimelineOptionsButton({
    required this.availableWidth,
    required this.sort,
    required this.filterCount,
    required this.onPressed,
  });

  final double availableWidth;
  final TimelineSort sort;
  final int filterCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final compact =
        availableWidth < scaler.scale(16) * 22 || scaler.scale(14) > 28;
    final style = StateActionButton.styleOf(context).copyWith(
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
    );
    final summary = '${sort.label}，'
        '${filterCount > 0 ? '사용 중 $filterCount 개 필터' : '필터 없음'}';
    final icon = Badge(
      isLabelVisible: filterCount > 0,
      label: Text('$filterCount'),
      child: const Icon(Icons.tune_rounded, size: 20),
    );
    return Semantics(
      label: _timelineOptionsTitle,
      value: summary,
      button: true,
      onTap: onPressed,
      excludeSemantics: true,
      child: Tooltip(
        message: '$_timelineOptionsTitle：$summary',
        child: compact
            ? FilledButton.tonal(
                style: style,
                onPressed: onPressed,
                child: icon,
              )
            : FilledButton.tonalIcon(
                style: style,
                onPressed: onPressed,
                icon: icon,
                label: Text(sort.label, maxLines: 1),
              ),
      ),
    );
  }
}

class _TimelineOptionsSheet extends StatelessWidget {
  const _TimelineOptionsSheet({required this.controller});

  final TimelineController controller;

  @override
  Widget build(BuildContext context) {
    return Observer(builder: (context) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MaterialBottomSheetHeader(
            title: _timelineOptionsTitle,
            onClose: () => Navigator.of(context).pop(),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: materialBottomSheetContentPadding,
              children: [
                ContentSection(
                  title: '정렬',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in TimelineSort.values)
                        ChoiceChip(
                          label: Text(option.label),
                          selected: controller.sort == option,
                          onSelected: (_) => controller.changeSort(option),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ContentSection.group(
                  title: '표시 범위',
                  children: [
                    for (final (title, value, onChanged) in [
                      (
                        '시청한 작품 숨기기',
                        controller.notShowWatchedBangumis,
                        controller.setNotShowWatchedBangumis,
                      ),
                      (
                        '중단한 작품 숨기기',
                        controller.notShowAbandonedBangumis,
                        controller.setNotShowAbandonedBangumis,
                      ),
                      (
                        '시청 중인 작품만 보기',
                        controller.onlyShowWatchingBangumis,
                        controller.setOnlyShowWatchingBangumis,
                      ),
                    ])
                      Builder(
                        builder: (context) => SwitchListTile(
                          statesController: SplitListRow.statesOf(context),
                          title: Text(title),
                          value: value,
                          onChanged: onChanged,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}
