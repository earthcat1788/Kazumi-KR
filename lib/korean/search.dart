part of 'subtitles.dart';

typedef _Hit=({String site,String name,bool exact,Future<Uint8List> Function() fetch});

class _Finder {
  final BangumiItem item;
  final int _localEpisode;
  int get episode => query.episode;
  int get season => query.season;
  final bool english;
  bool arabic=false;
  String? mobilePage;
  static const kurumiPage='https://subdl.com/s/info/pMllhTioKA/fx-fighter-kurumi-chan';
  bool get kurumi=>titles.map(Ko.normalize).any({'fx戦士くるみちゃん','fxfighterkurumichan','fxsenshikurumichan','fx전사쿠루미'}.contains);
  Future<void> loadPage(Uri page)async{
    mobilePage=page.toString();
    record('SubDL 웹',page.path);
    final result=mobileFiles(utf8.decode(await bytes(mobilePage!)),season,episode);
    final language={'ar':'아랍어','ko':'한국어','en':'영어'}[result.lang]!;
    for(final file in result.files){
      add('web.${file.label}',(site:'SubDL 웹 · $language',name:file.label,exact:false,fetch:()=>bytes(file.url)));
    }
    if(result.files.isEmpty)notes.add('SubDL 웹 · ${episode}화 개별 파일 없음');
  }
  Future<void> expandSearch()async{
    final key=Ko.keys['subdl']??'';
    await Future.wait([
      if(kurumi&&season==1)guard('SubDL 웹',()=>loadPage(Uri.parse(kurumiPage))),
      if(key.isNotEmpty)guard('SubDL 추가 검색',()async{
        final q=tmdb!=null?'':SubtitleQuery.base(en.isEmpty?title:en);
        await subdl(key,q,wide:true);
      }),
    ]);
  }
  _Finder(this.item,this._localEpisode,{this.english=false});
  String en='';
  String get lang=>english?'en':'ko';
  String get label=>english?'영어':'한글';
  Set<String> get names => {
    if(english) en, ko, title, en, SubtitleQuery.clean(item.nameCn),
    ...?TitleService.pack.aliases[item.id]?.map(SubtitleQuery.clean),
  }..remove('');
  Set<String> get titles => {
    ...names, if(!movie) ...names.map(SubtitleQuery.base),
  }..remove('');
  String get storage=>english?'en.$cache':cache;
  bool closed=false;
  final ids=<String>{};
  void add(String id,_Hit h){
    if(closed||ids.contains(id))return;
    if(!movie&&!h.site.startsWith('SubDL')){
      final sn=seasonOf(h.name),ep=episodeOf(h.name);
      if((sn!=null&&sn!=season)||(ep!=null&&ep!=episode))return;
    }
    ids.add(id);
    hits.add(h);
  }
  final hits=<_Hit>[];
  final notes=<String>[];
  final attempts=<String,Set<String>>{};
  void record(String site,String query){
    if(!closed)attempts.putIfAbsent(site,()=><String>{}).add(query);
  }
  String get report=>[
    '$label 자막 · $searchTitle${movie ? "" : " · $code"} · ${hits.length}건',
    for(final e in attempts.entries)'${e.key}\n${e.value.join(" · ")}',
    ...notes.toSet(),
  ].join('\n\n');
  final dio=Dio(BaseOptions(connectTimeout:const Duration(seconds:6),receiveTimeout:const Duration(seconds:12),followRedirects:false));
  late final String rawTitle=item.name.trim().isEmpty?item.nameCn:item.name;
  late final String title=SubtitleQuery.clean(rawTitle);
  late SubtitleQuery query=makeQuery(TitleService.saved(item.id)??title);
  SubtitleQuery makeQuery(String localized) => SubtitleQuery(
    selected:_localEpisode,
    localized:localized,
    originals:[title, TitleService.links[item.id]?.original??'',item.nameCn],
    mappedSeason:TitleService.season(item.id),
    firstEpisode:TitleService.firstEpisode(item.id),
    movie:movie,
  );
  late bool movie=TitleService.links[item.id]?.kind=='movie';
  String? tmdb;
  late final int _storageSeason=storedSeasonOf(rawTitle);
  String get cache=>'sub.${item.id}.$_storageSeason.$_localEpisode';
  // Preserve files for export, but don't auto-load a previously ambiguous match.
  String get checkedKey => TitleService.season(item.id)!=null&&season!=TitleService.season(item.id)
      ? 'checked.$code.$cache' : 'checked.$cache';
  String get ko=>query.korean;
  String get code=>query.code;
  String get searchTitle=>query.display;
  String get phrase=>english
      ? '${en.isEmpty?title:en} ${movie?"":code} English subtitles'
      : '$searchTitle 한글자막';
  bool match(String name){
    final t=Ko.normalize(name);
    return query.matchesEpisode(name) &&
        titles.map(Ko.normalize).any((q)=>q.length>=2&&t.contains(q));
  }
  Future<void> lookup()async{
    final meta=await Ko.metadata(item);
    tmdb=meta['tmdb'];
    if(tmdb!=null)en=SubtitleQuery.clean(await KoTitles.localized('${meta["kind"]}/$tmdb','en-US'));
    movie=meta['kind']=='movie'||TitleService.links[item.id]?.kind=='movie';
    query=makeQuery(meta['title']??TitleService.saved(item.id)??title);
    if(en.isEmpty&&RegExp('[a-zA-Z]').hasMatch(title))en=title;
    final queries=query.keywords(english:english,original:title,en:en,alternatives:names);
    final apiNames=query.apiNames([en,title,ko,item.nameCn]);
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
          for(final q in {if(tmdb!=null&&e.key!='subsource') '',...apiNames}){
            if(closed)break;
            final site={'subdl':'SubDL','opensubtitles':'OpenSubtitles','subsource':'SubSource'}[e.key];
            record(site!,q.isEmpty?'TMDB ID $tmdb':q);
            await e.value(Ko.keys[e.key]!,q);
            if(e.key!='subdl'&&hits.any((hit)=>hit.site==site&&hit.exact))break;
          }
        })
        else Future.sync((){notes.add('${e.key} 키 미등록');}),
    ]);
    if(english&&!movie&&(kurumi||!hits.any((h)=>h.exact)))await expandSearch();
    closed=true;
    hits.sort((a,b)=>(b.exact?1:0)-(a.exact?1:0));
  }
  Future<void> guard(String site,Future<void> Function() fn)async{
    try{await fn().timeout(const Duration(seconds:22));}
    on DioException catch(e){
      final status=e.response?.statusCode;
      notes.add('$site · ${status==401?'인증 실패(401) · API 키 확인':status==403?'접근 거부(403) · API 권한 확인':status==429?'요청 한도 초과':status??"네트워크 오류"}');
    }
    catch(_){notes.add('$site · 응답 확인 실패');}
  }
  Future<Uint8List> bytes(String url,{Map<String,String>? headers})async{
    final uri=Uri.parse(url);
    if(uri.scheme!='https'||uri.userInfo.isNotEmpty||!['gomlab.com','subdl.com','opensubtitles.com','opensubtitles.org','subsource.net'].any((d)=>uri.host==d||uri.host.endsWith('.$d')))throw const FormatException();
    var next=uri;
    late Response<ResponseBody> r;
    for(int i=0;;i++){
      try{
        r=await dio.getUri<ResponseBody>(next,options:Options(responseType:ResponseType.stream,headers:headers));
        break;
      }on DioException catch(e){
        final dest=e.response?.headers.value('location');
        if(i>=3||dest==null||![301,302,307,308].contains(e.response?.statusCode))rethrow;
        next=next.resolve(dest);
        if(next.scheme!='https'||next.userInfo.isNotEmpty||next.port!=443||
          (headers!=null&&next.host!=uri.host)||
          !['gomlab.com','subdl.com','opensubtitles.com','opensubtitles.org','subsource.net'].any((d)=>next.host==d||next.host.endsWith('.$d')))rethrow;
      }
    }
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
  Future<void> subdl(String key,String q,{bool wide=false})async{
    final primary=q.isEmpty||tmdb==null&&q==SubtitleQuery.base(en.isEmpty?title:en);
    for(final bySeason in [if(!wide)false,if(primary&&!movie||wide)true]){
      for(int page=1;page<=3&&!closed;page++){
        final before=ids.length;
        record(wide?'SubDL 전체 시즌 · EN/AR':'SubDL','${q.isEmpty?"TMDB $tmdb":q} · ${movie?"영화":bySeason?"시즌 $season":code} · $page쪽');
        final r=await dio.get('https://api.subdl.com/api/v1/subtitles',queryParameters:{
          'api_key':key,'languages':wide?'EN,AR':lang.toUpperCase(),'type':movie?'movie':'tv',
          'unpack':1,'releases':1,'subs_per_page':30,'page':page,
          if(q.isEmpty)'tmdb_id':tmdb else 'film_name':q,
          if(!movie&&!wide)'season_number':season,if(!movie&&!bySeason)'episode_number':episode});
        final data=r.data;
        if(data is! Map||data['status']==false||data['subtitles'] is! List){
          notes.add('SubDL · 검색 응답 오류');
          break;
        }
        final works=data['results'];
        final work=works is List&&works.isNotEmpty&&works.first is Map?works.first as Map:null;
        final returned=work?['tmdb_id']?.toString();
        if(tmdb!=null&&returned!=null&&returned!='0'&&returned!=tmdb)break;
        final verified=q.isEmpty||tmdb!=null&&returned==tmdb;
        if(!verified&&work!=null){
          final names=[work['name'],work['original_name'],work['title']].whereType<String>().map(Ko.normalize);
          if(names.isNotEmpty&&!titles.map(Ko.normalize).any(names.contains))break;
        }
        final rows=data['subtitles'] as List;
        for(final row in rows.whereType<Map>()){
          for(final language in wide?['en','ar']:[lang]){
            for(final file in subFiles(row,season,episode,language,movie:movie,requireLanguage:wide)){
              final exact=file.exact&&(verified||match(file.name))&&!wide;
              final name=file.exact&&!movie?'$code · ${file.name}':file.name;
              add('dl.${file.path.split("?").first}',(site:language=='ar'?'SubDL · 아랍어':'SubDL',name:name,exact:exact,fetch:()=>bytes('https://dl.subdl.com${file.path}')));
            }
          }
        }
        record('SubDL 응답','${rows.length}묶음 · 누적 후보 ${hits.where((h)=>h.site.startsWith("SubDL")).length}개');
        if(rows.length<30||page>1&&ids.length==before)break;
      }
    }
  }
  // Follow only HTTPS redirects within OpenSubtitles API hosts.
  Future<Response<dynamic>> openRequest(String url,Options options,{Map<String,dynamic>? query,Map<String,dynamic>? body})async{
    var uri=Uri.parse(url);
    if(query!=null)uri=uri.replace(queryParameters:query.map((k,v)=>MapEntry(k,v.toString())));
    for(int i=0;i<4;i++){
      if(uri.scheme!='https'||uri.userInfo.isNotEmpty||uri.port!=443||
        !RegExp(r'^(?:[a-z0-9-]+\.)*opensubtitles\.com$').hasMatch(uri.host))throw const FormatException();
      try{
        return body==null?await dio.getUri(uri,options:options):await dio.postUri(uri,data:body,options:options);
      }on DioException catch(e){
        final dest=e.response?.headers.value('location');
        if(dest==null||![301,302,307,308].contains(e.response?.statusCode))rethrow;
        final next=uri.resolve(dest);
        uri=next.hasQuery?next:next.replace(queryParameters:uri.queryParameters);
      }
    }
    throw const FormatException();
  }
  Future<void> opensubs(String key,String q)async{
    const base='https://api.opensubtitles.com/api/v1';
    final options=Options(headers:{'Api-Key':key,'User-Agent':'KazumiKR v2.5.2','Accept':'application/json'});
    final r=await openRequest('$base/subtitles',options,query:{
      'languages':lang,if(q.isNotEmpty)'query':q else if(movie)'tmdb_id':tmdb else 'parent_tmdb_id':tmdb,
      if(!movie)'season_number':season,if(!movie)'episode_number':episode});
    for(final s in r.data['data']??[]){
      final a=s['attributes'];
      final features=a['feature_details'];
      if(!movie&&features is Map){
        final ep=int.tryParse('${features["episode_number"]}');
        final sn=int.tryParse('${features["season_number"]}');
        if(ep!=null&&ep!=episode||sn!=null&&sn!=0&&sn!=season)continue;
      }
      for(final f in a['files']??[]){
        final name=(f['file_name']??a['release']??code).toString();
        add('os.${f["file_id"]}',(site:'OpenSubtitles',name:name,exact:q.isEmpty&&(movie||match(name)||('${a["feature_details"]?["episode_number"]}'=='$episode'&&'${a["feature_details"]?["season_number"]}'=='$season')),fetch:()async{
          final res=await openRequest('$base/download',options,body:{'file_id':f['file_id'],'sub_format':'srt'});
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
      if(!movie){
        entries.removeWhere((f){
          final name=f.name.split('/').last;
          final ep=episodeOf(name),sn=seasonOf(f.name);
          return (ep!=null&&ep!=episode)||(sn!=null&&sn!=0&&sn!=season);
        });
        if(entries.any((f)=>episodeOf(f.name.split('/').last)==episode)){
          entries.removeWhere((f)=>episodeOf(f.name.split('/').last)!=episode);
        }
      }
      if(entries.isEmpty)throw const FormatException('일치하는 자막 파일 없음');
      final index=entries.length==1&&(movie||episodeOf(entries.first.name.split('/').last)==episode||hit.exact)?0:await pick(context,'압축파일 안의 자막',[for(final f in entries)f.name],[]);
      if(index==null)return null;
      return decodeCaption(entries[index].content);
    }
    return decodeCaption(data);
  }
  Future<int?> pick(BuildContext context,String header,List<String> names,List<String> messages,{bool links=false})async{
    return showModalBottomSheet<int>(context:context,isScrollControlled:true,useSafeArea:true,builder:(ctx)=>SafeArea(child:ConstrainedBox(
      constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.78),child:ListView(shrinkWrap:true,children:[
        ListTile(title:Text(header),subtitle:Text('$phrase · $code')),
        if(names.isEmpty)const ListTile(title:Text('이 회차와 일치하는 자막을 찾지 못했습니다')),
        for(int i=0;i<names.length;i++)ListTile(leading:const Icon(Icons.subtitles_outlined),title:Text(names[i]),onTap:()=>Navigator.pop(ctx,i)),
        if(messages.isNotEmpty)Padding(padding:const EdgeInsets.all(16),child:Text(messages.join(' · '))),
        if(links)...[
          if(mobilePage!=null)ListTile(title:const Text('SubDL 원본 페이지 열기'),onTap:()=>launchUrl(Uri.parse(mobilePage!),mode:LaunchMode.externalApplication)),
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
    // Older versions associated files with list offsets. Retain old exports,
    // but require a fresh selection before autoplaying those captions.
    final trusted=LocalKo.box?.get(finder.checkedKey);
    String? text=auto&&trusted=='ko'?LocalKo.box?.get(finder.cache):null;
    String name='저장한 한글 자막';
    if(auto&&(trusted!=null||finder.checkedKey=='checked.${finder.cache}')){
      final original=LocalKo.box?.get('en.${finder.cache}');
      final arabic=LocalKo.box?.get('ar.${finder.cache}');
      final preferred=LocalKo.box?.get('preferred.${finder.cache}');
      if(preferred!=null&&[original,arabic].whereType<String>().any((body)=>preferred.endsWith('.${LocalKo.hash(body)}'))){
        text=LocalKo.box?.get('caption.$preferred')??text;
      }
    }
    if(text==null&&auto&&trusted=='ar'){
      final body=LocalKo.box?.get('ar.${finder.cache}');
      if(body!=null){await _otherCaption(context,p,finder,body,'ar',active,tell);return;}
    }
    if(text==null){
      if(!auto)tell('${finder.searchTitle} · 한글 자막 검색 중');
      await finder.lookup();
      if(!active())return;
      final koreanReport=finder.report;
      LocalKo.put('report.${finder.cache}',koreanReport);
      while(true){
      if(finder.hits.isEmpty&&!finder.english){
        final messages=finder.notes.toSet();
        finder=_Finder(item,ep,english:true);
        text=auto&&trusted=='en'?LocalKo.box?.get(finder.storage):null;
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
      final index=auto&&list.length==1&&list.first.exact?0:await finder.pick(context,list.any((h)=>h.site.endsWith('아랍어'))?'외국어 자막 선택':'${finder.label} 자막 선택',[
        for(final hit in list)'${hit.site} · ${hit.name}${hit.exact?"":" (회차 확인)"}'
      ],finder.notes,links:true);
      if(index==null||!active())return;
      if(index==-5){
        finder.hits.clear();
        continue;
      }
      final hit=list[index];
      name=hit.site;
      finder.arabic=name.endsWith('아랍어');
      tell('자막 받는 중 · $name');
      text=await finder.download(context,hit);
      }
      break;
      }
    }
    if(text==null||!active())return;
    if(finder.arabic){
      await _otherCaption(context,p,finder,text,'ar',active,tell);
      return;
    }
    if(finder.english||name!='저장한 한글 자막'){
      LocalKo.put(finder.storage,text);
      LocalKo.put(finder.checkedKey,finder.lang);
    }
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
  }on FormatException catch(e){
    tell(e.message.isNotEmpty?e.message:'자막 형식이나 회차가 일치하지 않습니다.');
  }catch(_){tell('자막을 불러오지 못했습니다. 파일 형식, 키와 다운로드 한도를 확인하세요.');}
  finally{mode.searching=false;}
}
