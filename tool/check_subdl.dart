import 'dart:convert';
import 'dart:io';
import '../lib/korean/subdl_page.dart';
import '../lib/korean/episode_match.dart';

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
