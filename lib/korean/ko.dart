import 'dart:async';
import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kazumi/modules/bangumi/bangumi_item.dart';

class Ko {
  static const bridge = MethodChannel('kazumi/ko');
  static final revision = ValueNotifier(0);
  static SharedPreferences? prefs;
  static String key = '';
  static bool enabled(String name) => prefs?.getBool('ko.$name') ?? name!='subs';
  static Future<void> init() async {
    try {
      prefs = await SharedPreferences.getInstance();
      key = await bridge.invokeMethod<String>('readKey') ?? '';
    } catch (_) {}
  }
  static Future<void> change(String name,bool value) async {
    await prefs?.setBool('ko.$name', value);
    refresh();
  }
  static void refresh(){
    _titles.clear();
    _texts.clear();
    _ready.clear();
    revision.value++;
  }
  static final _texts=<String,Future<String>>{};
  static final _ready=<String,String>{};
  static final _titles=<String,Future<Map<String,String>>>{};
  static final _queue = Queue<Future<void> Function()>();
  static int _busy=0;
  static void _pump(){
    while (_busy<3 && _queue.isNotEmpty){
      _busy++;
      _queue.removeFirst()().whenComplete((){_busy--; _pump();});
    }
  }
  static String ready(String raw)=> _ready[raw]??raw;
  static Future<String> translate(String raw,{String code='',bool urgent=false}){
    if(raw.trim().isEmpty || raw.length>5000) return Future.value(raw);
    final id = '$code\u0000$raw';
    if (_texts.containsKey(id)) return _texts[id]!;
    if (_queue.length>90 && !urgent) return Future.value(raw);
    if (_texts.length>=800) _texts.remove(_texts.keys.first);
    final c=Completer<String>();
    _texts[id]=c.future;
    final generation=revision.value;
    Future<void> run() async {
      String value=raw;
      try{
        if(generation==revision.value){
          final result=await bridge.invokeMethod<String>('translate',{'code':code,'text':raw}).timeout(const Duration(seconds:8));
          if(result!=null && result.trim().isNotEmpty) value=result;
        }
      }catch(_){}
      if(code.isEmpty && generation==revision.value){
        if(_ready.length>=800) _ready.remove(_ready.keys.first);
        _ready[raw]=value;
      }
      c.complete(value);
    }
    if(urgent){_queue.addFirst(run);}else{_queue.add(run);}
    _pump();
    return c.future;
  }

  static Future<void> _next=Future.value();
  static final _dio=Dio(BaseOptions(baseUrl:'https://api.themoviedb.org/3/',
    connectTimeout:const Duration(seconds:5),receiveTimeout:const Duration(seconds:7),followRedirects:false));
  static Future<Map<String,dynamic>> request(String path,String token,Map<String,dynamic> params) async {
    final v3=RegExp(r'^[a-fA-F0-9]{32}$').hasMatch(token);
    final response=await _dio.get<Map<String,dynamic>>(path,
      queryParameters:{...params,'language':'ko-KR',if(v3)'api_key':token},
      options:Options(headers: {if(!v3)'Authorization':'Bearer $token'}));
    return response.data??{};
  }
  static String normalize(String s)=>s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9가-힣ぁ-ヿ一-龥]'),'');
  static Future<Map<String,String>> metadata(BangumiItem item){
    if(key.isEmpty || item.name.trim().isEmpty || item.id<=0) return Future.value({});
    final id='${item.id}|${item.name}|${item.airDate}';
    if(_titles.length>=350 && !_titles.containsKey(id)) _titles.remove(_titles.keys.first);
    return _titles.putIfAbsent(id,() async{
      try{
        final year=int.tryParse(item.airDate.split('-').first);
        final query=item.name.trim();
        final previous=_next;
        _next=previous.then((_)=>Future<void>.delayed(const Duration(milliseconds:130)));
        final generation=revision.value;
        await previous;
        if(generation!=revision.value || key.isEmpty)return {};
        final data=await request('search/multi',key,{'query':query,'include_adult':false});
        final matches=<Map>[];
        for(final row in data['results'] as List){
          if(!['tv','movie'].contains(row['media_type']))continue;
          final original=row['original_name']??row['original_title']??'';
          if(normalize(query).isEmpty || normalize(original)!=normalize(query))continue;
          final date=row['first_air_date']??row['release_date']??'';
          if(year!=null && year>1900 && !date.startsWith('$year-'))continue;
          matches.add(row as Map);
        }
        if(matches.length!=1)return {};
        final r=matches.single;
        final result=<String,String>{};
        for(final e in {'title':r['name']??r['title'],'summary':r['overview']}.entries){
          if(e.value is String && RegExp('[가-힣]').hasMatch(e.value)) result[e.key]=e.value;
        }
        return result;
      }catch(_){return {};}
    });
  }
  static Future<String> resolve(BangumiItem item,String field,String raw)async{
    final data=await metadata(item);
    if(data.containsKey(field))return data[field]!;
    return translate(raw);
  }
}

class KoreanText extends StatelessWidget {
  final String original;
  final Widget Function(String) builder;
  final BangumiItem? item;
  final bool summary;
  const KoreanText(this.original,this.builder,{super.key,this.item,this.summary=false});
  @override
  Widget build(BuildContext context)=>ValueListenableBuilder<int>(
    valueListenable:Ko.revision,builder:(context,version,_){
      if(!Ko.enabled(item==null?'comments':'metadata')) return builder(original);
      final plain=original.replaceAll(RegExp(r'\[/?[a-zA-Z][^\]]*\]'),'');
      final request=item==null?Ko.translate(plain):Ko.resolve(item!,summary?'summary':'title',original);
      return FutureBuilder<String>(key:ValueKey((version,original,item?.id)),future:request,
        builder:(context,snap){
          final value=snap.data;
          if(value==null||value==plain||value==original||value.trim().isEmpty)return builder(original);
          if(item!=null)return builder(value);
          return _CommentToggle(value,builder(original));
        });
    });
}

class _CommentToggle extends StatefulWidget{
  final String text;
  final Widget original;
  const _CommentToggle(this.text,this.original);
  @override
  State<_CommentToggle> createState()=>_ToggleState();
}
class _ToggleState extends State<_CommentToggle>{
  bool original=false;
  @override
  Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    original?widget.original:Text(widget.text),
    InkWell(onTap:()=>setState(()=>original=!original),child:Padding(
      padding:const EdgeInsets.symmetric(vertical:6),
      child:Text(original?'한국어 보기':'AI 번역 · 원문 보기',style:TextStyle(color:Theme.of(context).colorScheme.primary,fontSize:12)))),
  ]);
}
