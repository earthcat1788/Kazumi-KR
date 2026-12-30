part of 'subtitles.dart';

typedef _Hit=({String site,String name,String language,bool exact,Future<Uint8List> Function() fetch});

// Share only request state across the ordered passes of one player search.
class _SearchSession {
  final seen=<String>{};
  final unavailable=<String>{};
  final movies=<String,List<dynamic>>{};
  final bool Function() active;
  _SearchSession(this.active);
}

class _Finder {
  final BangumiItem item;
  final int _localEpisode;
  int get episode => query.episode;
  int get season => query.season;
  final SubtitleStage stage;
  final _SearchSession session;
  String? mobilePage;
  static const kurumiPage='https://subdl.com/s/info/pMllhTioKA/fx-fighter-kurumi-chan';
  bool get kurumi=>titles.map(Ko.normalize).any({'fx戦士くるみちゃん','fxfighterkurumichan','fxsenshikurumichan','fx전사쿠루미'}.contains);
  Future<void> loadPage(Uri page)async{
    mobilePage=page.toString();
    record('SubDL 웹',page.path);
    final result=mobileFiles(utf8.decode(await bytes(mobilePage!)),season,episode);
    for(final file in result.files){
      add('web.${file.label}',(site:'SubDL 웹',language:result.lang,name:file.label,exact:false,fetch:()=>bytes(file.url)));
    }
    if(result.files.isEmpty)notes.add('SubDL 웹 · ${episode}화 개별 파일 없음');
  }
  _Finder(this.item,this._localEpisode,{this.stage=SubtitleStage.korean,_SearchSession? session})
      : session=session??_SearchSession(()=>true);
  String en='';
  String get label=>stage.label;
  Set<String> get names => {
    if(stage==SubtitleStage.english) en, ko, title, en, SubtitleQuery.clean(item.nameCn),
    ...?TitleService.pack.aliases[item.id]?.map(SubtitleQuery.clean),
  }..remove('');
  Set<String> get titles => {
    ...names, if(!movie) ...names.map(SubtitleQuery.base),
  }..remove('');
  bool _finished=false;
  bool get closed=>_finished||!session.active();
  final ids=<String>{};
  void add(String id,_Hit h){
    if(closed||session.seen.contains(id))return;
    if(!movie&&!h.site.startsWith('SubDL')){
      final sn=seasonOf(h.name),ep=episodeOf(h.name);
      if((sn!=null&&sn!=season)||(ep!=null&&ep!=episode))return;
    }
    session.seen.add(id);
    ids.add(id);
    hits.add(h.language=='mul' ? (site:h.site,language:h.language,name:h.name,exact:false,fetch:h.fetch) : h);
  }
  final hits=<_Hit>[];
  final notes=<String>[];
  final attempts=<String,Set<String>>{};
  void record(String site,String query){
    if(!closed)attempts.putIfAbsent(site,()=><String>{}).add(query);
  }
  String get report=>[
    '$label 자막 · $searchTitle${movie ? "" : " · $code"} · ${hits.length}건',
    if(hits.isNotEmpty)hits.map((h)=>subtitleLabel(h.language)).toSet().join(' · '),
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
  String get phrase=>switch(stage){
    SubtitleStage.korean=>'$searchTitle 한글자막',
    SubtitleStage.english=>'${en.isEmpty?title:en} ${movie?"":code} English subtitles',
    SubtitleStage.japanese=>'$title ${movie?"":"第${episode}話 "}日本語字幕',
    SubtitleStage.all=>'${en.isEmpty?title:en} ${movie?"":code} subtitles',
  };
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
    final queries=query.keywords(stage:stage,original:title,en:en,alternatives:names);
    final apiNames=query.apiNames([if(stage==SubtitleStage.japanese)title,en,title,ko,item.nameCn]);
    if(closed)return;
    int next=0;
    Future<void> worker()async{
      while(next<queries.length&&!closed&&!session.unavailable.contains('곰랩')){
        final q=queries[next++];
        try{await gom(q);}on DioException catch(e){
          if({401,403,429}.contains(e.response?.statusCode))session.unavailable.add('곰랩');
          if(!closed)notes.add('곰랩 · ${e.response?.statusCode??"연결 실패"}');
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds:300));
      }
    }
    await Future.wait([
      guard('곰랩',worker),guard('곰랩',worker),
      if(stage==SubtitleStage.all&&!movie&&kurumi&&season==1)
        guard('SubDL 웹',()=>loadPage(Uri.parse(kurumiPage))),
      for(final e in {'subdl':subdl,'opensubtitles':opensubs,'subsource':subsource}.entries)
        if(Ko.keys[e.key]?.isNotEmpty==true)guard(e.key,()async{
          for(final q in {if(tmdb!=null&&e.key!='subsource') '',...apiNames}){
            if(closed)break;
            final site={'subdl':'SubDL','opensubtitles':'OpenSubtitles','subsource':'SubSource'}[e.key];
            record(site!,q.isEmpty?'TMDB ID $tmdb':q);
            await e.value(Ko.keys[e.key]!,q);
            if(stage!=SubtitleStage.all&&hits.any((hit)=>hit.site==site&&hit.exact))break;
          }
          if(e.key=='subdl'&&stage==SubtitleStage.all&&!movie&&!closed&&!hits.any((h)=>h.site=='SubDL'&&h.exact)){
            final q=tmdb!=null?'':SubtitleQuery.base(en.isEmpty?title:en);
            if(q.isNotEmpty||tmdb!=null)await subdl(Ko.keys[e.key]!,q,wide:true);
          }
        })
        else Future.sync((){notes.add('${e.key} 키 미등록');}),
    ]);
    _finished=true;
    hits.sort((a,b)=>(b.exact?1:0)-(a.exact?1:0));
  }
  Future<void> guard(String site,Future<void> Function() fn)async{
    if(closed||session.unavailable.contains(site))return;
    try{await fn().timeout(const Duration(seconds:22));}
    on DioException catch(e){
      final status=e.response?.statusCode;
      if({401,403,429}.contains(status))session.unavailable.add(site);
      notes.add('$site · ${status==401?'인증 실패(401) · API 키 확인':status==403?'접근 거부(403) · API 권한 확인':status==429?'요청 한도 초과':status??"네트워크 오류"}');
    }
    on TimeoutException {notes.add('$site · 검색 시간 초과 · 받은 결과만 표시');}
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
      queryParameters:{'preface':stage.gom,'lang':stage.gom,'keyword':query,'page':1},options:Options(responseType:ResponseType.plain));
    for(final a in html.parse(page.data).querySelectorAll('a[href*="subtitle-info"]')){
      final id=Uri.tryParse(a.attributes['href']??'')?.queryParameters['intseq'];
      final name=a.text.trim();
      final category=a.parent?.parent?.querySelector('.td-cate')?.text.trim();
      final language=subtitleLanguage(category);
      if(!stage.accepts(language))continue;
      if(id==null||int.tryParse(id)==null||!gomIds.add(id)||!titles.map(Ko.normalize).any((t)=>t.isNotEmpty&&Ko.normalize(name).contains(t)))continue;
      add('gom.$id',(site:'곰랩',language:language,name:name,exact:language!='und'&&match(name),fetch:()=>bytes('https://www.gomlab.com/subtitle-download?intseq=$id')));
    }
  }
  Future<void> subdl(String key,String q,{bool wide=false})async{
    final primary=q.isEmpty||tmdb==null&&q==SubtitleQuery.base(en.isEmpty?title:en);
    for(final bySeason in [if(!wide)false,if(primary&&!movie||wide)true]){
      for(int page=1;page<=3&&!closed;page++){
        final before=ids.length;
        record(wide?'SubDL 전체 시즌':'SubDL','${q.isEmpty?"TMDB $tmdb":q} · ${movie?"영화":bySeason?"시즌 $season":code} · $page쪽');
        final r=await dio.get('https://api.subdl.com/api/v1/subtitles',queryParameters:{
          'api_key':key,...stage.subdlFilter,'type':movie?'movie':'tv',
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
          for(final file in subFiles(row,season,episode,stage.code,movie:movie)){
            final exact=file.exact&&(verified||match(file.name))&&!wide;
            final name=file.exact&&!movie?'$code · ${file.name}':file.name;
            add('dl.${file.path.split("?").first}',(site:'SubDL',language:file.language,
              name:name,exact:exact,fetch:()=>bytes('https://dl.subdl.com${file.path}')));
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
    for(int page=1;!closed;page++){
      final r=await openRequest('$base/subtitles',options,query:{
        ...stage.openFilter,if(page>1)'page':page,if(q.isNotEmpty)'query':q else if(movie)'tmdb_id':tmdb else 'parent_tmdb_id':tmdb,
        if(!movie)'season_number':season,if(!movie)'episode_number':episode});
      for(final s in r.data['data']??[]){
        final a=s['attributes'];
        final language=stage.resolve(a['language']);
        if(!stage.accepts(language))continue;
        final features=a['feature_details'];
        if(!movie&&features is Map){
          final ep=int.tryParse('${features["episode_number"]}');
          final sn=int.tryParse('${features["season_number"]}');
          if(ep!=null&&ep!=episode||sn!=null&&sn!=0&&sn!=season)continue;
        }
        for(final f in a['files']??[]){
          final name=(f['file_name']??a['release']??code).toString();
          add('os.${f["file_id"]}',(site:'OpenSubtitles',language:language,name:name,exact:language!='und'&&q.isEmpty&&(movie||match(name)||('${a["feature_details"]?["episode_number"]}'=='$episode'&&'${a["feature_details"]?["season_number"]}'=='$season')),fetch:()async{
            final res=await openRequest('$base/download',options,body:{'file_id':f['file_id'],'sub_format':'srt'});
            return bytes(res.data['link']);
          }));
        }
      }
      if(stage!=SubtitleStage.all||page>=(int.tryParse('${r.data["total_pages"]}')??1)||page>=5)break;
    }
  }
  final _sourceIds=<String>{};
  Future<void> subsource(String key,String q)async{
    const base='https://api.subsource.net/api/v1';
    final headers={'X-API-Key':key};
    final opt=Options(headers:headers);
    final works=session.movies[q]??=List<dynamic>.from((await dio.get('$base/movies/search',
      options:opt,queryParameters:{'searchType':'text','q':q,if(!movie)'season':season})).data['data'] as List);
    for(final m in works.take(3)){
      if(closed)return;
      if(tmdb!=null&&m['tmdbId']!=null&&m['tmdbId'].toString()!=tmdb)continue;
      if(m['movieId']==null||!_sourceIds.add('${m["movieId"]}'))continue;
      for(int page=1;!closed;page++){
        final subs=await dio.get('$base/subtitles',options:opt,queryParameters:{
          'movieId':m['movieId'],...stage.sourceFilter,if(page>1)'page':page});
        for(final s in subs.data['data']??[]){
          final language=stage.resolve(s['language']??s['lang']);
          if(!stage.accepts(language))continue;
          final name="${m['title']} · ${s['releaseInfo']} #${s['subtitleId']}";
          add('ss.${s["subtitleId"]}',(site:'SubSource',language:language,name:name,
            exact:language!='und'&&match(name),fetch:()=>bytes('$base/subtitles/${s["subtitleId"]}/download',headers:headers)));
        }
        final total=subs.data['pagination']?['totalPages']??subs.data['totalPages'];
        if(stage!=SubtitleStage.all||page>=(int.tryParse('$total')??1)||page>=5)break;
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
          if(stage.next!=null)ListTile(leading:const Icon(Icons.travel_explore),title:Text('${stage.next!.label} 자막 검색'),
            subtitle:const Text('맞는 파일이 없으면 다음 언어로 계속 검색합니다.'),onTap:()=>Navigator.pop(ctx,-5)),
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
  final messenger=ScaffoldMessenger.maybeOf(context);
  void tell(String s){
    if(context.mounted)messenger?..hideCurrentSnackBar()..showSnackBar(SnackBar(content:Text(s)));
  }
  String? current()=>p.state.playlist.medias.isEmpty?null:p.state.playlist.medias.first.uri;
  final initial=current();
  bool active()=>context.mounted&&initial==current()&&(!auto||!mode.manual);
  final session=_SearchSession(active);
  final initialFinder=_Finder(item,ep,session:session);
  final cache=initialFinder.cache;
  final reports=<String>[];
  final messages=<String>{};
  final pending=<_Hit>[];
  mode.searching=true;
  try{
    final trusted=auto?LocalKo.box?.get(initialFinder.checkedKey):null;
    // Already applied Korean captions, including a user-selected translation,
    // are restored locally. A foreign original waits for its own search pass.
    if(auto){
      String? saved=trusted=='ko'?LocalKo.box?.get(cache):null;
      final preferred=LocalKo.box?.get('preferred.$cache');
      if(preferred!=null&&(trusted!=null||initialFinder.checkedKey=='checked.$cache')&&
          _foreignCaptions(initialFinder).values.any((body)=>preferred.endsWith('.${LocalKo.hash(body)}'))){
        saved=LocalKo.box?.get('caption.$preferred')??saved;
      }
      if(saved!=null){
        await p.setSubtitleTrack(SubtitleTrack.data(saved,title:'저장한 한국어 자막',language:'ko'));
        if(active()){
          mode.manual=true;
          mode.value=false;
        }
        return;
      }
    }

    for(final stage in SubtitleStage.values){
      if(!active())return;
      final finder=stage==SubtitleStage.korean?initialFinder:_Finder(item,ep,stage:stage,session:session);
      if(trusted!=null&&trusted!='ko'&&stage.accepts(trusted)){
        final body=LocalKo.box?.get(subtitleStorage(cache,trusted));
        if(body!=null){
          await _otherCaption(context,p,finder,body,trusted,active,tell,site:'저장한 자막');
          return;
        }
      }
      if(!auto||stage!=SubtitleStage.korean){
        tell('${finder.searchTitle} · ${stage.label} 자막 검색 중 (${stage.index+1}/${SubtitleStage.values.length})');
      }
      await finder.lookup();
      if(!active())return;
      reports.add(finder.report);
      messages.addAll(finder.notes);
      LocalKo.put('report.$cache',reports.join('\n\n'));
      // An unverified pack should not stop the search for this episode.
      if(stage.continueSearch(hasExactMatch:finder.hits.any((h)=>h.exact))){
        pending.addAll(finder.hits);
        continue;
      }
      final list=[...finder.hits,...pending];
      if(auto&&list.isEmpty){
        tell('전체 언어에서 일치하는 자막을 찾지 못했습니다. 한국어 자막 메뉴에서 검색 내역을 확인하세요.');
        return;
      }
      final index=auto&&list.length==1&&list.first.exact?0:await finder.pick(
        context,pending.isEmpty?'${stage.label} 자막 선택':'외부 자막 선택',[
          for(final hit in list)'${subtitleLabel(hit.language)} · ${hit.site} · ${hit.name}${hit.exact?"":" (확인 필요)"}'
        ],messages.toList(),links:true);
      if(index==null||!active())return;
      if(index==-5){
        pending.clear();
        continue;
      }
      final hit=list[index];
      tell('${subtitleLabel(hit.language)} 자막 받는 중 · ${hit.site}');
      final text=await finder.download(context,hit);
      if(text==null||!active())return;
      await _otherCaption(context,p,finder,text,hit.language,active,tell,site:hit.site);
      return;
    }
  }on FormatException catch(e){
    tell(e.message.isNotEmpty?e.message:'자막 형식이나 회차가 일치하지 않습니다.');
  }catch(_){tell('자막을 불러오지 못했습니다. 파일 형식, 키와 다운로드 한도를 확인하세요.');}
  finally{mode.searching=false;}
}
