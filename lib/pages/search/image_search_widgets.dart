part of 'image_search_page.dart';

class _ImageSourceSelector extends StatelessWidget {
  const _ImageSourceSelector(
      {required this.useUrl, required this.enabled, required this.onChanged});
  final bool useUrl;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ConnectedButtonGroup<bool>(
      segments: [
        for (final url in [false, true])
          ButtonSegment(
            value: url,
            label: Text(url ? '이미지 링크' : '기기 이미지'),
            icon: Icon(url == useUrl
                ? Icons.check_rounded
                : url
                    ? Icons.link_rounded
                    : Icons.photo_library_outlined),
          ),
      ],
      selected: useUrl,
      onSelected: enabled ? onChanged : null,
    );
  }
}

class _ImageSearchEmblem extends StatelessWidget {
  const _ImageSearchEmblem({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return StateIconBadge(
      icon: Icons.image_search_rounded,
      size: size,
      iconSize: size * .44,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
    );
  }
}

class _ScreenshotTip extends StatelessWidget {
  const _ScreenshotTip();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final type = Theme.of(context).textTheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.aspect_ratio_rounded, size: 24, color: colors.primary),
      const SizedBox(width: 12),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('전체 화면을 사용하면 더 정확합니다', style: type.titleSmall),
        const SizedBox(height: 4),
        Text('원본 비율을 유지하고 검은 여백, 워터마크, 합성을 피하세요.',
            style: type.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
      ])),
    ]);
  }
}

class _ImageSearchResults extends StatelessWidget {
  const _ImageSearchResults(
      {required this.results,
      required this.searching,
      required this.error,
      required this.onRetry,
      required this.onSelect,
      required this.onPreview});
  final List<ResultItem> results;
  final bool searching;
  final String error;
  final VoidCallback? onRetry;
  final ValueChanged<String> onSelect;
  final ValueChanged<Uri> onPreview;

  @override
  Widget build(BuildContext context) {
    if (searching) {
      return const _ImageSearchLoadingState();
    }
    if (results.isEmpty) {
      if (error != '일치하는 결과가 없습니다') {
        return GeneralErrorWidget(
          title: '인식을 완료하지 못했습니다',
          errMsg: error,
          icon: Icons.wifi_off_rounded,
          onRetry: onRetry,
          retryText: '다시 인식',
        );
      }
      return const GeneralEmptyState(
        icon: Icons.image_search_rounded,
        title: '일치하는 장면이 없습니다',
      );
    }
    final colors = Theme.of(context).colorScheme;
    final type = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
          header: true,
          liveRegion: true,
          child: Text('검색 결과 ${results.length} 개 유사 장면',
              style:
                  type.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
      if (error.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(error, style: type.bodyMedium?.copyWith(color: colors.error)),
      ],
      const SizedBox(height: 20),
      _BestMatch(
          result: results.first, onSelect: onSelect, onPreview: onPreview),
      if (results.length > 1) ...[
        const SizedBox(height: 28),
        Text('다른 유사 장면',
            style: type.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        ...results.skip(1).indexed.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: splitListRowGap),
              child: _OtherMatch(
                  result: entry.$2,
                  first: entry.$1 == 0,
                  last: entry.$1 == results.length - 2,
                  onSelect: onSelect),
            )),
      ],
    ]);
  }
}

class _ImageSearchLoadingState extends StatelessWidget {
  const _ImageSearchLoadingState();
  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 32),
          child: Column(children: [
            const LoadingIndicator(size: 72, semanticsLabel: '장면 대조 중'),
            const SizedBox(height: 24),
            Text('이 장면을 찾는 중',
                textAlign: TextAlign.center,
                style:
                    type.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ));
  }
}

class _BestMatch extends StatelessWidget {
  const _BestMatch(
      {required this.result, required this.onSelect, required this.onPreview});
  final ResultItem result;
  final ValueChanged<String> onSelect;
  final ValueChanged<Uri> onPreview;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final type = Theme.of(context).textTheme;
    final similarity = result.similarity;
    final lowSimilarity =
        similarity == null || !similarity.isFinite || similarity < .87;
    final video = _parseHttpUrl(result.video ?? '');
    final details = Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          _Metadata(
              icon: Icons.movie_outlined, label: _episode(result.episode)),
          _Metadata(icon: Icons.schedule_rounded, label: _timeRange(result)),
        ]),
        if (lowSimilarity) ...[
          const SizedBox(height: 12),
          Text('유사도가 낮습니다. 장면을 비교하거나 다른 캡처를 사용하세요.',
              style: type.bodyMedium?.copyWith(color: colors.onSurface)),
        ],
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            onPressed: () => onSelect(_title(result)),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            icon: const Icon(Icons.search_rounded, size: 20),
            label: const Text('이 작품 검색'),
          ),
          if (video != null)
            OutlinedButton.icon(
              onPressed: () => onPreview(video),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.onSurface,
                side: BorderSide(color: colors.onSurface.withValues(alpha: .5)),
                minimumSize: const Size(0, 48),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text('장면 미리보기'),
            ),
        ]),
      ]),
    );
    final frame = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height < 500 ? 112 : 200,
        child: _TraceFrame(result: result),
      ),
    );
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('최고 유사도',
                      style:
                          type.labelLarge?.copyWith(color: colors.onSurface)),
                  Text('${_similarity(result)} 유사',
                      style: type.titleMedium?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w700)),
                ]),
            const SizedBox(height: 8),
            Text(_title(result),
                style: type.headlineSmall?.copyWith(
                    color: colors.onSurface, fontWeight: FontWeight.w700)),
          ]),
        ),
        LayoutBuilder(builder: (context, constraints) {
          if (constraints.maxWidth >= 600) {
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Padding(
                      padding: const EdgeInsets.only(left: 12, bottom: 12),
                      child: frame)),
              Expanded(child: details),
            ]);
          }
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: frame),
                details,
              ]);
        }),
      ]),
    );
  }
}

