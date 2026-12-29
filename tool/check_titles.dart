import 'dart:convert';
import 'dart:io';
import '../lib/korean/title_catalog.dart';
import '../lib/korean/tmdb.dart';

void check(bool ok, String label) {
  if (!ok) throw StateError(label);
  print('PASS $label');
}

Future<void> main() async {
  final data = File('assets/statements/ko_titles.json').readAsStringSync();
  final pack = TitlePack.decode(data);
  final index = TitleLink.read(File('assets/statements/ko_index.json').readAsStringSync());
  final nia = index[624085]!;
  check(nia.id=='312850' && nia.kind=='tv' &&
    pack.titles[624085]=='흉란영애 니아 리스톤 병약한 영애로 전생한 살신 무인의 화려한 무쌍담' &&
    pack.aliases[624085]!.contains('니아 리스톤'), 'Nia Liston offline title and reverse lookup');
  for (final invalid in ['{}','{"format":1,"revision":2,"titles":{"1":"wrong"}}',
      '{"format":1,"revision":1,"titles":{"abc":"제목"}}']) {
    try {TitlePack.decode(invalid); throw StateError('invalid catalog accepted');}
    on FormatException { /* expected */ }
  }
  final row = {'subject':'애니시아 예시','website':'https://kyoranreijo-pr.com',
    'originalSubject':nia.original,'startDate':'2026-10-06'};
  final subset = {624085:nia,123:TitleLink(nia.original,'2024-10-06',nia.website,'tv/12')};
  check(ScheduleMatch.match(subset,[row])['624085']=='애니시아 예시', 'anissia date and original');
  check(ScheduleMatch.match(subset,[{...row,'originalSubject':''}])['624085']=='애니시아 예시','anissia website and date');
  check(ScheduleMatch.match(subset,[{...row,'startDate':'1999-01-01'}]).isEmpty &&
    ScheduleMatch.match({...subset,998:nia},[row]).isEmpty &&
    ScheduleMatch.match(subset,[row,{...row,'subject':'다른 제목'}]).isEmpty,
    'reject ambiguous season or conflicting title');
  final untouched = await LinkedTitle.resolve(nia,nia.original,
    {'kind':'tv','tmdb':'999','title':'오역','summary':'소개'},null);
  check(untouched['tmdb']=='312850' && untouched['title']==null, 'ignore stale titles without API');
  final requests=<String>[];
  Future<Map<String,dynamic>> mock(String path,Map<String,dynamic> params) async {
    requests.add(path);
    if (path=='tv/7/season/0/episode/2') return {'name':'외전','season_number':0,'episode_number':2};
    if (path=='movie/42') return {'id':42,'title':'극장판 예시'};
    return {'id':int.parse(path.split('/')[1]),'name':'등록 제목','overview':'소개',
      'seasons':[{'season_number':2,'overview':'시즌 줄거리'},{'season_number':0}]};
  }
  final direct = await LinkedTitle.resolve(nia,nia.original,untouched,mock);
  await LinkedTitle.resolve(nia,nia.original,direct,mock);
  check(requests.join()=='tv/312850' && direct['title']=='등록 제목', 'ID without multi-search, warm cache');
  final split=await LinkedTitle.resolve(TitleLink('','','','tv/7/season/2/episode/13'),'例',{},mock);
  check(split['season']=='2' && split['firstEpisode']=='13' && split['summary']=='시즌 줄거리',
      'split cour and start episode');
  final special=await LinkedTitle.resolve(TitleLink('','','','tv/7/season/0/episode/2'),'例',{},mock);
  check(special['title']=='등록 제목 · 외전', 'special with episode name');
  final movie=await LinkedTitle.resolve(TitleLink('','','','movie/42'),'例',{},mock);
  check(movie['title']=='극장판 예시' && movie['kind']=='movie', 'movie namespace');
  print('Title catalog ${pack.revision} contains ${pack.titles.length} titles and ${index.length} index entries');
  // Public service health is independent from reproducible fixture tests.
  final client=HttpClient()..connectionTimeout=const Duration(seconds:6);
  try {
    final request=await client.getUrl(Uri.https('api.anissia.net','/anime/schedule/2'));
    request.followRedirects=false;
    final res=await request.close().timeout(const Duration(seconds:8));
    final json=jsonDecode(await utf8.decoder.bind(res).join().timeout(const Duration(seconds:8)));
    final rows=(json['data'] as List).whereType<Map>();
    print('Anissia public feed ${json["code"]} entries ${rows.length} matched ${ScheduleMatch.match(index,rows).length}');
  } catch(e) {
    print('Anissia public feed unavailable ${e.runtimeType}');
  } finally {
    client.close(force:true);
  }
}
