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
    final terms=<String>{};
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
