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
        final number=int.tryParse('${v["volume"]??v["episode"]}'.trim().replaceFirst(RegExp(r'\.0+$'),''));
        final sn=int.tryParse('${v["video_sn"]??v["videoSn"]??v["sn"]}');
        if(number!=null&&number>0&&sn!=null&&sn>0)episodes.putIfAbsent(number,()=>sn);
      }
    }
    return episodes;
  }

  static Future<Map<int,int>> episodes(int series)async{
    final data=await _get('mobile_app/anime/v3/video.php',{'anime_sn':series});
    final anime=data['anime'] as Map;
    if('${anime["anime_sn"]}'!='$series')throw const FormatException('Gamer 작품 불일치');
    final result=volumes(anime);
    if(result.isEmpty)throw const FormatException('Gamer 회차 정보 없음');
    return result;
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
