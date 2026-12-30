import 'dart:convert';
import 'dart:io';
import '../lib/korean/subdl_page.dart';
import '../lib/korean/episode_match.dart';
import '../lib/korean/subtitle_language.dart';
import '../lib/korean/subtitle_query.dart';

void check(bool value,String label){
  if(!value)throw StateError(label);
  print('PASS $label');
}

Future<void> main()async{
  final page=subdlPage('https://subdl.com/s/info/pMllhTioKA/fx-fighter-kurumi-chan')!;
  final html='<title>Download Arabic Subtitles for FX Fighter Kurumi-chan (2026) - Season 1</title>'+
      [for(final ep in ['01','02','02','03'])
        '<a href="https://dl.subdl.com/subtitle/pack/$ep?t=sample"><span>S00E$ep</span>[Crunchyroll] FX Senshi Kurumi-chan - $ep.ass<span>59 KB</span></a>'].join()+
        '<a href="https://dl.subdl.com/subtitle/pack/note">S00E02 Mirai Anime.txt</a>';
  final result=mobileFiles(html,1,2);
  check(result.lang=='ar'&&result.files.single.url.endsWith('/02?t=sample'),'Arabic E02 web link, signed query preserved, duplicates and TXT removed');
  check(mobileFiles(html,1,5).files.isEmpty,'missing episode not substituted');
  check(subdlPage('https://subdl.com.example.org/s/info/123/foo')==null,'reject unrelated domain');
  final pack={'season':1,'episode':1,'language':'Arabic','release_name':'[Crunchyroll] FX Senshi Kurumi-chan - 01 ~ 12 END',
    'unpack_files':[for(final i in [1,2,3]){'season':0,'episode':i,'name':'[Crunchyroll] FX Senshi Kurumi-chan - 0$i.ass','url':'/subtitle/pack/$i'}]};
  final candidates=subFiles(pack,1,2,'ar');
  check(candidates.single.path.endsWith('/2')&&!candidates.single.exact,'S00 is a manual choice only');
  check(subFiles(pack,1,2,'en').isEmpty,'Arabic not labeled English');
  const stages=SubtitleStage.values;
  const jp=SubtitleStage.japanese;
  const all=SubtitleStage.all;
  check(stages.map((s)=>s.label).join(' → ')==subtitleOrder &&
      stages.map((s)=>s.code).join(',')=='ko,en,ja,' &&
      stages.map((s)=>s.gom).join(',')=='kr,eng,ja,multi' &&
      SubtitleStage.korean.next==SubtitleStage.english && SubtitleStage.english.next==jp &&
      jp.next==all && all.next==null, 'KO -> EN -> JA -> unrestricted, including GOM tabs');
  check(jp.subdlFilter['languages']=='JA' && jp.openFilter['languages']=='ja' &&
      jp.sourceFilter['language']=='japanese' && all.subdlFilter.isEmpty &&
      all.openFilter.isEmpty && all.sourceFilter.isEmpty, 'no final API language restriction');
  final query=SubtitleQuery(selected:1,localized:'내 마음의 위험한 녀석 2기 (13화부터)',
    originals:['僕の心のヤバイやつ 第2期'],mappedSeason:1,firstEpisode:13);
  List<String> terms(SubtitleStage stage)=>query.keywords(stage:stage,original:'僕の心のヤバイやつ 第2期',
    en:'The Dangers in My Heart',alternatives:[]);
  check(terms(jp).first.endsWith('第2期 第1話') && terms(jp).any((q)=>q.contains('日本語字幕')) &&
    terms(all).first.endsWith('S02E01') && !stages.expand(terms).any((q)=>q.contains('화부터')||q.contains('S01E13')),
    'Japanese keywords and unrestricted pass preserve S02E01');
  check(['日本語','jpn','JA','Japanese','ja-JP'].every((tag)=>jp.resolve(tag)=='ja') &&
      all.resolve('BR_PT')=='pt-BR' && all.resolve('中文')=='und' &&
      all.resolve('zh_bg')=='zh-Hant' && all.resolve('French')=='fr' &&
      all.resolve(null)=='und' && !jp.accepts('ar'), 'language aliases, regions and missing labels');
  final mixed={'season':2,'full_season':true,'language':'Arabic',
    'unpack_files':[
      for(final tag in ['EN','ja','ES','pt-br','RU','AR','FR','km'])
        {'episode':1,'name':'Show.S02E01.$tag.ass','language':tag,'url':'/subtitle/pack/$tag'},
      {'episode':2,'name':'Show.S02E02.ja.ass','language':'JA','url':'/subtitle/other'},
      {'episode':1,'season':1,'language':'JA','url':'/subtitle/wrongSeason'}
    ]};
  final world=subFiles(mixed,2,1,all.code);
  check(world.length==8 && world.every((f)=>f.exact) &&
    world.map((f)=>f.language).toSet().containsAll({'en','ja','ar','ru','es','fr','pt-BR','km'}) &&
    subFiles(mixed,2,1,jp.code).single.language=='ja' && subFiles(mixed,2,1,'ko').isEmpty,
    'multilingual packs keep per-file languages and reject other episodes');
  List<String> passes(List<String> available){
    final attempted=<String>[];
    for(final stage in stages){
      attempted.add(stage.name);
      final files=[for(final lang in available)...subFiles({
        'season':2,'episode':1,'language':lang,'url':'/subtitle/$lang'
      },2,1,stage.code)];
      if(!stage.continueSearch(hasExactMatch:files.any((h)=>h.exact)))break;
    }
    return attempted;
  }
  check(passes(['ko','ja']).length==1 && passes(['en','ja','ar']).length==2 &&
    passes(['ja','ar']).length==3 && passes(['fr','ar']).length==4 && passes([]).length==4,
    'stop at the first matching language or search all four stages');
  final unknown=subFiles({'season':2,'episode':1,'url':'/subtitle/unspecified'},2,1,'').single;
  check(unknown.language=='und'&&!unknown.exact && all.accepts('und') &&
      !all.continueSearch(hasExactMatch:false),'unknown language never auto-applies and search terminates');
  check(mobileFiles(html.replaceAll('Arabic','Japanese'),1,2).lang=='ja' &&
      mobileFiles(html.replaceAll('Arabic','Spanish'),1,2).lang=='es',
      'SubDL links keep Japanese and Spanish language tags');
  check(['おかえり','你好','مرحبا','Привет','กลับมาแล้ว','Olá'].every(hasCaptionText) &&
    !hasCaptionText('123 08:00') && subtitleStorage('sub.42.2.1','ko')=='sub.42.2.1' &&
    world.map((f)=>subtitleStorage('sub.42.2.1',f.language)).toSet().length==8,
    'Unicode translation and distinct per-language caption keys');
  final client=HttpClient()..connectionTimeout=const Duration(seconds:8);
  try{
    final req=await client.getUrl(page);
    req.followRedirects=false;
    final response=await req.close().timeout(const Duration(seconds:10));
    if(response.statusCode!=200){print('Live SubDL HTTP ${response.statusCode}');return;}
    final source=await response.transform(utf8.decoder).join().timeout(const Duration(seconds:10));
    final live=mobileFiles(source,1,2);
    print('Live SubDL ${live.lang} E02 candidates: ${live.files.length}');
  }catch(e){print('Live SubDL unavailable: ${e.runtimeType}');}
  finally{client.close(force:true);}
}
