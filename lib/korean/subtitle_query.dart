import 'episode_match.dart';
import 'subtitle_language.dart';
import 'tmdb.dart';

/// The selected episode belongs to the broadcast season. TMDB sometimes
/// combines several of those seasons into one continuous episode list.
class SubtitleQuery {
  final int season, episode;
  final String korean;
  final bool movie;
  const SubtitleQuery._(this.season, this.episode, this.korean, this.movie);

  static String clean(String text) => SeriesName.clean(text);
  static String base(String text) => SeriesName.parse(text).base;

  factory SubtitleQuery({
    required int selected,
    required String localized,
    required List<String> originals,
    int? mappedSeason,
    int? firstEpisode,
    bool movie = false,
  }) {
    final title = clean(localized);
    if (movie) return SubtitleQuery._(1, selected, title, true);
    final seasonHint = [...originals, title].map(seasonOf).whereType<int>().firstOrNull;
    final split = [...originals, title].any((s) =>
      RegExp(r'(?:第?\s*[2-9]\s*(?:クール|쿨|部)|後半|後編|\bpart[ ._-]*[2-9]\b|파트\s*[2-9])',
          caseSensitive: false).hasMatch(s));
    final start = firstEpisode ?? 1;
    final broadcast = mappedSeason != 0 && !split && seasonHint != null &&
        seasonHint > 1 && (mappedSeason == null || seasonHint > mappedSeason);
    final season = (broadcast ? seasonHint : mappedSeason) ?? seasonHint ?? 1;
    final episode = broadcast ? selected : selected + start - 1;
    String name = title;
    if (season > 1 && RegExp('[가-힣]').hasMatch(title)) {
      final parsed = SeriesName.parse(title);
      if (parsed.number != null || seasonOf(title) == null) {
        name = '${parsed.base} ${season}기';
      }
    }
    return SubtitleQuery._(season, episode, name, false);
  }

  String get code => 'S${season.toString().padLeft(2,"0")}E${episode.toString().padLeft(2,"0")}';
  String get display => movie ? korean : '$korean ${episode}화';

  Set<String> apiNames(Iterable<String> names) => {
    for (final name in names) movie ? clean(name) : base(name),
  }..remove('');

  /// Only the free-text provider uses decorated keywords. APIs receive
  /// season_number and episode_number separately from the series name.
  List<String> keywords({
    required SubtitleStage stage,
    required String original,
    required String en,
    required Iterable<String> alternatives,
  }) {
    final main = clean(en.isEmpty ? original : en);
    final name = clean(original);
    final compact = korean.replaceAll(RegExp(r'\s+'), '');
    final names = <String>{korean, name, main, ...alternatives.map(clean)}..remove('');
    final terms = <String>{
      if (stage == SubtitleStage.japanese) ...[
        if (!movie) '$name 第${episode}話',
        name, '$name 日本語字幕',
        if (!movie) '${base(name)} $code',
        if (!movie) '${base(main)} $code',
        '$main Japanese subtitles',
      ] else if (stage == SubtitleStage.all) ...[
        if (!movie) '${base(main)} $code',
        if (!movie) '${base(name)} $code',
        main, name, korean, if (!movie) display,
      ] else if (stage == SubtitleStage.english) ...[
        if (!movie) '${base(main)} $code',
        main, '$main subtitles', '$name srt',
      ] else ...[
        display, korean,
        if (!movie) '$korean ${episode.toString().padLeft(2, "0")}화',
        '$display 자막', '$display smi', '$korean 자막', '$korean smi',
        if (!movie) '$compact${episode}화',
        '${compact}한글자막',
        if (!movie) '${base(main)} $code',
        '$name 한글자막',
      ],
      ...names,
      for (final n in names) n.replaceAll(RegExp(r'\s+'), ''),
      for (final n in names) n.replaceAll(RegExp(r'[^\w가-힣ぁ-ヿ一-龥]+'), ' ').trim(),
    }..remove('');
    return terms.take(stage == SubtitleStage.korean ? 18 : 10).toList();
  }

  bool matchesEpisode(String name) {
    if (movie) return true;
    final sn = seasonOf(name);
    return episodeOf(name) == episode &&
        (sn == season || (sn == null && season == 1));
  }
}
