import 'sync_preview.dart';
import 'subdl_page.dart';
import 'subtitle_store.dart';
import 'episode_match.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:media_kit/media_kit.dart';
import 'ko.dart';
import 'dart:typed_data';
import 'package:kazumi/modules/bangumi/bangumi_item.dart';
import 'package:html/parser.dart' as html;
import 'package:dio/dio.dart';
import 'package:archive/archive.dart' show ZipDecoder;
import 'package:url_launcher/url_launcher.dart';
part 'search.dart';
part 'mobile_import.dart';
part 'export.dart';
part 'sync.dart';
part 'imported.dart';
part 'quick_translation.dart';
part 'caption_translation.dart';

String sourceCode(SubtitleTrack t){
  final lang=(t.language??'').toLowerCase().split(RegExp('[-_]')).first;
  if(['ko','kor'].contains(lang)||RegExp('한국어|한글|korean',caseSensitive:false).hasMatch(t.title??''))return 'ko';
  if(['ja','jpn'].contains(lang))return 'ja';
  if(['ar','ara'].contains(lang))return 'ar';
  if(['en','eng'].contains(lang))return 'en';
  if(['zh','zho','chi'].contains(lang))return (t.language??'').contains('Hant')?'zh-Hant':'zh-Hans';
  return '';
}
class CaptionMode extends ValueNotifier<bool>{
  CaptionMode():super(false);
  final syncPreview = SyncPreview();
  bool manual=false,searching=false;
  String? attempted;
}
final _modes=Expando<CaptionMode>();
CaptionMode modeOf(Player p)=>_modes[p]??=CaptionMode();
List<SubtitleTrack> choices(Player p)=>p.state.tracks.subtitle.where((t)=>!['no','auto'].contains(t.id)).toList();

