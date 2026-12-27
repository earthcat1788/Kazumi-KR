part of 'subtitles.dart';

typedef _Hit=({String site,String name,bool exact,Future<Uint8List> Function() fetch});

class _Finder {
  final BangumiItem item;
  final int episode;
  final bool english;
  _Finder(this.item,this.episode,{this.english=false});
  String en='';
  String get lang=>english?'en':'ko';
  String get label=>english?'영어':'한글';
  Set<String> get titles=>{if(english)en,ko,title,en,item.nameCn}..remove('');
  String get storage=>english?'en.$cache':cache;
  bool closed=false;
  final ids=<String>{};
  void add(String id,_Hit h){
    if(closed||!ids.add(id))return;
    if(!movie){
      final mark=RegExp(r's(\d{1,2})[ ._-]*e(\d{1,4})(?!\d)',caseSensitive:false).firstMatch(h.name);
      if(mark!=null&&(int.parse(mark[1]!)!=season||int.parse(mark[2]!)!=episode))return;
      final ep=RegExp(r'(?:\bep?\s*|第)(\d{1,4})(?!\d)|(?<!\d)(\d{1,4})\s*[화話]',caseSensitive:false).firstMatch(h.name);
      if(ep!=null&&int.parse((ep[1]??ep[2])!)!=episode)return;
    }
    hits.add(h);
  }
  final hits=<_Hit>[];
  final notes=<String>[];
  final attempts=<String,Set<String>>{};
  void record(String site,String query){
    if(!closed)attempts.putIfAbsent(site,()=><String>{}).add(query);
  }
  String get report=>[
    '$label 자막 · $code · ${hits.length}건',
    for(final e in attempts.entries)'${e.key}\n${e.value.join(" · ")}',
    ...notes.toSet(),
  ].join('\n\n');
  final dio=Dio(BaseOptions(connectTimeout:const Duration(seconds:6),receiveTimeout:const Duration(seconds:12),followRedirects:false));
  late String title=item.name.trim().isEmpty?item.nameCn:item.name;
  late String ko=title;
  late int season=int.tryParse(RegExp(r'(?:第|season\s*)(\d+)',caseSensitive:false).firstMatch(title)?.group(1)??'')??1;
  bool movie=false;
  String? tmdb;
  String get cache=>'sub.${item.id}.$season.$episode';
  String get phrase=>english?'${en.isEmpty?title:en} ${movie?"":code} English subtitles':movie?'$title 한글자막':'$title ${episode}화 한글자막';
  String get code=>'S${season.toString().padLeft(2,"0")}E${episode.toString().padLeft(2,"0")}';
  bool match(String name){
    final t=Ko.normalize(name);
    return titles.map(Ko.normalize).any((q)=>q.length>=2&&t.contains(q))&&
      (movie||RegExp('(?:${code}|제?0*${episode}화|第0*${episode}話)(?![0-9])',caseSensitive:false).hasMatch(name));
  }
  Future<void> lookup()async{
    final meta=await Ko.metadata(item);
    if(meta['tmdb']!=null)en=await KoTitles.localized('${meta["kind"]}/${meta["tmdb"]}','en-US');
    tmdb=meta['tmdb'];
    ko=meta['title']??LocalKo.box?.get('tr.${LocalKo.hash("apple.."+item.nameCn)}')??title;
    movie=meta['kind']=='movie';
    if(!RegExp('[가-힣]').hasMatch(ko))ko=await Ko.translate(item.nameCn.isEmpty?title:item.nameCn);
    if(en.isEmpty&&RegExp('[a-zA-Z]').hasMatch(title))en=title;
    final variants=<String>{
      ...titles,
      for(final t in titles)t.replaceAll(RegExp(r'\s+'),''),
      for(final t in titles)t.replaceAll(RegExp(r'[^\w가-힣ぁ-ヿ一-龥]+'),' ').trim(),
    }..remove('');
    final queries=<String>[
      ...variants.take(8),
      if(!movie)'$ko ${episode}화',
      '${en.isEmpty?title:en} ${movie?"":code}'.trim(),
      if(!english)...['$ko 자막','$title 한글자막','${ko.replaceAll(" ","")}한글자막','$ko smi'],
      if(english)...['${en.isEmpty?title:en} subtitles','$title srt'],
    ].toSet().toList();
    int next=0;
    Future<void> worker()async{
      while(next<queries.length&&!closed){
        final q=queries[next++];
        try{await gom(q);}on DioException catch(e){
          if(!closed)notes.add('곰랩 · ${e.response?.statusCode??"연결 실패"}');
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds:300));
      }
    }
    await Future.wait([
      guard('곰랩',worker),guard('곰랩',worker),
      for(final e in {'subdl':subdl,'opensubtitles':opensubs,'subsource':subsource}.entries)
        if(Ko.keys[e.key]?.isNotEmpty==true)guard(e.key,()async{
          for(final q in {if(tmdb!=null&&e.key!='subsource') '',if(en.isNotEmpty)en,title,ko,item.nameCn}){
            if(q.trim().isEmpty&&(q.isNotEmpty||tmdb==null||e.key=='subsource'))continue;
            if(closed)break;
            final site={'subdl':'SubDL','opensubtitles':'OpenSubtitles','subsource':'SubSource'}[e.key];
            record(site!,q.isEmpty?'TMDB ID $tmdb':q);
            await e.value(Ko.keys[e.key]!,q);
            if(hits.any((hit)=>hit.site==site))break;
          }
        })
        else Future.sync((){notes.add('${e.key} 키 미등록');}),
    ]);
    closed=true;
    hits.sort((a,b)=>(b.exact?1:0)-(a.exact?1:0));
  }
  Future<void> guard(String site,Future<void> Function() fn)async{
    try{await fn().timeout(const Duration(seconds:22));}
    on DioException catch(e){notes.add('$site · ${e.response?.statusCode??"네트워크 오류"}');}
    catch(_){notes.add('$site · 응답 확인 실패');}
  }
  Future<Uint8List> bytes(String url,{Map<String,String>? headers})async{
    final uri=Uri.parse(url);
    if(uri.scheme!='https'||uri.userInfo.isNotEmpty||!['gomlab.com','subdl.com','opensubtitles.com','opensubtitles.org','subsource.net'].any((d)=>uri.host==d||uri.host.endsWith('.$d')))throw const FormatException();
    final r=await dio.get<ResponseBody>(url,options:Options(responseType:ResponseType.stream,headers:headers));
    final out=BytesBuilder(copy:false);
    await for(final part in r.data!.stream){
      if(out.length+part.length>8*1024*1024)throw const FormatException();
      out.add(part);
    }
    return out.takeBytes();
  }
  final gomIds=<String>{};
  Future<void> gom(String query)async{
    record('곰랩',query);
    final page=await dio.get<String>('https://www.gomlab.com/subtitle-search',
      queryParameters:{'preface':english?'eng':'kr','lang':english?'eng':'kr','keyword':query,'page':1},options:Options(responseType:ResponseType.plain));
    for(final a in html.parse(page.data).querySelectorAll('a[href*="subtitle-info"]')){
      final id=Uri.tryParse(a.attributes['href']??'')?.queryParameters['intseq'];
      final name=a.text.trim();
      final category=a.parent?.parent?.querySelector('.td-cate')?.text.trim();
      if(english?category!='English':category!='한국어')continue;
      if(id==null||int.tryParse(id)==null||!gomIds.add(id)||!titles.map(Ko.normalize).any((t)=>t.isNotEmpty&&Ko.normalize(name).contains(t)))continue;
      add('gom.$id',(site:'곰랩',name:name,exact:match(name),fetch:()=>bytes('https://www.gomlab.com/subtitle-download?intseq=$id')));
    }
  }
  Future<void> subdl(String key,String q)async{
    final r=await dio.get('https://api.subdl.com/api/v1/subtitles',queryParameters:{
      'api_key':key,'languages':lang.toUpperCase(),'type':movie?'movie':'tv',
      if(q.isEmpty)'tmdb_id':tmdb else 'film_name':q,
      if(!movie)'season_number':season,if(!movie)'episode_number':episode});
    for(final s in r.data['subtitles']??[]){
      final path=s['url'].toString();
      if(!path.startsWith('/subtitle/'))continue;
      final name=(s['release_name']??s['name']??path).toString();
      add('dl.$path',(site:'SubDL',name:name,exact:q.isEmpty&&(movie||match(name)||('$episode'=='${s["episode_from"]}'&&'$episode'=='${s["episode_end"]}')),fetch:()=>bytes('https://dl.subdl.com$path')));
    }
  }
  Future<void> opensubs(String key,String q)async{
    const base='https://api.opensubtitles.com/api/v1';
    final options=Options(headers:{'Api-Key':key,'User-Agent':'KazumiKR v2.5.1','Accept':'application/json'});
    final r=await dio.get('$base/subtitles',options:options,queryParameters:{
      'languages':lang,if(q.isNotEmpty)'query':q else if(movie)'tmdb_id':tmdb else 'parent_tmdb_id':tmdb,
      if(!movie)'season_number':season,if(!movie)'episode_number':episode});
    for(final s in r.data['data']??[]){
      final a=s['attributes'];
      for(final f in a['files']??[]){
        final name=(f['file_name']??a['release']??code).toString();
        add('os.${f["file_id"]}',(site:'OpenSubtitles',name:name,exact:q.isEmpty&&(movie||match(name)||('${a["feature_details"]?["episode_number"]}'=='$episode'&&'${a["feature_details"]?["season_number"]}'=='$season')),fetch:()async{
          final res=await dio.post('$base/download',data:{'file_id':f['file_id'],'sub_format':'srt'},options:options);
          return bytes(res.data['link']);
        }));
      }
    }
  }
  Future<void> subsource(String key,String q)async{
    const base='https://api.subsource.net/api/v1';
    final headers={'X-API-Key':key};
    final opt=Options(headers:headers);
    final r=await dio.get('$base/movies/search',options:opt,queryParameters:{'searchType':'text','q':q,if(!movie)'season':season});
    for(final m in (r.data['data'] as List).take(3)){
      if(tmdb!=null&&m['tmdbId']!=null&&m['tmdbId'].toString()!=tmdb)continue;
      final subs=await dio.get('$base/subtitles',options:opt,queryParameters:{'movieId':m['movieId'],'language':english?'english':'korean'});
      for(final s in subs.data['data']??[]){
        final name="${m['title']} · ${s['releaseInfo']} #${s['subtitleId']}";
        add('ss.${s["subtitleId"]}',(site:'SubSource',name:name,exact:match(name),fetch:()=>bytes('$base/subtitles/${s["subtitleId"]}/download',headers:headers)));
      }
    }
  }
  Future<String?> download(BuildContext context,_Hit hit)async{
    final data=await hit.fetch();
    if(!context.mounted)return null;
    if(data.length>4&&data[0]==80&&data[1]==75){
      final archive=ZipDecoder().decodeBytes(data);
      if(archive.files.length>300)throw const FormatException();
      final entries=archive.files.where((e)=>e.isFile&&e.size>0&&e.size<=5242880&&RegExp(r'\.(srt|vtt|ass|ssa|smi|sami)$',caseSensitive:false).hasMatch(e.name)&&!e.name.contains('__MACOSX')).toList();
      if(entries.isEmpty)throw const FormatException();
      final index=entries.length==1?0:await pick(context,'압축파일 안의 자막',[for(final f in entries)f.name],[]);
      if(index==null)return null;
      return decodeCaption(entries[index].content);
    }
    return decodeCaption(data);
  }
  Future<int?> pick(BuildContext context,String header,List<String> names,List<String> messages,{bool links=false})async{
    return showModalBottomSheet<int>(context:context,isScrollControlled:true,useSafeArea:true,builder:(ctx)=>SafeArea(child:ConstrainedBox(
      constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.78),child:ListView(shrinkWrap:true,children:[
        ListTile(title:Text(header),subtitle:Text('$phrase · $code')),
        if(names.isEmpty)const ListTile(title:Text('검색된 한국어·영어 자막이 없습니다')),
        for(int i=0;i<names.length;i++)ListTile(leading:const Icon(Icons.subtitles_outlined),title:Text(names[i]),onTap:()=>Navigator.pop(ctx,i)),
        if(messages.isNotEmpty)Padding(padding:const EdgeInsets.all(16),child:Text(messages.join(' · '))),
        if(links)...[
          if(!english)ListTile(title:const Text('맞는 파일이 없어요 · 영어 자막 검색'),onTap:()=>Navigator.pop(ctx,-5)),
          ListTile(title:const Text('씨네스트 자막 자료실에서 검색'),subtitle:const Text('브라우저에서 확인 후 자막 파일 열기'),onTap:()=>launchUrl(Uri.https('cineaste.co.kr','/bbs/board.php',{'bo_table':'psd_caption','sfl':'wr_subject','stx':ko}),mode:LaunchMode.externalApplication)),
          for(final site in ['cineaste.co.kr','gomlab.com','subdl.com','opensubtitles.org','subsource.net'])
            ListTile(title:Text('$site 웹 검색'),onTap:()=>launchUrl(Uri.https('www.google.com','/search',{'q':'site:$site $phrase'}),mode:LaunchMode.externalApplication)),
        ],
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기')),
      ]))));
  }
}
Future<String> decodeCaption(Uint8List data)async{
  if(data.length>5242880)throw const FormatException();
  String s;
  try{s=utf8.decode(data);}on FormatException{
    s=await Ko.bridge.invokeMethod<String>('decodeSubtitle',data)??'';
  }
  if(!RegExp(r'(-->|\[Events\]|<sync\s+start)',caseSensitive:false).hasMatch(s)||s.contains('\u0000'))throw const FormatException();
  if(RegExp(r'<sync\s+start',caseSensitive:false).hasMatch(s)){
    final points=RegExp(r'''<sync\s+start\s*=\s*["']?(\d+)[^>]*>''',caseSensitive:false).allMatches(s).toList();
    String stamp(int ms){
      String pad(int v)=>v.toString().padLeft(2,'0');
      return '${pad(ms~/3600000)}:${pad(ms~/60000%60)}:${pad(ms~/1000%60)},${(ms%1000).toString().padLeft(3,"0")}';
    }
    final out=StringBuffer();
    int n=0;
    for(var i=0;i<points.length;i++){
      final at=int.parse(points[i][1]!);
      final next=i+1<points.length?points[i+1]:null;
      final end=next==null?at+3500:int.parse(next[1]!);
      final line=html.parseFragment(s.substring(points[i].end,next?.start).replaceAll(RegExp(r'<br\s*/?>',caseSensitive:false),'\n')).text?.trim()??'';
      if(line.isNotEmpty&&end>at)out.writeln('${++n}\n${stamp(at)} --> ${stamp(end)}\n$line\n');
    }
    if(n==0)throw const FormatException();
    return out.toString();
  }
  return s;
}

