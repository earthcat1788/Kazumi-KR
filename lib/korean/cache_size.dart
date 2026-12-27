import 'dart:io';

String formatCacheSize(int bytes){
  if(bytes<1024)return '$bytes B';
  var size=bytes.toDouble();
  for(final unit in ['KB','MB','GB','TB']){
    size/=1024;
    if(size<1024||unit=='TB')return '${size.toStringAsFixed(size<10?2:1)} $unit';
  }
  return '$bytes B';
}

Future<({int posters,int database})> measureCache(Directory folder,String path)async{
  int length=0;
  final database=File(path);
  if(await folder.exists()){
    await for(final file in folder.list(recursive:true,followLinks:false)){
      if(file is! File)continue;
      try{length+=await file.length();}on FileSystemException{if(await file.exists())rethrow;}
    }
  }
  return (posters:length,database:await database.exists()?await database.length():0);
}