Future<void> showKoreanSubtitles(BuildContext context,Player? p,BangumiItem work,int episode)async{
  if(p==null)return;
  final mode=modeOf(p);
  final tracks=choices(p);
  final finder=_Finder(work,episode);
  final saved=_savedCaptions(finder);
  final importKey=_importKey(work,episode);
  final imported=await _Imported.read(importKey);
  if(!context.mounted)return;
  if(imported!=null)saved.insert(0,(label:'직접 추가 · ${imported.title}',suffix:'local',body:imported.text));
  final english=LocalKo.box?.get('en.${finder.cache}');
  final arabic=LocalKo.box?.get('ar.${finder.cache}');
  final report=LocalKo.box?.get('report.${finder.cache}');
  final selection=await showModalBottomSheet<int>(context:context,useSafeArea:true,isScrollControlled:true,
    builder:(ctx)=>SafeArea(child:ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.82),
      child:ListView(shrinkWrap:true,children:[
        const ListTile(title:Text('한국어 자막',style:TextStyle(fontWeight:FontWeight.bold))),
        ListTile(leading:const Icon(Icons.timer_outlined),title:const Text('자막 싱크 조절'),
          subtitle:Text('${_syncLabel(_syncValue(_syncKey(work,episode)))} · 회차별 자동 저장'),onTap:()=>Navigator.pop(ctx,-7)),
        ListTile(leading:const Icon(Icons.travel_explore),title:const Text('외부 한글 자막 검색'),subtitle:Text('${TitleService.saved(work.id)??work.name} · ${episode}화'),onTap:()=>Navigator.pop(ctx,-4)),
        ListTile(leading:const Icon(Icons.link),title:const Text('SubDL 링크 붙여넣기'),
          subtitle:Text('자막 상세 페이지에서 ${episode}화 선택 · 한국어, 영어, 아랍어'),onTap:()=>Navigator.pop(ctx,-10)),
        if(arabic!=null)ListTile(leading:const Icon(Icons.translate),title:const Text('아랍어 자막 전체 번역'),
          subtitle:const Text('ChatGPT 또는 GPT API'),onTap:()=>Navigator.pop(ctx,-11)),
        ListTile(leading:const Icon(Icons.translate),title:const Text('영어 자막 전체 번역'),
          subtitle:Text(english==null?'영어 자막을 먼저 다운로드하세요':'ChatGPT로 번역 · 번역 파일 적용 · GPT API'),
          enabled:english!=null,onTap:()=>Navigator.pop(ctx,-6)),
        ListTile(leading:const Icon(Icons.ios_share),title:const Text('다운로드한 자막 내보내기'),
          subtitle:Text(saved.isEmpty?'이 회차에 저장된 자막이 없습니다':'${saved.map((f)=>f.label).join(" · ")} · UTF-8'),
          enabled:saved.isNotEmpty,onTap:()=>Navigator.pop(ctx,-5)),
        if(report!=null)ExpansionTile(leading:const Icon(Icons.manage_search),title:const Text('최근 자막 검색 내역'),
          children:[Padding(padding:const EdgeInsets.all(16),child:SelectableText(report))]),
        SwitchListTile(title:const Text('현재 자막을 한국어로 번역'),value:mode.value,
          subtitle:const Text('텍스트 자막만 지원 · 설정에서 원본 언어를 준비하세요.'),
          onChanged:(_)=>Navigator.pop(ctx,-3)),
        if(imported!=null)ListTile(leading:const Icon(Icons.bookmark_added_outlined),
          title:Text(imported.title,maxLines:1,overflow:TextOverflow.ellipsis),
          subtitle:Text('${episode}화에 저장됨 · 눌러서 다시 적용'),
          trailing:IconButton(tooltip:'저장한 자막 삭제',icon:const Icon(Icons.delete_outline),onPressed:()=>Navigator.pop(ctx,-9)),
          onTap:()=>Navigator.pop(ctx,-8)),
        ListTile(leading:const Icon(Icons.folder_open),title:const Text('자막 파일 열기'),subtitle:const Text('이 회차에 자동 저장 · SRT, SMI, VTT, ASS, SSA'),onTap:()=>Navigator.pop(ctx,-2)),
        ListTile(title:const Text('자막 끄기'),onTap:()=>Navigator.pop(ctx,-1)),
        if(tracks.isEmpty)const ListTile(title:Text('선택 가능한 자막 트랙이 없습니다'),subtitle:Text('영상에 합쳐진 글자는 제거할 수 없습니다. 외부 한글 자막을 열어 보세요.')),
        for(int i=0;i<tracks.length;i++) ListTile(
          selected:p.state.track.subtitle.id==tracks[i].id,
          title:Text(tracks[i].title??'자막 ${i+1}'),
          subtitle:Text(sourceCode(tracks[i])=='ko'?'한국어':tracks[i].language??'언어 미상'),
          onTap:()=>Navigator.pop(ctx,i)),
      ]))));
  if(selection==null||!context.mounted)return;
  final messenger=ScaffoldMessenger.maybeOf(context);
  try{
    if(selection==-10){await _openPage(context,p,finder);return;}
    if(selection==-11&&arabic!=null){await _quickTranslate(context,p,finder,arabic);return;}
    if(selection==-9&&imported!=null){
      final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
        title:Text('${episode}화에 저장한 자막을 삭제할까요?'),
        content:const Text('앱에 저장한 사본만 삭제합니다. 원본 파일과 현재 재생은 유지됩니다.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('취소')),
          FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('삭제'))]));
      if(ok==true)await SubtitleStore.remove(importKey);
      return;
    }
    if(selection==-8&&imported!=null){await imported.apply(p);return;}
    if(selection==-7){await showSubtitleSync(context,p,work,episode);return;}
    if(selection==-6&&english!=null){await _quickTranslate(context,p,finder,english);return;}
    if(selection==-5){await _exportCaption(context,finder,saved);return;}
    if(selection==-4){
      await searchExternal(context,p,work,episode);
      return;
    }
    if(selection==-2){
      final file=await FilePicker.platform.pickFiles(type:FileType.any);
      if(file==null)return;
      final f=file.files.single;
      if(!['srt','vtt','ass','ssa','smi','sami'].contains(f.extension?.toLowerCase())||f.size>5*1024*1024)throw const FormatException();
      final data=await decodeCaption(f.bytes??await File(f.path!).readAsBytes());
      if(data.trim().isEmpty||!context.mounted)return;
      final chosen=_Imported(f.name,data);
      await chosen.apply(p);
      try{
        await chosen.save(importKey);
        if(context.mounted)messenger?.showSnackBar(SnackBar(content:Text('${episode}화 자막 저장 완료 · 다음 재생 시 자동 적용')));
      }catch(_){
        if(context.mounted)messenger?.showSnackBar(const SnackBar(content:Text('현재 영상에 적용했지만 자막을 저장하지 못했습니다.')));
      }
    }else if(selection==-3){
      if(!mode.value && ['no','auto'].contains(p.state.track.subtitle.id)){
        if(tracks.isEmpty)throw const FormatException();
        await p.setSubtitleTrack(tracks.first);
      }
      mode.value=!mode.value;
    }else{
      await p.setSubtitleTrack(selection<0?SubtitleTrack.no():tracks[selection]);
      mode.value=false;
    }
    mode.manual=true;
  }catch(_){messenger?.showSnackBar(const SnackBar(content:Text('자막 트랙이나 UTF-8 자막 파일을 확인하세요.')));}
}

