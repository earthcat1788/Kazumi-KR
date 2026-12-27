import 'dart:io';
import 'dart:convert';
import '../lib/request/apis/gamer_data.dart';

Future<void> main()async{
  final index=jsonDecode(File('assets/statements/gamer.json').readAsStringSync())['items'];
  final sn=index['622288'][0] as int;
  if(sn!=149355||!index['622288'].contains('FX战士久留美'))throw StateError('FX mapping');
  final eps=GamerData.volumes({'volumes':[[{'volume':'02','video_sn':'222'},{'volume':'SP','video_sn':8},{'volume':1,'video_sn':111}]]});
  if(eps.length!=2||eps[1]!=111||eps[2]!=222)throw StateError('episode lookup');
  final rows=GamerData.parse([{'time':'123','text':' test ','position':1,'color':'#ff0000'},{}]);
  if(rows.single['p']!='12.3,5,16711680,[Gamer]'||rows.single['m']!='test')throw StateError('danmaku format');
  print('PASS Gamer ID, episodes, timing and color');
  try{
    final actual=await GamerData.episodes(sn);
    print('Live Gamer episodes ${actual.length}, E01 ${actual[1]}');
  }catch(e){print('Gamer episode test: $e');}
  try{
    final actual=await GamerData.comments(sn);
    print('Live Gamer E01 comments ${actual.length}');
  }catch(e){print('Gamer comment test: $e');}
}