class _OtherMatch extends StatelessWidget {
  const _OtherMatch(
      {required this.result,
      required this.first,
      required this.last,
      required this.onSelect});
  final ResultItem result;
  final bool first;
  final bool last;
  final ValueChanged<String> onSelect;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final type = Theme.of(context).textTheme;
    return SplitListRow(
      first: first,
      last: last,
      color: colors.surface,
      onTap: () => onSelect(_title(result)),
      child: Semantics(
        button: true,
        label: '검색 ${_title(result)}',
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
              builder: (context, constraints) => Row(children: [
                    if (constraints.maxWidth >= 300 &&
                        MediaQuery.textScalerOf(context).scale(16) < 24) ...[
                      SizedBox(
                          width: constraints.maxWidth >= 400 ? 112 : 80,
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: _TraceFrame(result: result))),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(_title(result),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: type.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text(
                              '${_episode(result.episode)} · ${_similarity(result)} 유사',
                              style: type.bodyMedium
                                  ?.copyWith(color: colors.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          Text(_timeRange(result),
                              style: type.bodySmall
                                  ?.copyWith(color: colors.onSurfaceVariant)),
                        ])),
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_outward_rounded,
                        size: 20, color: colors.onSurfaceVariant),
                  ])),
        ),
      ),
    );
  }
}

class _Metadata extends StatelessWidget {
  const _Metadata({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Text.rich(
          TextSpan(children: [
            WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(icon, size: 16, color: colors.onSurface)),
            TextSpan(text: '  $label'),
          ]),
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(color: colors.onSurface)),
    );
  }
}

class _TraceFrame extends StatelessWidget {
  const _TraceFrame({required this.result});
  final ResultItem result;
  @override
  Widget build(BuildContext context) {
    final source = result.image;
    final colors = Theme.of(context).colorScheme;
    final placeholder = Center(
        child: Icon(Icons.movie_outlined,
            size: 40, color: colors.onSurfaceVariant));
    return AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: colors.surfaceContainerLow,
          child: source == null || source.isEmpty
              ? placeholder
              : Image.network(source,
                  fit: BoxFit.contain,
                  semanticLabel: '${_title(result)}일치 장면',
                  errorBuilder: (context, error, stack) => placeholder,
                  loadingBuilder: (context, child, progress) =>
                      progress == null ? child : placeholder),
        ));
  }
}

String _title(ResultItem result) {
  final title = result.anilist?.title;
  for (final value in [
    title?.chinese,
    title?.native,
    title?.romaji,
    title?.english,
    result.filename
  ]) {
    if (value != null && value.trim().isNotEmpty) return value.trim();
  }
  return '알 수 없는 작품';
}

String _episode(dynamic value) {
  String number(num n) => n % 1 == 0 ? n.toInt().toString() : n.toString();
  if (value is num && value.isFinite) return '${number(value)}화';
  if (value is List) {
    final numbers =
        value.whereType<num>().where((n) => n.isFinite).map(number).toList();
    if (numbers.isNotEmpty) return '${numbers.join(' / ')}화';
  }
  return '회차 미상';
}

String _similarity(ResultItem result) {
  final value = result.similarity;
  return value == null || !value.isFinite
      ? '알 수 없음'
      : '${(value.clamp(0, 1) * 100).toStringAsFixed(1)}%';
}

String _timeRange(ResultItem result) {
  String time(double value) {
    final seconds = value.floor();
    final minutes = seconds ~/ 60;
    return '${minutes.toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  final from = result.from ?? result.at;
  final to = result.to;
  if (from == null || !from.isFinite || from < 0) return '시간 미상';
  if (to == null || !to.isFinite || to < from) return time(from);
  return '${time(from)} – ${time(to)}';
}

Uri? _parseHttpUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  return uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty
      ? uri
      : null;
}
