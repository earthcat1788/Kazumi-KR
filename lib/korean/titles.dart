part of 'ko.dart';

class KoTitles {
  static Future<String> localized(String path,String locale) async {
    final id='alias.$locale.$path';
    final saved=LocalKo.box?.get(id);
    if(saved!=null)return saved;
    if(Ko.key.isEmpty)return '';
    try{
      final r=await Ko.request(path,Ko.key,{'language':locale});
      final name=(r['name']??r['title']??'').toString().trim();
      if(name.isNotEmpty)LocalKo.put(id,name);
      return name;
    }catch(_){return '';}
  }

  static Future<List<String>> queries(String input)async{
    if(!RegExp('[가-힣]').hasMatch(input))return [input];
    final terms=<String>{...TitleService.search(input)};
    if(terms.isNotEmpty)return {...terms,input}.toList();
    final normalized=Ko.normalize(input);
    final saved=LocalKo.box?.get('lookup.$normalized');
    if(saved!=null)terms.addAll(jsonDecode(saved).cast<String>());
    if(Ko.key.isNotEmpty&&terms.isEmpty){
      try{
        for(final q in {input,input.replaceAll(RegExp(r'\s+'),'')}){
          final response=await Ko.request('search/multi',Ko.key,{'query':q,'include_adult':false});
          final rows=(response['results'] as List).where((r)=>
            ['tv','movie'].contains(r['media_type'])&&
            Ko.normalize(r['name']??r['title']??'').contains(normalized)).toList();
          int rank(dynamic r)=>(Ko.normalize(r['name']??r['title']??'')==normalized?4:0)+
            (r['original_language']=='ja'?2:0)+((r['genre_ids'] as List?)?.contains(16)==true?1:0);
          rows.sort((a,b)=>rank(b).compareTo(rank(a)));
          final top=rows.take(2).toList();
          final zh=await Future.wait([for(final r in top)localized('${r["media_type"]}/${r["id"]}','zh-CN')]);
          for(var i=0;i<top.length;i++){
            terms.add(zh[i]);
            terms.add(top[i]['original_name']??top[i]['original_title']??'');
          }
          terms.remove('');
          if(terms.isNotEmpty)break;
        }
      }catch(_){}
    }
    if(terms.isEmpty||!RegExp('[一-龥]').hasMatch(terms.first)||RegExp('[ぁ-ヿ]').hasMatch(terms.first)){
      try{
        final chinese=await Ko.bridge.invokeMethod<String>('translate',{'text':input,'code':'ko','target':'zh-Hans'}).timeout(const Duration(seconds:5));
        if(chinese!=null&&chinese.trim().isNotEmpty)return {chinese.trim(),...terms,input}.toList();
      }catch(_){}
    }
    return {...terms,input}.toList();
  }
}

class KoEpisode extends StatelessWidget{
  final String title;
  final String? subtitle;
  final Widget Function(String,String?) render;
  const KoEpisode(this.title,this.subtitle,this.render,{super.key});
  @override
  Widget build(BuildContext context)=>KoLabel(title,(main){
    final other=subtitle;
    if(other==null)return render(main,null);
    return KoLabel(other,(second)=>render(main,main==second?null:second),japanese:true);
  },japanese:RegExp('[ぁ-ヿ]').hasMatch(title));
}

String koreanEpisode(String input) {
  final text=input.trim();
  final number=RegExp(r'^(?:第\s*|EP(?:ISODE)?\.?\s*)?(\d{1,5}(?:\.\d+)?)\s*(?:集|话|話|回|화)?$',caseSensitive:false);
  String format(String n)=>'${n.replaceFirst(RegExp(r"^0+(?=\d)"),"")}화';
  final m=number.firstMatch(text);
  if(m!=null)return format(m[1]!);
  return text.replaceAllMapped(RegExp(r'第\s*(\d+(?:\.\d+)?)\s*[集话話回]'),(m)=>format(m[1]!));
}

