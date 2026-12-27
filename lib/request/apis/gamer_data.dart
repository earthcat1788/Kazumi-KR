import 'dart:convert';
import 'package:dio/dio.dart';

class GamerData {
  static final _client=Dio(BaseOptions(baseUrl:'https://api.gamer.com.tw/',
    connectTimeout:const Duration(seconds:6),receiveTimeout:const Duration(seconds:10),
    headers:{'Accept':'application/json','Referer':'https://ani.gamer.com.tw/'}));

  static Future<Map> _get(String path,Map<String,dynamic> params)async{
    final response=await _client.get(path,queryParameters:params);
    final body=response.data is String?jsonDecode(response.data):response.data;
    if(body is! Map||body['data'] is! Map)throw const FormatException('Gamer 응답 오류');
    return body['data'] as Map;
  }

  static Map<int,int> volumes(Map anime){
    final episodes=<int,int>{};
    final groups=anime['volumes']??anime['episodes'];
    final main=groups is List&&groups.isNotEmpty?(groups.first is List?groups.first:groups):groups is Map?groups['0']:null;
    if(main is List){
      for(final v in main.whereType<Map>()){
        final number=int.tryParse('${v["volume"]}'.trim().replaceFirst(RegExp(r'\.0+$'),''));
        final sn=int.tryParse('${v["video_sn"]??v["videoSn"]??v["sn"]}');
        if(number!=null&&number>0&&sn!=null&&sn>0)episodes.putIfAbsent(number,()=>sn);
      }
    }
    return episodes;
  }

  static Future<Map<int,int>> videoInfo(Map<String,int> params,int series)async{
    final data=await _get('anime/v1/video.php',params);
    final anime=data['anime'] as Map;
    final id=anime['animeSn']??anime['anime_sn']??anime['sn'];
    if(id!=null&&'$id'!='$series')throw const FormatException('Gamer 작품 불일치');
    if(params.containsKey('videoSn')&&id==null)throw const FormatException('Gamer 작품 확인 불가');
    final result=volumes(anime);
    if(result.isEmpty)throw const FormatException('Gamer 회차 정보 없음');
    return result;
  }

  static Future<Map<int,int>> episodes(int series)async{
    try{return await videoInfo({'animeSn':series},series);}catch(_){}

    // bangumi-data stores the animeRef SN. Each episode has its own video_sn.
    Future<Map<int,int>> lookup(Map<String,int> query)async{
      final data=await _get('mobile_app/anime/v3/video.php',query);
      final anime=data['anime'] as Map;
      if(anime['anime_sn']!=null&&'${anime["anime_sn"]}'!='$series')throw const FormatException('Gamer 작품 불일치');
      final result=volumes(anime);
      if(result.isEmpty)throw const FormatException('Gamer 회차 정보 없음');
      return result;
    }
    try{return await lookup({'anime_sn':series});}catch(_){
      // Optional verified first-episode link when the series endpoint is unavailable.
      const knownVideo={149355:51705};
      final seed=knownVideo[series];
      if(seed!=null){
        try{return await videoInfo({'videoSn':seed},series);}catch(_){}
      }
      final ref=await _client.get<String>('https://ani.gamer.com.tw/animeRef.php',
        queryParameters:{'sn':series},options:Options(responseType:ResponseType.plain,
          followRedirects:false,validateStatus:(s)=>s!=null&&s>=200&&s<400));
      final dest=ref.requestOptions.uri.resolve(ref.headers.value('location')??'');
      final video=int.tryParse(dest.queryParameters['sn']??'');
      if(dest.host!='ani.gamer.com.tw'||dest.path!='/animeVideo.php'||video==null)rethrow;
      return lookup({'sn':video});
    }
  }

  static List<Map<String,dynamic>> parse(List rows){
    final out=<Map<String,dynamic>>[];
    for(final row in rows.whereType<Map>()){
      final text=row['text'];
      final t=double.tryParse('${row["time"]}');
      if(text is! String||text.trim().isEmpty||t==null||!t.isFinite||t<0)continue;
      final mode=const {'1':5,'2':4}['${row["position"]}']??1;
      final color=int.tryParse('${row["color"]}'.replaceFirst('#',''),radix:16)??0xffffff;
      out.add({'m':text.trim(),'p':'${t/10},$mode,$color,[Gamer]'});
    }
    return out;
  }

  static Future<List<Map<String,dynamic>>> comments(int sn)async{
    final data=await _get('anime/v1/danmu.php',{'videoSn':sn,'geo':'TW,HK'});
    return parse(data['danmu'] as List);
  }
}
