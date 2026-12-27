part of 'subtitles.dart';

String _importKey(BangumiItem work,int episode){
  final id=work.id>0?work.id.toString():LocalKo.hash('${work.name}|${work.nameCn}|${work.airDate}');
  return 'file.$id.$episode';
}

class _Imported {
  final String title;
  final String text;
  const _Imported(this.title,this.text);
  static Future<_Imported?> read(String key)async{
    try{
      final data=await SubtitleStore.read(key);
      return data==null?null:_Imported(data.title,data.text);
    }catch(_){return null;}
  }
  Future<void> save(String key)=>SubtitleStore.save(key,title,text);
  Future<void> apply(Player p)async{
    final mode=modeOf(p);
    final previous=mode.manual;
    mode.manual=true;
    try{
      final ko=RegExp('[가-힣]').hasMatch(text);
      await p.setSubtitleTrack(SubtitleTrack.data(text,title:title,language:ko?'ko':null));
      mode.value=false;
    }catch(_){
      mode.manual=previous;
      rethrow;
    }
  }
}
