import 'subtitle_language.dart';

// Positive episode evidence only. A season number alone is never an episode.
int? episodeOf(String text){
  for(final re in [
    RegExp(r's\d{1,2}[ ._-]*e(?:p)?[ ._-]*(\d{1,4})(?!\d)',caseSensitive:false),
    RegExp(r'(?:\be(?:p(?:isode)?)?[ ._-]*|第\s*)(\d{1,4})(?!\d|[.][0-9]|\s*(?:期|季|クール|部|シーズン))',caseSensitive:false),
    RegExp(r'(?:^|[^0-9])(\d{1,4})\s*[화話集话]'),
    RegExp(r'^(?:\[.*?\]\s*)?(\d{1,3})(?:\.(?:srt|ass|ssa|vtt|smi|sami))?$',caseSensitive:false),
    RegExp(r'(?:\s-\s*|\[)(\d{1,3})(?:v\d+)?(?:\]|\s|\.|$)',caseSensitive:false),
    RegExp(r'\b\d{1,2}x(\d{1,3})\b',caseSensitive:false),
  ]){
    final match=re.firstMatch(text.trim());
    if(match!=null)return int.tryParse(match[1]!);
  }
  return null;
}

int? seasonOf(String text){
  final m=RegExp(
    r'(?:^|[^a-z0-9])s(?:eason)?[ ._-]*(\d{1,2})(?=[ ._-]*ep?\d|[^a-z0-9]|$)'
    r'|(?:시즌|シーズン)\s*(\d{1,2})(?!\d)'
    r'|(?:^|[^\d])(?:第|제)?\s*(\d{1,2})\s*(?:[期季]|기(?![가-힣])|(?:st|nd|rd|th)\s*(?:season|シーズン))'
    r'|\b(\d{1,2})x\d{1,3}\b',caseSensitive:false).firstMatch(text);
  return m==null?null:int.tryParse(m.groups([1,2,3,4]).whereType<String>().single);
}

// Keep old cache keys stable, even for titles whose season is now recognized.
int storedSeasonOf(String text){
  final m=RegExp(r'(?:\bs(?:eason)?[ ._-]*|第\s*)(\d{1,2})(?=[ ._-]*e\d|[ ._-]|季|期|$)|\b(\d{1,2})x\d{1,3}\b',caseSensitive:false).firstMatch(text);
  return int.tryParse(m?[1]??m?[2]??RegExp(r'(?:第|season\s*)(\d+)',caseSensitive:false).firstMatch(text)?[1]??'')??1;
}

typedef SubFile=({String path,String name,String language,bool exact});
List<SubFile> subFiles(Map row,int season,int episode,String lang,{bool movie=false,bool requireLanguage=false}){
  int? numOf(dynamic value)=>int.tryParse('$value');
  final out=<SubFile>[];
  final files=row['unpack_files'];
  final parent=(row['release_name']??row['name']??'').toString();
  final pack=row['full_season']==true||row['full_season']==1;
  final first=numOf(row['episode_from']),last=numOf(row['episode_end']);
  final range=first!=null&&last!=null&&last>first;
  final children=!movie&&files is List&&files.isNotEmpty;
  for(final file in children?(files as List):[row]){
    if(file is! Map)continue;
    final path=file['url']?.toString()??'';
    if(!path.startsWith('/subtitle/')||path.contains('..'))continue;
    final raw = [file['lang'],file['language'],row['lang'],row['language']]
        .where((v)=>v!=null && v.toString().trim().isNotEmpty).firstOrNull;
    if(raw==null&&requireLanguage)continue;
    final language=subtitleLanguage(raw,fallback:lang.isEmpty?'und':lang);
    if(lang.isNotEmpty&&language!=lang)continue;
    final fileName=(file['name']??'').toString();
    if(RegExp(r'\.(txt|nfo|url|exe|jpg|png)$',caseSensitive:false).hasMatch(fileName))continue;
    final release=(file['release_name']??'').toString();
    final label={if(children)parent,release,if(children||release.isEmpty)fileName}..remove('');
    var exact=movie;
    if(!movie){
      final seasons=[numOf(file['season']),numOf(row['season']),seasonOf(fileName),seasonOf(release),seasonOf(parent)];
      final uncertain=seasons.contains(0)&&season!=0;
      if(seasons.any((s)=>s!=null&&s!=season&&s!=0))continue;
      if(uncertain)label.add('S00 · 시즌 확인');
      if(!children&&(range||pack)){
        if(range&&(episode<first||episode>last))continue;
        label.add('시즌 묶음');
      }else{
        final numbers=[numOf(file['episode']),episodeOf(fileName),if(!children||release!=parent)episodeOf(release),if(!children)first,if(!children)last].whereType<int>().where((n)=>n>0);
        if(numbers.any((n)=>n!=episode))continue;
        if(children&&numbers.isEmpty)continue;
        if(uncertain&&numbers.isEmpty)continue;
        exact=numbers.isNotEmpty&&!uncertain&&(season==1||seasons.contains(season));
      }
    }
    out.add((path:path,name:label.isEmpty?path:label.join(' · '),language:language,exact:exact&&language!='und'));
  }
  return out;
}
