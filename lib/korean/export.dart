part of 'subtitles.dart';

String compactCaption(String input)=>input
    .split(RegExp(r'\r\n?|\n|\u2028|\u2029|\\N'))
    .map((s)=>s.replaceAll(RegExp(r'[\u200b\ufeff]'),'').trim())
    .where((s)=>s.isNotEmpty)
    .join('\n');

typedef _Export=({String label,String suffix,String body});

List<_Export> _savedCaptions(_Finder finder){
  final box=LocalKo.box;
  final ko=box?.get(finder.cache);

  final files=<_Export>[];
  if(ko!=null)files.add((label:'한국어',suffix:'ko',body:ko));
  for(final lang in ['en','ar']){
    final en=box?.get('$lang.${finder.cache}');
    if(en==null)continue;
    final label=lang=='ar'?'아랍어':'영어';
    files.add((label:'$label 원본',suffix:lang,body:en));
    final hash=LocalKo.hash(en);
    for(final entry in {'gpt':'GPT API','manual':'ChatGPT'}.entries){
      final translated=box?.get('caption.${entry.key}.$hash');
      if(translated!=null)files.add((label:'한국어 · $label ${entry.value} 번역',suffix:'$lang.${entry.key}.ko',body:translated));
    }
  }
  return files;
}

String _extension(String body){
  if(body.trimLeft().startsWith('WEBVTT'))return 'vtt';
  if(RegExp(r'\[Events\]',caseSensitive:false).hasMatch(body)){
    return body.contains('[V4 Styles]')?'ssa':'ass';
  }
  return 'srt';
}

Future<void> _exportCaption(BuildContext context,_Finder finder,List<_Export> files)async{
  final messenger=ScaffoldMessenger.maybeOf(context);
  final selected=files.length==1?files.first:await showModalBottomSheet<_Export>(
    context:context,useSafeArea:true,builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,children:[
      const ListTile(title:Text('내보낼 자막 선택')),
      for(final file in files)ListTile(title:Text(file.label),trailing:Text(_extension(file.body).toUpperCase()),
          onTap:()=>Navigator.pop(ctx,file)),
    ])));
  if(selected==null||!context.mounted)return;
  final meta=LocalKo.box?.get('tmdb.${finder.item.id}');
  final String title=meta==null?finder.title:(jsonDecode(meta)['title']??finder.title);
  final stem=String.fromCharCodes(title.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'),'_').trim().runes.take(52));
  final name='${stem.isEmpty?"Kazumi":stem}.${finder.code}.${selected.suffix}.${_extension(selected.body)}';
  try{
    final path=await FilePicker.platform.saveFile(dialogTitle:'자막 내보내기',fileName:name,
        bytes:Uint8List.fromList(utf8.encode(selected.body)));
    if(context.mounted&&path!=null)messenger?.showSnackBar(SnackBar(content:Text('자막 저장 완료 · $name')));
  }catch(_){
    if(context.mounted)messenger?.showSnackBar(const SnackBar(content:Text('자막을 저장하지 못했습니다. 저장 위치와 여유 공간을 확인하세요.')));
  }
}
