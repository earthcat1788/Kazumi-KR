part of 'ko.dart';

class TitleService {
  static const _url = 'https://raw.githubusercontent.com/earthcat1788/Kazumi-KR/main/assets/statements/ko_titles.json';
  static const _packKey = 'catalog.pack.v1';
  static const _scheduleKey = 'catalog.schedule.v1';
  static Map<int,TitleLink> links = {};
  static TitlePack _bundled = TitlePack.empty, _newer = TitlePack.empty;
  static Map<String,String> _schedule = {};
  static final status = ValueNotifier<String>('');
  static Future<String>? _pending;
  static bool get updates => Ko.enabled('catalogUpdates');
  static bool get anissia => Ko.enabled('anissia');
  static TitlePack get pack => updates && _newer.revision > _bundled.revision ? _newer : _bundled;
  static String? local(int id) => Ko.prefs?.getString('ko.customTitle.$id');
  static String? schedule(int id) => anissia ? _schedule['$id'] : null;
  static String? preferred(int id) => local(id) ?? pack.titles[id];
  static String? saved(int id) {
    if(!Ko.enabled('metadata'))return null;
    final choice=preferred(id);
    if(choice!=null)return choice;
    final raw=LocalKo.box?.get('tmdb.v4.$id');
    if(raw!=null){
      try {
        final cached=jsonDecode(raw)['title'];
        if(cached is String && cached.isNotEmpty)return SeriesName.clean(cached);
      } catch(_) {}
    }
    return schedule(id);
  }
  static List<String> terms(int id) => [if(saved(id) case final String value) value, ...?pack.aliases[id]];
  static int? season(int id)=>links[id]?.season;
  static int? firstEpisode(int id)=>links[id]?.episode;
  static String get stats => '내장·업데이트 작품명 ${pack.titles.length}개  ·  애니시아 ${anissia ? _schedule.length : 0}개\n'
      'TMDB 연결 ${links.values.where((e) => e.id != null).length}개  ·  목록 버전 ${pack.revision}';

  static Future<void> init() async {
    try {
      _bundled = TitlePack.decode(await rootBundle.loadString('assets/statements/ko_titles.json'));
    } catch (_) { status.value = '내장 작품명 목록을 읽지 못했습니다.'; }
    try {
      links = TitleLink.read(await rootBundle.loadString('assets/statements/ko_index.json'));
    } catch (_) { status.value = '작품 ID 목록을 읽지 못했습니다.'; }
    try {
      final saved = LocalKo.box?.get(_packKey);
      if (saved != null) _newer = TitlePack.decode(saved);
    } catch (_) {}
    try {
      final saved = LocalKo.box?.get(_scheduleKey);
      if (saved != null) _schedule = Map<String,String>.from(jsonDecode(saved));
    } catch (_) {}
    Timer(const Duration(seconds: 3), () {
      if (Ko.enabled('metadata') && (updates || anissia)) unawaited(refresh());
    });
  }

  static void reset() {
    _newer = TitlePack.empty;
    _schedule = {};
    status.value = '';
  }

  static Iterable<String> search(String text) {
    final query = Ko.normalize(text);
    if (query.length < 2) return const [];
    final exact = <String>{}, partial = <String>{};
    final names = <int,String>{
      if (anissia) for (final e in _schedule.entries) int.parse(e.key):e.value,
      ...pack.titles,
    };
    for (final key in Ko.prefs?.getKeys() ?? const <String>{}) {
      if (!key.startsWith('ko.customTitle.')) continue;
      final id = int.tryParse(key.split('.').last);
      if (id != null && local(id) != null) names[id] = local(id)!;
    }
    for (final e in names.entries) {
      final original = links[e.key]?.original ?? '';
      if (original.isEmpty) continue;
      for (final v in {e.value, if (pack.titles[e.key] != null) pack.titles[e.key]!, ...?pack.aliases[e.key]}) {
        final name = Ko.normalize(v);
        if (query == name) {
          exact.add(original);
        } else if (query.length >= 3 && name.contains(query)) {
          partial.add(original);
        }
      }
    }
    return {...exact,...partial}.take(4);
  }

  static Future<String> refresh({bool force = false}) =>
      _pending ??= _update(force).whenComplete(() { _pending = null; });

  static Future<String> _update(bool force) async {
    final epoch = LocalKo.epoch;
    final now = DateTime.now().millisecondsSinceEpoch;
    bool due(String key) {
      final last = int.tryParse(LocalKo.box?.get('$key.time') ?? '') ?? 0;
      return force || now < last || now-last >= const Duration(days:1).inMilliseconds;
    }
    final wantPack = updates && due(_packKey);
    final wantSchedule = anissia && due(_scheduleKey);
    if (!wantPack && !wantSchedule) return '사용할 작품명 서비스를 켜 주세요.';
    final dio = Dio(BaseOptions(connectTimeout:const Duration(seconds:5),
      receiveTimeout:const Duration(seconds:8), followRedirects:false,
      responseType:ResponseType.plain, headers:{'User-Agent':'Kazumi-KR/2.5.2'}));
    final notes = <String>[];
    bool changed = false;
    status.value = '작품명 목록을 확인하고 있습니다…';
    try {
      if (wantPack) {
        try {
          final text = (await dio.get<String>(_url)).data!;
          if (text.length > 2500000) throw const FormatException();
          final remote = TitlePack.decode(text);
          if (epoch != LocalKo.epoch) return '캐시를 비웠습니다.';
          if (updates) {
            if (remote.revision > pack.revision) {
              await LocalKo.box?.put(_packKey,text);
              _newer = remote;
              changed = true;
              notes.add('한글판 목록 v${pack.revision} 적용');
            } else {
              notes.add('한글판 목록이 최신입니다.');
            }
            LocalKo.put('$_packKey.time','$now');
          }
        } catch (_) { notes.add('GitHub 연결 실패 · 기존 목록 유지'); }
      }
      if (wantSchedule && anissia) {
        int received = 0;
        final entries = <Map>[];
        // Request at most two days in parallel; retain matches for completed shows.
        for (var day=0; day<9; day+=2) {
          if (epoch != LocalKo.epoch || !anissia) break;
          await Future.wait([for(var i=day; i<day+2 && i<9; i++) (() async {
            final n = i;
            try {
              final response = await dio.get<String>('https://api.anissia.net/anime/schedule/$n');
              final payload = jsonDecode(response.data!);
              if (payload is Map && payload['code']=='ok' && payload['data'] is List) {
                received++;
                entries.addAll((payload['data'] as List).whereType<Map>());
              }
            } catch (_) {}
          })()]);
          if (day == 0 && received==0) break;
        }
        if (epoch != LocalKo.epoch) return '캐시를 비웠습니다.';
        if (anissia && entries.isNotEmpty) {
          final found = ScheduleMatch.match(links,entries);
          final next = {..._schedule, ...found};
          if (found.entries.any((e) => _schedule[e.key] != e.value)) {
            await LocalKo.box?.put(_scheduleKey,jsonEncode(next));
            _schedule = next;
            changed = true;
          }
          notes.add('애니시아 ${found.length}개 일치 · 편성표 $received/9개 수신');
          if (received == 9) LocalKo.put('$_scheduleKey.time','$now');
        } else if (anissia) {
          notes.add('애니시아 편성표 수신 실패 · 기존 목록 유지');
        }
      }
    } catch (_) { notes.add('저장 실패 · 기존 목록 유지'); }
    finally {
      dio.close();
      if (epoch == LocalKo.epoch) {
        status.value = notes.join('\n');
        if (changed) Ko.refresh();
      }
    }
    return status.value;
  }
}
