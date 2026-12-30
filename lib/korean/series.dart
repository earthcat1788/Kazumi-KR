part of 'tmdb.dart';

class SeriesName {
  final String base;
  final int? number;
  const SeriesName(this.base,this.number);

  // Builds up to 20520 appended a database offset to some display names.
  static String clean(String name) => name.trim().replaceFirst(
      RegExp(r'\s*[(（]\s*\d+\s*화\s*부터\s*[)）]$'), '').trim();

  static SeriesName parse(String name){
    final text=clean(name);
    final suffix=RegExp(r'\s*[-:：]?\s*[(（]?\s*(?:(?:season|시즌|シーズン)\s*(\d{1,2})|(?:第|제)?\s*(\d{1,2})\s*[期季기]|(\d{1,2})(?:st|nd|rd|th)\s*(?:season|シーズン)|\bs(\d{1,2}))\s*[)）]?$',caseSensitive:false).firstMatch(text);
    if(suffix==null||suffix.start==0)return SeriesName(text,null);
    final n=int.parse(suffix.groups([1,2,3,4]).whereType<String>().single);
    return n==0?SeriesName(text,null):SeriesName(text.substring(0,suffix.start).trim(),n);
  }

  String format(String title){
    final parsed=parse(title);
    if(number==null)return title;
    return '${parsed.base} ${number}기';
  }

  Future<Map<String,String>> lookup(TmdbFetch fetch,int? year)async{
    if(number==null||base.isEmpty||year==null||year<1901)return {};
    final response=await fetch('search/tv',{'query':base,'include_adult':false});
    final rows=(response['results'] as List).whereType<Map>().where((r)=>
      r['id'] is int&&KoreanMetadata.normalize(r['original_name']??'')==KoreanMetadata.normalize(base)&&
      (r['genre_ids'] as List?)?.contains(16)==true).toList();
    if(rows.length!=1)return {};
    final id=rows.single['id'];
    final details=await fetch('tv/$id',{'append_to_response':'translations,alternative_titles'});
    if(details['id']!=id||details['seasons'] is! List)return {};
    final seasons=(details['seasons'] as List).whereType<Map>().where((s)=>
      s['season_number']==number&&'${s["air_date"]}'.startsWith('$year-')).toList();
    if(seasons.length!=1)return {};
    final title=KoreanMetadata.readFields(details)['title']??KoreanMetadata.readFields(rows.single)['title'];
    final overview=seasons.single['overview'];
    return {'tmdb':'$id','kind':'tv','season':'$number',
      if(title!=null)'title':format(title),
      if(overview is String&&RegExp('[가-힣]').hasMatch(overview))'summary':overview};
  }

  String? koreanAlias(List<String> aliases){
    final options=<String>{};
    for(final alias in aliases){
      final parsed=parse(alias);
      if(parsed.number!=null&&parsed.number!=number)continue;
      if(RegExp('[가-힣]').hasMatch(parsed.base)&&!RegExp('[ぁ-ヿ一-龥]').hasMatch(parsed.base))options.add(format(alias.trim()));
    }
    return options.length==1?options.single:null;
  }

  String? linkedTitle(Map response){
    final pages=response['query']?['pages'];
    if(pages is! List||pages.length!=1)return null;
    final p=pages.single;
    if(p['ns']!=0||p['pageprops']?['disambiguation']!=null||p['langlinks'] is! List)return null;
    if(!(p['categories'] as List? ?? []).any((c)=>RegExp('アニメ|漫画|ライトノベル').hasMatch('${c["title"]}')))return null;
    for(final link in p['langlinks']){
      if(link['lang']!='ko')continue;
      final title='${link["title"]}'.replaceFirst(RegExp(r' \((만화|애니메이션|소설|라이트 노벨)\)$'),'');
      if(RegExp('[가-힣]').hasMatch(title)&&!title.contains(':'))return format(title);
    }
    return null;
  }
}
