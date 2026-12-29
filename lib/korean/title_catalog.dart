import 'dart:convert';
import 'tmdb.dart';

/// Only a path from the bundled bangumi-data snapshot can become a TMDB URL.
class TitleLink {
  final String original, date, website, path;
  TitleLink(this.original, this.date, this.website, this.path);
  static final _pattern = RegExp(r'^(tv|movie)/([1-9]\d*)(?:/season/(\d+)(?:/episode/([1-9]\d*))?)?$');
  late final RegExpMatch? parsed = _pattern.firstMatch(path);
  String? get kind => parsed?[1];
  String? get id => parsed?[2];
  int? get season => int.tryParse(parsed?[3] ?? '');
  int? get episode => int.tryParse(parsed?[4] ?? '');
  String get identity => KoreanMetadata.normalize(original);

  static Map<int, TitleLink> read(String json) {
    final rows = jsonDecode(json)['rows'] as Map;
    return {
      for (final e in rows.entries)
        int.parse(e.key): TitleLink(e.value[0],e.value[1],e.value[2],e.value[3])
    };
  }
}

class TitlePack {
  final int revision;
  final Map<int, String> titles;
  final Map<int, List<String>> aliases;
  const TitlePack(this.revision, this.titles, this.aliases);
  static const empty = TitlePack(0, {}, {});

  static bool valid(Object? text) => text is String &&
    text.trim().isNotEmpty && text.length <= 260 &&
    RegExp('[가-힣]').hasMatch(text) && !RegExp(r'[\x00-\x1f\x7f<>]').hasMatch(text);

  static TitlePack decode(String text) {
    final doc = jsonDecode(text);
    if (doc is! Map || doc['format'] != 1 || doc['revision'] is! int ||
        doc['revision'] <= 0 || doc['titles'] is! Map) {
      throw const FormatException('Invalid title catalog');
    }
    final titles = <int,String>{};
    for (final entry in (doc['titles'] as Map).entries) {
      final id = int.tryParse(entry.key);
      if (id == null || id <= 0 || !valid(entry.value) || titles.containsKey(id)) {
        throw const FormatException('Invalid title');
      }
      titles[id] = (entry.value as String).trim();
    }
    if (titles.isEmpty) throw const FormatException('Empty title catalog');
    final aliases = <int,List<String>>{};
    for (final entry in (doc['aliases'] as Map? ?? {}).entries) {
      final id = int.parse(entry.key);
      final values = entry.value as List;
      if (!titles.containsKey(id) || values.length > 20 || !values.every(valid)) {
        throw const FormatException('Invalid alias');
      }
      aliases[id] = values.cast<String>();
    }
    return TitlePack(doc['revision'], titles, aliases);
  }
}

class ScheduleMatch {
  static String _url(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || !['https','http'].contains(uri.scheme) || uri.host.isEmpty) return '';
    return uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'),'') +
      uri.path.replaceFirst(RegExp(r'/+$'),'');
  }

  static DateTime? _date(String value) {
    final m = RegExp(r'^(\d{4})[-./]?(\d\d)[-./]?(\d\d)').firstMatch(value);
    if (m == null) return null;
    final d = DateTime.utc(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    return d.year == int.parse(m[1]!) && d.month == int.parse(m[2]!) && d.day == int.parse(m[3]!) ? d : null;
  }

  /// Batch match on the device. Never send a viewing history or a search term.
  static Map<String,String> match(Map<int,TitleLink> links, Iterable<Map> schedule) {
    final byName = <String,List<int>>{}, bySite = <String,List<int>>{};
    for (final entry in links.entries) {
      final key = entry.value.identity;
      final site = _url(entry.value.website);
      if (key.isNotEmpty) (byName[key] ??= []).add(entry.key);
      if (site.isNotEmpty) (bySite[site] ??= []).add(entry.key);
    }
    final results = <int,Set<String>>{};
    for (final row in schedule) {
      final title = row['subject'];
      if (!TitlePack.valid(title)) continue;
      final jp = KoreanMetadata.normalize('${row['originalSubject'] ?? ''}');
      final site = _url('${row['website'] ?? ''}');
      final date = _date('${row['startDate'] ?? ''}');
      final possible = <int>{...?(byName[jp]), ...?(bySite[site])};
      final candidates = possible.where((id) {
        final link = links[id]!;
        final exactTitle = jp.isNotEmpty && jp == link.identity;
        final exactSite = site.isNotEmpty && site == _url(link.website);
        final begin = _date(link.date);
        if (date != null && begin != null) {
          if (date.difference(begin).inDays.abs() > 14) return false;
          return exactTitle || (exactSite && jp.isEmpty);
        }
        return exactTitle && exactSite;
      }).toList();
      if (candidates.length == 1) {
        (results[candidates.single] ??= {}).add((title as String).trim());
      }
    }
    return {for(final e in results.entries) if(e.value.length == 1) e.key.toString(): e.value.single};
  }
}
