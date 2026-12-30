part of 'subtitles.dart';

String compactCaption(String input)=>input
    .split(RegExp(r'\r\n?|\n|\u2028|\u2029|\\N'))
    .map((s)=>s.replaceAll(RegExp(r'[\u200b\ufeff]'),'').trim())
    .where((s)=>s.isNotEmpty)
    .join('\n');

typedef _Export=({String label,String suffix,String body});

// The legacy English and Arabic files predate the per-episode language list.
Map<String,String> _foreignCaptions(_Finder finder){
  final box=LocalKo.box;
  final codes={'en','ja','ar',...?box?.get('languages.${finder.cache}')?.split(',')};
  final found=<String,String>{};
  for(final code in codes){
    if(code.isEmpty||code=='ko'||subtitleLanguage(code)!=code)continue;
    final body=box?.get(subtitleStorage(finder.cache,code));
    if(body!=null)found[code]=body;
  }
  return found;
}

List<_Export> _savedCaptions(_Finder finder){
  final box=LocalKo.box;
  final ko=box?.get(finder.cache);

  final files=<_Export>[];
  if(ko!=null)files.add((label:'한국어',suffix:'ko',body:ko));
  for(final original in _foreignCaptions(finder).entries){
    final lang=original.key;
    final label=subtitleLabel(lang);
    files.add((label:'$label 원본',suffix:lang,body:original.value));
    final hash=LocalKo.hash(original.value);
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
  final title=finder.ko;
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
