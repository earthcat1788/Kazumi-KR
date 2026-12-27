import '../lib/korean/tmdb.dart';

void check(bool ok,String label){
  if(!ok)throw StateError(label);
  print('PASS $label');
}
Future<void> main()async{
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
}
