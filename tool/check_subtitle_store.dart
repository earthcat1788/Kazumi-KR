import 'dart:io';
import 'package:hive_ce/hive.dart';
import '../lib/korean/subtitle_store.dart';

Future<void> main()async{
  final dir=await Directory.systemTemp.createTemp('kazumi-test-');
  try{
    Hive.init(dir.path);
    await SubtitleStore.open();
    const key='file.21580.2';
    const ass='[Events]\nDialogue: 0,0:00:01.10,0:00:03.12,Default,,0,0,0,,한글 자막';
    await SubtitleStore.save(key,'한국어.ass',ass);
    await SubtitleStore.save('file.21580.1','첫화.srt','첫 회');
    await Hive.close();
    await SubtitleStore.open();
    final restored=await SubtitleStore.read(key);
    if(restored?.title!='한국어.ass'||restored?.text!=ass)throw StateError('restore');
    await SubtitleStore.save(key,'대체.srt','새 자막');
    if((await SubtitleStore.read(key))?.text!='새 자막')throw StateError('replace');
    await SubtitleStore.remove(key);
    if(await SubtitleStore.read(key)!=null||(await SubtitleStore.read('file.21580.1'))?.text!='첫 회')throw StateError('delete');
    print('PASS subtitle storage reopen, replace and per-episode removal');
  }finally{
    await Hive.close();
    await dir.delete(recursive:true);
  }
}
