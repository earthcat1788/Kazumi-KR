part of 'tmdb.dart';

/// Distinguish a TV series from its seasons, split cours and special episodes.
class LinkedTitle {
  static Future<Map<String,String>> resolve(TitleLink link, String name,
      Map<String,String> cached, TmdbFetch? fetch) async {
    final id = link.id!;
    final kind = link.kind!;
    final season = link.season, episode = link.episode;
    final key = 'direct-v1/${link.path}';
    final result = <String,String>{
      if (cached['mapping']==key) ...cached,
      'kind':kind, 'tmdb':id, 'mapping':key,
      if (season!=null) 'season':'$season',
      if (episode!=null) 'firstEpisode':'$episode',
    };
    if (result['title']!=null) result['title']=SeriesName.clean(result['title']!);
    final now = DateTime.now().millisecondsSinceEpoch;
    final stamp = int.tryParse(result['checked'] ?? '') ?? 0;
    final ttl = KoreanMetadata.complete(result) ? const Duration(days:14) : const Duration(hours:6);
    if (fetch == null || (now >= stamp && now-stamp < ttl.inMilliseconds)) return result;
    try {
      final detail = await fetch('$kind/$id', {'append_to_response':'translations,alternative_titles'});
      if (detail['id'].toString()!=id) return result;
      final fields = KoreanMetadata.readFields(detail);
      final original = fields['title'];
      if (season == null) {
        result.addAll(fields);
      } else {
        final entries = (detail['seasons'] as List? ?? const []).whereType<Map>()
            .where((s) => s['season_number']==season).toList();
        if (entries.length!=1) return result;
        final current = KoreanMetadata.readFields(entries.single);
        final seasonTitle = current['title'] ?? '';
        final specific = original != null &&
            KoreanMetadata.normalize(seasonTitle).contains(KoreanMetadata.normalize(original)) &&
            KoreanMetadata.normalize(seasonTitle)!=KoreanMetadata.normalize(original);
        final explicit = SeriesName.parse(name).number ?? SeriesName.parse(link.original).number;
        if (original != null && season > 0) {
          final base = specific ? seasonTitle : SeriesName(name,explicit ?? season).format(original);
          result['title'] = base;
        }
        if (season == 0 && episode != null) {
          final ep = await fetch(link.path, {});
          if (ep['season_number']==0 && ep['episode_number']==episode) {
            final single = KoreanMetadata.readFields(ep);
            final epName = single['title'];
            if (original != null && epName != null && !RegExp(r'^(에피소드\s*\d+|\d+화)$').hasMatch(epName)) {
              result['title'] = '$original · $epName';
            }
            if (single['summary']!=null) result['summary']=single['summary']!;
          }
        } else if (current['summary']!=null) {
          result['summary']=current['summary']!;
        }
      }
      result['checked']='$now';
    } catch (_) {
      // Retain the keyed result on network failures. Never search for a different show.
    }
    return result;
  }
}
