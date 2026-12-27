part of 'subtitles.dart';

Future<void> _otherCaption(BuildContext context,Player p,_Finder finder,String body,String language,
    bool Function() active,void Function(String) tell)async{
  if(!active())return;
  final mode=modeOf(p);
  final label=const {'ar':'아랍어','en':'영어','ko':'한국어'}[language]!;
  final keyHash=LocalKo.hash(body);
  final foreign=language!='ko';
  LocalKo.put(foreign?'$language.${finder.cache}':finder.cache,body);
  LocalKo.put('checked.${finder.cache}',language);
  await LocalKo.box?.delete('preferred.${finder.cache}');
  if(!active())return;
  if(foreign&&Ko.engine=='manual'){
    await _quickTranslate(context,p,finder,body,direct:true);
    return;
  }
  var text=body;
  var live=foreign;
  if(foreign&&Ko.engine=='gpt'){
    final translated=await translateFile(context,body,active,tell);
    if(translated==null||!active())return;
    text=translated;
    LocalKo.put('preferred.${finder.cache}','gpt.$keyHash');
    live=false;
  }
  await p.setSubtitleTrack(SubtitleTrack.data(text,title:'SubDL · $label',language:live?language:'ko'));
  if(!active())return;
  mode.manual=true;
  mode.value=live;
  tell(live?'$label → 한국어 · 설정에서 $label 번역 언어를 준비하세요.':'한국어 자막 적용');
}

Future<void> _openPage(BuildContext context,Player p,_Finder finder)async{
  final mode=modeOf(p);
  final messenger=ScaffoldMessenger.maybeOf(context);
  void tell(String message){
    if(context.mounted)messenger?..hideCurrentSnackBar()..showSnackBar(SnackBar(content:Text(message)));
  }
  if(mode.searching){tell('기존 검색이 끝나면 다시 시도하세요.');return;}
  String? current()=>p.state.playlist.medias.isEmpty?null:p.state.playlist.medias.first.uri;
  final initial=current();
  bool active()=>context.mounted&&current()==initial;
  mode.searching=true;
  try{
    final data=(await Clipboard.getData(Clipboard.kTextPlain))?.text;
    final uri=subdlPage(data??'');
    if(uri==null){tell('SubDL 자막 상세 주소를 복사하세요. https://subdl.com/s/info/…');return;}
    tell('SubDL 페이지에서 ${finder.episode}화 확인 중…');
    await finder.loadPage(uri);
    if(!active())return;
    final index=await finder.pick(context,'SubDL · ${finder.episode}화 확인',[
      for(final h in finder.hits)'${h.site} · ${h.name}'
    ],finder.notes);
    if(index==null||!active())return;
    final hit=finder.hits[index];
    final text=await finder.download(context,hit);
    if(text==null||!active())return;
    final lang=hit.site.endsWith('아랍어')?'ar':hit.site.endsWith('영어')?'en':'ko';
    await _otherCaption(context,p,finder,text,lang,active,tell);
  }on FormatException catch(e){tell(e.message.isEmpty?'자막 형식을 확인하세요.':e.message);}
  catch(_){tell('SubDL 페이지나 파일을 열 수 없습니다. 원본 페이지에서 다시 확인하세요.');}
  finally{mode.searching=false;}
}
