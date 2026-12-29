part of 'ko.dart';

class LocalKo {
  static Box<String>? box;
  static Directory? folder;
  static int epoch=0;
  static final _posters=<int,Future<File?>>{};
  static String hash(String value)=>sha256.convert(utf8.encode(value)).toString();
  static Future<void> open()async{
    try{await SubtitleStore.open();}catch(_){}
    try{
      box=await Hive.openBox<String>('ko_content_v1');
      folder=Directory('${(await getApplicationSupportDirectory()).path}/ko_posters');
      await folder!.create(recursive:true);
    }catch(_){}
    await TitleService.init();
  }
  static Future<void> clear()async{
    epoch++;
    TitleService.reset();
    _posters.clear();
    await box?.clear();
    final dir=folder;
    if(dir!=null && await dir.exists()){
      await dir.delete(recursive:true);
      await dir.create(recursive:true);
    }
    PaintingBinding.instance.imageCache.clear();
    Ko.refresh();
  }
  static void put(String key,String value){
    if(value.isNotEmpty && box?.get(key)!=value)box?.put(key,value).catchError((_) {});
  }
  static Future<File?> poster(BangumiItem item){
    if(item.id<=0||!Ko.enabled('metadata'))return Future.value(null);
    return _posters.putIfAbsent(item.id,()async{
      final version=epoch;
      try{
        final data=await Ko.metadata(item);
        final id=data['tmdb'];
        final type=data['kind'];
        if(id==null||type==null||folder==null)return null;
        final file=File('${folder!.path}/${type}_$id.jpg');
        if(await file.exists() && await file.length()>0)return file;
        if(Ko.key.isEmpty)return null;
        final cacheKey='poster.$type.$id';
        var path=box?.get(cacheKey);
        if(path==null){
          final images=await Ko.request('$type/$id/images',Ko.key,{'language':'ko','include_image_language':'ko'});
          for(final p in images['posters'] as List){
            if(p['iso_639_1']=='ko' && p['file_path'] is String){
              path=p['file_path'];break;
            }
          }
          if(version!=epoch)return null;
          if(path!=null)put(cacheKey,path);
        }
        if(path==null||!RegExp(r'^/[A-Za-z0-9_.-]+\.(jpg|png)$').hasMatch(path))return null;
        final bytes=await Dio().get<List<int>>('https://image.tmdb.org/t/p/w500$path',options:Options(responseType:ResponseType.bytes,receiveTimeout:const Duration(seconds:12)));
        if(version!=epoch||bytes.data==null||bytes.data!.length<100)return null;
        final tmp=File('${file.path}.${item.id}.part');
        await tmp.writeAsBytes(bytes.data!,flush:true);
        return await tmp.rename(file.path);
      }catch(_){return null;}
    });
  }
}

class KoLabel extends StatelessWidget{
  final String raw;
  final Widget Function(String) view;
  final bool japanese;
  const KoLabel(this.raw,this.view,{super.key,this.japanese=false});
  static const labels={
    '黄段子':'야한 농담','黃段子':'야한 농담','吐槽':'딴지','搞笑':'코미디','學生會':'학생회','学生会':'학생회',
    'エロ':'에로','黄段子学生会':'망상 학생회','校园':'학원','漫画改':'만화 원작','漫改':'만화 원작','校園':'학원',
    '恋爱':'로맨스','搞笑番':'코미디','青春':'청춘','日常':'일상','日本':'일본','动画':'애니메이션','轻小说改':'라이트 노벨 원작',
    '陸奥こまろ':'무츠 코마로','富田美憂':'토미타 미유','古都吹寿子':'코토부키 히사코','白石晴香':'시라이시 하루카',
    '水之江梅':'미즈노에 우메','坂田将吾':'사카타 쇼고','尾鳥たん':'오토리 탄','河野ひより':'코노 히요리',
    '照井有栖':'테루이 아리스','石上静香':'이시가미 시즈카','照井茉莉花':'테루이 마리카','桑島法子':'쿠와시마 호우코',
  };
  @override
  Widget build(BuildContext context)=>ValueListenableBuilder<int>(valueListenable:Ko.revision,builder:(context,v,_){
    if(!Ko.enabled('metadata'))return view(raw);
    final fixed=labels[raw]??koLabel(raw);
    if(fixed!=raw)return view(fixed);
    final date=RegExp(r'^(\d{4})年(\d+)月$').firstMatch(raw);
    if(date!=null)return view('${date[1]}년 ${date[2]}월');
    if(!RegExp('[一-龥ぁ-ヿ]').hasMatch(raw))return view(raw);
    return FutureBuilder<String>(key:ValueKey((raw,v)),future:Ko.translate(raw,code:japanese?'ja':''),
      builder:(context,s)=>view(s.data??raw));
  });
}

class ManualComment extends StatefulWidget{
  final String raw;
  final Widget original;
  const ManualComment(this.raw,this.original,{super.key});
  @override
  State<ManualComment> createState()=>_ManualState();
}
class _ManualState extends State<ManualComment>{
  String get id=>'manual.${LocalKo.hash(widget.raw)}';
  @override
  Widget build(BuildContext context){
    final value=LocalKo.box?.get(id);
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      if(value==null)widget.original else _CommentToggle(value,widget.original,'직접 가져온 번역'),
      Wrap(children:[
        TextButton(onPressed:()async{
          await Clipboard.setData(ClipboardData(text:'아래 댓글을 자연스러운 한국어로 번역해 줘. 번역문만 출력해 줘.\n\n${widget.raw}'));
          await launchUrl(Uri.parse('https://chatgpt.com/'),mode:LaunchMode.externalApplication);
        },child:const Text('복사 후 ChatGPT 열기')),
        TextButton(onPressed:()async{
          final t=(await Clipboard.getData('text/plain'))?.text?.trim()??'';
          if(t.isEmpty||!mounted)return;
          final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('번역문으로 저장할까요?'),content:SingleChildScrollView(child:Text(t)),actions:[
            TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
            TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('저장'))]));
          if(ok==true&&mounted)setState(()=>LocalKo.put(id,t));
        },child:const Text('번역문 붙여넣기')),
      ])
    ]);
  }
}
