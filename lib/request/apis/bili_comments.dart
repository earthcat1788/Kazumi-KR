import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:xml/xml.dart';

class BiliComments {
  static const offset=10000000000000;
  static final client=Dio(BaseOptions(connectTimeout:const Duration(seconds:6),
    receiveTimeout:const Duration(seconds:10),headers:{'Referer':'https://www.bilibili.com/'}));

  static Future<Map<int,int>> episodes(int media)async{
    final info=await client.get('https://api.bilibili.com/pgc/review/user',queryParameters:{'media_id':media});
    final season=info.data['result']['media']['season_id'];
    if(season==null)throw const FormatException('Bilibili season missing');
    final response=await client.get('https://api.bilibili.com/pgc/view/web/season',queryParameters:{'season_id':season});
    return volumes(response.data['result']['episodes'] as List);
  }

  static Map<int,int> volumes(List rows){
    final result=<int,int>{};
    for(final row in rows.whereType<Map>()){
      final number=int.tryParse('${row["title"]}');
      final cid=int.tryParse('${row["cid"]}');
      if(number!=null&&number>0&&cid!=null&&cid>0)result.putIfAbsent(number,()=>cid);
    }
    return result;
  }

  static List<Map<String,dynamic>> parse(String raw){
    final out=<Map<String,dynamic>>[];
    for(final d in XmlDocument.parse(raw).findAllElements('d')){
      final parts=(d.getAttribute('p')??'').split(',');
      if(parts.length<4)continue;
      final time=double.tryParse(parts[0]),mode=int.tryParse(parts[1]),color=int.tryParse(parts[3]);
      final message=d.innerText.trim();
      if(time==null||time<0||!time.isFinite||color==null||mode==null||mode<1||mode>5||message.isEmpty)continue;
      out.add({'m':message,'p':'$time,$mode,$color,[BiliBili]'});
    }
    return out;
  }

  static Future<List<Map<String,dynamic>>> comments(int cid)async{
    final r=await client.get<List<int>>('https://comment.bilibili.com/$cid.xml',options:Options(responseType:ResponseType.bytes));
    final bytes=r.data!;
    final plain=utf8.decode(bytes,allowMalformed:true).trimLeft();
    if(plain.startsWith('<'))return parse(plain);
    return parse(utf8.decode(ZLibDecoder(raw:true).convert(bytes)));
  }
}
