part of 'subtitles.dart';

// Integer tenths avoid accumulated rounding errors when tapping repeatedly.
String _syncKey(BangumiItem work,int episode)=>
    'ko.sync.${work.id>0?work.id:LocalKo.hash(work.name+work.nameCn)}.$episode';

int _syncValue(String key)=>(Ko.prefs?.getInt(key)??0).clamp(-3000,3000).toInt();
String _seconds(int ticks)=>(ticks/10).toStringAsFixed(1);
String _syncLabel(int ticks)=>'${ticks>0?"+":""}${_seconds(ticks)}초';

Future<void> _setDelay(Player p,int ticks)async{
  final native=p.platform as NativePlayer;
  await native.setProperty('sub-delay',_seconds(ticks));
}

Future<void> _restoreDelay(Player p,BangumiItem work,int episode)async{
  try{await _setDelay(p,_syncValue(_syncKey(work,episode)));}catch(_){}
}

Future<void> showSubtitleSync(BuildContext context,Player? p,BangumiItem work,int episode)async{
  if(p==null)return;
  final key=_syncKey(work,episode);
  var ticks=_syncValue(key);
  String? url()=>p.state.playlist.medias.isEmpty?null:p.state.playlist.medias.first.uri;
  final initial=url();
  var updates=Future<void>.value();
  String? error;
  await showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,
    barrierColor:Colors.transparent,
    builder:(ctx)=>StatefulBuilder(builder:(c,refresh){
      void change(int next){
        if(url()!=initial){Navigator.pop(ctx);return;}
        refresh((){ticks=next.clamp(-3000,3000).toInt();error=null;});
        final value=ticks;
        updates=updates.then((_)async{
          if(url()!=initial)return;
          try{
            await _setDelay(p,value);
            await Ko.prefs?.setInt(key,value);
          }catch(_){
            if(c.mounted&&ticks==value)refresh((){
              ticks=_syncValue(key);
              error='이 플레이어에서 싱크를 조절하지 못했습니다.';
            });
          }
        });
      }
      Widget step(int n)=>Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),
        child:FilledButton.tonal(style:FilledButton.styleFrom(padding:EdgeInsets.zero),
          onPressed:()=>change(ticks+n),child:FittedBox(child:Text(_syncLabel(n))))));
      return SafeArea(top:false,child:SingleChildScrollView(child:Padding(
        padding:const EdgeInsets.fromLTRB(12,4,12,10),
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          Row(children:[
            Expanded(child:Text('자막 싱크 · ${episode}화   ${_syncLabel(ticks)}',style:Theme.of(c).textTheme.titleMedium)),
            TextButton(onPressed:()=>change(0),child:const Text('초기화')),
            IconButton(tooltip:'닫기',onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close)),
          ]),
          Text(error??'− 자막을 앞당기기         + 자막을 늦추기',style:Theme.of(c).textTheme.bodySmall),
          Row(children:[step(-5),step(-1),step(1),step(5)]),
        ]))));
    }));
}
