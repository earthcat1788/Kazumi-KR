import 'package:dio/dio.dart';
import '../lib/request/apis/bili_comments.dart';
import 'dart:io';
import 'dart:convert';
import '../lib/request/apis/gamer_data.dart';

Future<void> main()async{
  final bili=BiliComments.parse('<i><d p="1.5,4,25,255,0">A &amp; B</d><d p="x">bad</d></i>');
  if(bili.single['m']!='A & B'||bili.single['p']!='1.5,4,255,[BiliBili]')throw StateError('Bili comments');
  if(BiliComments.volumes([{'title':'SP','cid':11},{'title':'2','cid':45}])[2]!=45)throw StateError('Bili episode');
  print('PASS Bilibili episode and XML');
  final index=jsonDecode(File('assets/statements/gamer.json').readAsStringSync())['items'];
  final sn=index['622288'][0] as int;
  if(sn!=149355||!index['622288'].contains('FX战士久留美'))throw StateError('FX mapping');
  final eps=GamerData.volumes({'volumes':[[{'volume':'02','video_sn':'222'},{'volume':'SP','video_sn':8},{'volume':1,'video_sn':111}]]});
  if(eps.length!=2||eps[1]!=111||eps[2]!=222)throw StateError('episode lookup');
  final rows=GamerData.parse([{'time':'123','text':' test ','position':1,'color':'#ff0000'},{}]);
  if(rows.single['p']!='12.3,5,16711680,[Gamer]'||rows.single['m']!='test')throw StateError('danmaku format');
  print('PASS Gamer ID, episodes, timing and color');
  for(final params in [{'animeSn':sn},{'videoSn':51705}]){
    try{
      final r=await Dio().get('https://api.gamer.com.tw/anime/v1/video.php',queryParameters:params).timeout(const Duration(seconds:10));
      final data=r.data['data'];
      final anime=data?['anime'];
      final groups=anime?['volumes'];
      print('Live Gamer v1 $params response ${r.data.keys} data ${data?.keys} anime ${anime?.keys} id ${anime?["animeSn"]??anime?["sn"]} title ${anime?["title"]} groups ${groups.runtimeType}');
      if(groups is Map)print('Live Gamer v1 groups ${groups.keys} first ${groups.values.first.first.keys}');
      if(groups is List)print('Live Gamer v1 list ${groups.first.runtimeType}');
    }catch(e){print('Live Gamer metadata test: $e');}
  }
  for(final series in [sn,index.values.first[0] as int,index.values.elementAt(index.length~/2)[0] as int]){
    try{
      final actual=await GamerData.episodes(series);
      print('Live Gamer series $series episodes ${actual.length}, E01 ${actual[1]}');
      if(actual[1]!=null){
        final comments=await GamerData.comments(actual[1]!);
        print('Live Gamer $series E01 comments ${comments.length}');
      }
    }catch(e){print('Gamer episode test: $series $e');}
  }
  try{
    final actual=await BiliComments.episodes(28228168);
    if(actual[1]!=null)print('Live Bilibili E01 comments ${(await BiliComments.comments(actual[1]!)).length}');
  }catch(e){print('Bilibili sample unavailable: $e');}
}
