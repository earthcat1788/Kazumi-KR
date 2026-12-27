import 'dart:convert';
import 'package:hive_ce/hive.dart';

class SubtitleStore {
  static LazyBox<String>? _box;
  static Future<void> open() async {
    _box=await Hive.openLazyBox<String>('ko_imported_subtitles_v1');
  }
  static Future<({String title,String text})?> read(String key)async{
    final raw=await _box?.get(key);
    if(raw==null)return null;
    final map=jsonDecode(raw);
    return (title:map['title'] as String,text:map['text'] as String);
  }
  static Future<void> save(String key,String title,String text)async{
    final store=_box;
    if(store==null)throw StateError('storage');
    await store.put(key,jsonEncode({'title':title,'text':text}));
    await store.flush();
  }
  static Future<void> remove(String key)async{
    await _box?.delete(key);
    await _box?.flush();
  }
}