class TitleFallback {
  static final _wiki=Dio(BaseOptions(followRedirects:false,connectTimeout:const Duration(seconds:3),
    receiveTimeout:const Duration(seconds:4),headers:{'User-Agent':'Kazumi-KR/2.5.2 (https://github.com/earthcat1788/Kazumi-KR)'}));
  static Future<void> _next=Future.value();
  static Future<String?> wiki(SeriesName series)async{
    final base=series.base;
    if(!RegExp('[ぁ-ヿ一-龥]').hasMatch(base)||base.contains('|')||base.contains(':'))return null;
    final key='jawiki.${LocalKo.hash(base)}';
    final prior=LocalKo.box?.get(key);
    if(prior!=null)return series.format(prior);
    final wait=_next;
    _next=wait.then((_)=>Future<void>.delayed(const Duration(milliseconds:500)));
    await wait;
    if(Ko.prefs?.getBool('ko.wiki')!=true)return null;
    final res=await _wiki.get<Map<String,dynamic>>('https://ja.wikipedia.org/w/api.php',queryParameters:{
      'action':'query','format':'json','formatversion':2,'titles':base,'redirects':1,
      'prop':'langlinks|categories|pageprops','lllang':'ko','cllimit':100,'ppprop':'disambiguation'});
    final title=SeriesName(base,null).linkedTitle(res.data??{});
    if(title!=null)LocalKo.put(key,title);
    return title==null?null:series.format(title);
  }

  static Future<void> details(BuildContext context,BangumiItem item,String current)async{
    final pending=Ko.metadata(item);
    final original=item.name.isEmpty?item.nameCn:item.name;
    final modify=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('작품명 정보'),scrollable:true,
      content:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        SelectableText(current,style:Theme.of(ctx).textTheme.titleMedium),
        if(original!=current)...[
          const SizedBox(height:16),
          Text('원제',style:Theme.of(ctx).textTheme.labelMedium),
          SelectableText(original),
        ],
        const Divider(height:26),
        FutureBuilder<Map<String,String>>(future:pending,builder:(context,snapshot){
          final data=snapshot.data??const <String,String>{};
          final source=!Ko.enabled('metadata')?'원문 표시 설정':
            data['titleSource']??(snapshot.connectionState!=ConnectionState.done?'조회 중…':
              current==original?'원문':'Apple 기기 번역');
          return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('제목 출처  ·  $source'),
            Text('Bangumi  ·  ${item.id}'),
            if(data['tmdb']!=null)Text('TMDB  ·  ${data['kind']}/${data['tmdb']}'
              "${data['season']==null?'':'  ·  시즌 ${data['season']}'}"),
            if(data['firstEpisode']!=null)Text("TMDB 시작 회차  ·  ${data['firstEpisode']}화"),
          ]);
        }),
        const SizedBox(height:12),
        const Text('제목을 길게 눌러 직접 수정할 수도 있습니다. 직접 입력한 제목이 가장 먼저 표시됩니다.'),
      ]),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기')),
        if(item.id>0)FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('제목 수정')),
      ]));
    if(modify==true&&context.mounted)await edit(context,item,current);
  }

  static Future<void> edit(BuildContext context,BangumiItem item,String current)async{
    if(item.id<=0)return;
    final key='ko.customTitle.${item.id}';
    var value=Ko.prefs?.getString(key)??'';
    final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('한국어 작품명 수정'),
      content:TextFormField(initialValue:value,autofocus:true,maxLength:260,maxLines:4,
        decoration:InputDecoration(hintText:current,helperText:'이 작품에만 저장됩니다.'),
        onChanged:(v)=>value=v),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,''),child:const Text('자동으로 되돌리기')),
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
        FilledButton(onPressed:(){if(value.trim().isNotEmpty)Navigator.pop(ctx,value.trim());},child:const Text('저장')),
      ]));
    if(result==null)return;
    if(result.isEmpty){await Ko.prefs?.remove(key);}else{await Ko.prefs?.setString(key,result);}
    Ko.refresh();
  }
}