class KoreanCaptions extends StatefulWidget{
  final Player player;
  final Widget child;
  final BangumiItem work;
  final int episode;
  const KoreanCaptions(this.player,this.child,{super.key,required this.work,required this.episode});
  @override
  State<KoreanCaptions> createState()=>_CaptionState();
}
class _CaptionState extends State<KoreanCaptions>{
  StreamSubscription<Tracks>? sub;
  bool selected=false,restoring=true;
  @override
  void initState(){
    super.initState();
    sub=widget.player.stream.tracks.listen((_)=>choose());
    WidgetsBinding.instance.addPostFrameCallback((_)async{
      if(!mounted)return;
      _restoreDelay(widget.player,widget.work,widget.episode);
      final mode=modeOf(widget.player);
      final saved=await _Imported.read(_importKey(widget.work,widget.episode));
      if(!mounted)return;
      restoring=false;
      if(mode.manual)return;
      if(saved!=null){
        try{
          await saved.apply(widget.player);
          return;
        }catch(_){
          if(!mounted)return;
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content:Text('저장한 자막을 불러오지 못했습니다. 한국어 자막 메뉴에서 다시 적용하세요.')));
        }
      }
      choose();
      final id='${widget.work.id}.${widget.episode}';
      if(mode.attempted==id||Ko.prefs?.getBool('ko.autoSearch')!=true)return;
      Future.delayed(const Duration(milliseconds:1200),(){
        if(!mounted||mode.manual||mode.attempted==id||Ko.prefs?.getBool('ko.autoSearch')!=true)return;
        mode.attempted=id;
        if(choices(widget.player).any((t)=>sourceCode(t)=='ko')&&Ko.enabled('subs'))return;
        searchExternal(context,widget.player,widget.work,widget.episode,auto:true);
      });
    });
  }
  Future<void> choose()async{
    final p=widget.player;
    final mode=modeOf(p);
    if(!mounted||restoring||selected||mode.manual||!Ko.enabled('subs'))return;
    final list=choices(p);
    if(list.isEmpty)return;
    final t=list.firstWhere((t)=>sourceCode(t)=='ko',orElse:()=>list.first);
    selected=true;
    try{
      await p.setSubtitleTrack(t);
      if(mounted&&!mode.manual)mode.value=sourceCode(t)!='ko';
    }catch(_){selected=false;}
  }
  @override
  void dispose(){sub?.cancel();super.dispose();}
  @override
  Widget build(BuildContext context){
    final p=widget.player;
    return Stack(fit:StackFit.expand,children:[
      widget.child,
      Positioned(left:12,right:12,bottom:22,child:IgnorePointer(child:
        modeOf(p).syncPreview.inPlayer(_captionText(p)))),
    ]);
  }
}

Widget _captionText(Player p) =>
        StreamBuilder<List<String>>(stream:p.stream.subtitle,initialData:p.state.subtitle,builder:(context,s){
          final raw=compactCaption((s.data??[]).join('\n'));
          if(raw.isEmpty)return const SizedBox.shrink();
          return ValueListenableBuilder<bool>(valueListenable:modeOf(p),builder:(context,translate,_){
            final code=sourceCode(p.state.track.subtitle);
            return FutureBuilder<String>(key:ValueKey((raw,translate,code)),
              future:translate&&code!='ko'?Ko.translate(raw,code:code,urgent:true):null,
              builder:(context,out)=>Text(compactCaption(out.data??raw),textAlign:TextAlign.center,maxLines:4,
                overflow:TextOverflow.ellipsis,style:TextStyle(height:1.18,leadingDistribution:TextLeadingDistribution.even,fontFamily:'NotoSansCJKkr',fontWeight:FontWeight.w600,
                  decoration:TextDecoration.none,color:Colors.white,backgroundColor:Colors.black54,
                  fontSize:(MediaQuery.sizeOf(context).shortestSide*.054).clamp(16,30).toDouble(),
                  shadows:const [Shadow(color:Colors.black,blurRadius:3)])));
          });
        });