Future<void> searchExternal(BuildContext context,Player p,BangumiItem item,int ep,{bool auto=false})async{
  final mode=modeOf(p);
  if(mode.searching || !context.mounted)return;
  var finder=_Finder(item,ep);
  final messenger=ScaffoldMessenger.maybeOf(context);
  void tell(String s){if(context.mounted)messenger?.showSnackBar(SnackBar(content:Text(s)));}
  String? current()=>p.state.playlist.medias.isEmpty?null:p.state.playlist.medias.first.uri;
  final initial=current();
  bool active()=>context.mounted&&initial==current()&&(!auto||!mode.manual);
  mode.searching=true;
  try{
    String? text=auto?LocalKo.box?.get(finder.cache):null;
    String name='저장한 한글 자막';
    if(auto){
      final original=LocalKo.box?.get('en.${finder.cache}');
      final preferred=LocalKo.box?.get('preferred.${finder.cache}');
      if(original!=null&&preferred!=null&&preferred.endsWith('.${LocalKo.hash(original)}')){
        text=LocalKo.box?.get('caption.$preferred')??text;
      }
    }
    if(text==null){
      if(!auto)tell('${ep}화 한글 자막 검색 중 · 사용 가능한 원제·한글명·영문명과 작품 ID 활용');
      await finder.lookup();
      if(!active())return;
      final koreanReport=finder.report;
      LocalKo.put('report.${finder.cache}',koreanReport);
      while(true){
      if(finder.hits.isEmpty&&!finder.english){
        final messages=finder.notes.toSet();
        finder=_Finder(item,ep,english:true);
        text=auto?LocalKo.box?.get(finder.storage):null;
        name='저장한 영어 자막';
        if(text==null){
          tell('한글 자막을 찾지 못해 영어 자막을 검색합니다.');
          await finder.lookup();
          if(!active())return;
          LocalKo.put('report.${finder.cache}','$koreanReport\n\n${finder.report}');
          finder.notes.addAll(messages.difference(finder.notes.toSet()));
        }
      }
      if(text==null){
      final list=finder.hits;
      if(auto&&list.isEmpty){tell('자동 검색 결과 없음 · 한국어 자막 메뉴에서 직접 검색하세요.');return;}
      final index=auto&&list.length==1&&list.first.exact?0:await finder.pick(context,'${finder.label} 자막 선택',[
        for(final hit in list)'${hit.site} · ${hit.name}${hit.exact?"":" (회차 확인)"}'
      ],finder.notes,links:true);
      if(index==null||!active())return;
      if(index==-5){
        finder.hits.clear();
        continue;
      }
      final hit=list[index];
      name=hit.site;
      tell('자막 받는 중 · $name');
      text=await finder.download(context,hit);
      }
      break;
      }
    }
    if(text==null||!active())return;
    if(finder.english||name!='저장한 한글 자막')LocalKo.put(finder.storage,text);
    if(!finder.english&&name!='저장한 한글 자막')await LocalKo.box?.delete('preferred.${finder.cache}');
    if(finder.english&&Ko.engine=='manual'){
      await _quickTranslate(context,p,finder,text,direct:true);
      return;
    }
    final english=finder.english;
    var live=english;
    if(english&&Ko.engine!='apple'){
      final translated=await translateFile(context,text,active,tell);
      if(!active()||translated==null)return;
      LocalKo.put('preferred.${finder.cache}','gpt.${LocalKo.hash(text)}');
      live=false;
      text=translated;
    }
    if(!active())return;
    await p.setSubtitleTrack(SubtitleTrack.data(text,title:name,language:live?'en':'ko'));
    if(!active())return;
    mode.manual=true;
    mode.value=live;
    tell(live?'$name · 영어 → 한국어 기기 번역 중 · 영어와 한국어 다운로드 필요':'$name · 한국어 자막 적용');
  }catch(_){tell('자막을 불러오지 못했습니다. 파일 형식, 키와 다운로드 한도를 확인하세요.');}
  finally{mode.searching=false;}
}
