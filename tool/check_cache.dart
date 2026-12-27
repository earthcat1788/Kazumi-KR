import 'dart:io';
import '../lib/korean/cache_size.dart';

Future<void> main()async{
  final root=await Directory.systemTemp.createTemp('ko_meter');
  try{
    final posters=await Directory('${root.path}/posters').create();
    final db=await File('${root.path}/ko.hive').writeAsBytes(List.filled(1024,0));
    await File('${posters.path}/image.jpg').writeAsBytes(List.filled(4096,0));
    await File('${root.path}/imported.hive').writeAsString('subtitle');
    final result=await measureCache(posters,db.path);
    if(result.database!=1024||result.posters!=4096||formatCacheSize(1048576)!='1.00 MB')throw StateError('cache total');
    await posters.delete(recursive:true);
    await db.writeAsString('');
    final cleared=await measureCache(posters,db.path);
    if(formatCacheSize(cleared.posters+cleared.database)!='0 B')throw StateError('clear');
    print('PASS cache files and clear');
  }finally{await root.delete(recursive:true);}
}
