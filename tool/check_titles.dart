import 'dart:convert';
import 'dart:io';
import '../lib/korean/title_catalog.dart';
import '../lib/korean/tmdb.dart';
import '../lib/korean/subtitle_query.dart';
import '../lib/korean/subtitle_language.dart';
import '../lib/korean/episode_match.dart';

void check(bool ok, String label) {
  if (!ok) throw StateError(label);
  print('PASS $label');
}

Future<void> main() async {
  final data = File('assets/statements/ko_titles.json').readAsStringSync();
  final pack = TitlePack.decode(data);
  final index = TitleLink.read(File('assets/statements/ko_index.json').readAsStringSync());
  final dangers = index[441795]!;
  const series = '내 마음의 위험한 녀석';
  const seasonName = '$series 2기';
  const stale = '$seasonName (13화부터)';
  const en = 'The Dangers in My Heart';
  check(dangers.id=='207250' && dangers.season==1 && dangers.episode==13 &&
      pack.titles[441795]==seasonName && pack.titles[394260]==series, 'real S01E13 catalog fixture');
  SubtitleQuery selected(int ep) => SubtitleQuery(selected:ep, localized:stale,
      originals:['僕の心のヤバイやつ 第2期', dangers.original, '我心里危险的东西 第二季'],
      mappedSeason:dangers.season, firstEpisode:dangers.episode);
  final q = selected(1);
  final terms = q.keywords(stage:SubtitleStage.korean, original:dangers.original, en:en,
      alternatives:[stale, '내마위 2기']);
  check(q.code=='S02E01' && q.season==2 && q.episode==1 && selected(2).code=='S02E02' &&
      selected(13).code=='S02E13' && selected(13).display=='$seasonName 13화',
      'player episodes 1, 2, 13 follow broadcast season');
  check(terms[0]=='$seasonName 1화' && terms[1]==seasonName &&
      terms.contains('$seasonName 1화 smi') && terms.contains('$seasonName smi') &&
      terms.contains('$seasonName 01화') && terms.contains('$en S02E01') &&
      !terms.any((t)=>RegExp('화부터|13화|2기 2기|S01E13').hasMatch(t)), 'clean season and episode searches including SMI');
  print('GOM query fixture ${terms.take(7).join(" · ")}');
  final api = q.apiNames([en, dangers.original, stale, '']);
  check(api.length==3 && api.containsAll({series,en,'僕の心のヤバイやつ'}) &&
      q.keywords(stage:SubtitleStage.english,original:dangers.original,en:en,alternatives:[stale]).first=='$en S02E01',
      'API names and English backup without offset or duplicated season');
  check(['$series 2기 1화.smi','내마위2기01화.smi','$series 시즌 2 제1화','$en.S02E01.srt','第2期 第01話.ass'].every(q.matchesEpisode) &&
      !['$series 1기 1화.smi','$series 2기 11화','$series 2기 13화','$series 1화','S01E13','第2期','第2クール'].any(q.matchesEpisode) &&
      episodeOf('第2期')==null && episodeOf('第2クール')==null,'require season and episode evidence');
  check(['작품 2기','작품 제2기','작품 시즌 2','작품 Season 2','작품 2nd Season','作品(第2期)','作品 第2季'].every((title)=>
      SubtitleQuery(selected:1,localized:'작품',originals:[title],mappedSeason:1,firstEpisode:25).code=='S02E01'),
      'recognize explicit seasons across languages');
  check(SubtitleQuery(selected:1,localized:'작품 3기',originals:['作品(第3期)'],mappedSeason:1,firstEpisode:49).code=='S03E01' &&
      SubtitleQuery(selected:1,localized:'작품 2기',originals:['作品(第2期)第2クール'],mappedSeason:2,firstEpisode:13).code=='S02E13' &&
      SubtitleQuery(selected:1,localized:'작품',originals:['作品 第2クール'],mappedSeason:1,firstEpisode:13).code=='S01E13' &&
      SubtitleQuery(selected:1,localized:'작품',originals:['作品'],mappedSeason:0,firstEpisode:2).code=='S00E02' &&
      SubtitleQuery(selected:1,localized:'영화 (2026)',originals:['映画'],movie:true).display=='영화 (2026)',
      'season 3, split cours, specials and films remain distinct');
  final files=subFiles({'season':2,'full_season':true,'unpack_files':[
    for(final n in ['2기 1화','2기 11화','1기 1화','2기 13화']){'name':'$series $n.smi','url':'/subtitle/$n'}
  ]},q.season,q.episode,'ko');
  check(files.single.exact && files.single.name=='$seasonName 1화.smi', 'season pack contains exactly the selected episode');
  final old = await LinkedTitle.resolve(dangers,dangers.original,
      {'mapping':'direct-v1/${dangers.path}','title':stale},null);
  check(old['title']==seasonName && old['firstEpisode']=='13', 'legacy offline title cleans only the hint');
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
  check(split['title']=='등록 제목 2기' && split['season']=='2' && split['firstEpisode']=='13' && split['summary']=='시즌 줄거리',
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
