import "../lib/korean/episode_match.dart";
import '../lib/korean/tmdb.dart';

void check(bool ok,String label){
  if(!ok)throw StateError(label);
  print('PASS $label');
}
Future<void> main()async{
  final blue=SeriesName.parse('ぐらんぶる Season 3');
  check(blue.base=='ぐらんぶる'&&blue.format('그랑블루')=='그랑블루 3기','season split and Korean formatting');
  check(SeriesName.parse('原作 第2期').number==2&&SeriesName.parse('원작 3기').number==3&&SeriesName.parse('86').number==null,'explicit season only');
  Future<Map<String,dynamic>> tv(String path,Map<String,dynamic> params)async{
    if(path=='search/tv')return {'results':[{'original_name':'ぐらんぶる','name':'그랑블루','genre_ids':[16],'id':17,'first_air_date':'2018-07-14'}]};
    return {'id':17,'seasons':[{'season_number':3,'air_date':'2026-07-06','overview':'시즌 소개'}]};
  }
  final season=await blue.lookup(tv,2026);
  check(season['title']=='그랑블루 3기'&&season['summary']=='시즌 소개','match by season air date');
  check((await blue.lookup(tv,2025)).isEmpty,'reject wrong season air year');
  check(blue.koreanAlias(['그랑블루','그랑블루 2기'])=='그랑블루 3기'&&blue.koreanAlias(['다른 이름','두 이름'])==null,'unique Korean alias only');
  final wikiPage={'ns':0,'categories':[{'title':'Category:日本の漫画'}],'langlinks':[{'lang':'ko','title':'그랑블루 (만화)'}]};
  check(blue.linkedTitle({'query':{'pages':[wikiPage]}})=='그랑블루 3기','linked Korean title');
  check(blue.linkedTitle({'query':{'pages':[{...wikiPage,'pageprops':{'disambiguation':''}}]}})==null,'reject ambiguous wiki');
  Future<Map<String,String>> run(TmdbFetch? fetch,{int id=2567,String name='生徒会の一存',int year=2009,Map<String,String> cached=const {},List<String> aliases=const []})=>
    KoreanMetadata.load(id:id,name:name,year:year,aliases:aliases,cached:cached,fetch:fetch);
  final calls=<String>[];
  final matched=await run((path,params)async{
    calls.add(path);
    return {'id':56783,'name':'Student Council','overview':'','translations':{'translations':[
      {'iso_639_1':'ko','data':{'overview':'한국어 소개 테스트'}}
    ]}};
  },cached:{'kind':'tv','tmdb':'77','title':'학생회의 한 가지 견해','summary':'오류'});
  check(calls.join()=='tv/56783'&&matched['title']=='학생회의 일존'&&matched['summary']=='한국어 소개 테스트','direct lookup and stale cache');
  final offline=await run((_,params)async=>throw StateError('offline'));
  check(offline['title']=='학생회의 일존'&&offline['summary']!.contains('스기사키'),'offline fallback');
  final missing=await run(null,name:'');
  check(missing['tmdb']=='56783'&&KoreanMetadata.complete(missing),'no key or original name');
  final other=await run(null,id:111,year:2012,name:'生徒会の一存 Lv.2');
  check(other.isEmpty,'no season crossover');
  final fixed=await run((path,params)async=>{'id':56,'overview':'상세 정보'},id:321,name:'Example',cached:{'tmdb':'56','kind':'movie','title':'작품'});
  check(fixed['title']=='작품'&&fixed['summary']=='상세 정보','repair missing overview');
  final sample={'media_type':'tv','original_name':'ＡＢ別名作品','name':'작품','overview':'소개','first_air_date':'2009-10-02','id':12};
  final alias=await run((path,params)async=>{'results':[sample]},id:322,name:'Example',aliases:['別名作品']);
  check(alias['tmdb']=='12','alias with matching year');
  final ambiguous=await run((path,params)async=>{'results':[sample,sample]},id:323,name:'別名作品');
  check(ambiguous.isEmpty,'reject ambiguous match');
  final mismatch=await run((path,params)async=>{'results':[sample]},id:324,name:'別名作品',year:2015);
  check(mismatch.isEmpty,'reject wrong year');
  final maken=await run((path,params)async{
    calls.add(path);
    return {'id':60732,'name':'마켄키!','overview':'소개'};
  },id:21580,name:'マケン姫っ!',year:2011,cached:{'kind':'tv','tmdb':'99','title':'마구 소녀!','summary':'오류'});
  check(calls.last=='tv/60732'&&maken['title']=='마켄키!','Maken-Ki corrected mapping');
  final alternative=await run((path,params)async=>{'id':53,'alternative_titles':{'results':[{'iso_3166_1':'KR','title':'등록명'}]}},
    id:55,name:'Example',cached:{'kind':'tv','tmdb':'53','summary':'소개'});
  check(KoreanMetadata.displayTitle(alternative,'Example','',translated:'기계번역')=='등록명','KR alternative before machine translation');
  check(KoreanMetadata.displayTitle({},'作品','',translated:'작품')=='작품(作品)','fallback translation with original');
  check(KoreanMetadata.displayTitle({},'作品','',translated:'作品')=='作品','no duplicated original');
  check(episodeOf('第02集')==2&&episodeOf('FX.S01E02.1080p')==2&&episodeOf('02.ass')==2,'episode labels');
  check(episodeOf('FX.Fighter.Kurumi.chan.S01.CR.English.Dub.SDH.CC.-Ryanswan')==null,'season alone is not episode');
  final pack={'season':1,'episode':1,'episode_from':1,'episode_end':12,'full_season':true,'release_name':'FX.S01.CR','url':'/subtitle/pack.zip',
    'unpack_files':[for(int i=1;i<=12;i++){'season':1,'episode':i,'language':'EN','url':'/subtitle/pack/$i','name':'FX.S01E$i.srt'},
      {'season':1,'episode':2,'language':'AR','url':'/subtitle/pack/ar','name':'FX.S01E02.srt'}]};
  check(subFiles(pack,1,2,'en').single.path=='/subtitle/pack/2','season pack only E02 and EN');
  check(subFiles(pack,2,2,'en').isEmpty,'reject season mismatch');
  check(subFiles({'episode':1,'url':'/subtitle/1.zip','name':'FX.S01.CR'},1,2,'en').isEmpty,'reject metadata mismatch');
  check(subFiles({'episode':2,'url':'/subtitle/1.zip','name':'FX.S01E01.srt'},1,2,'en').isEmpty,'reject inconsistent filename');
  check(subFiles({'url':'/subtitle/pack.zip','name':'FX.S01.CR','full_season':true},1,2,'en').single.exact==false,'unverified archive needs confirmation');
}
