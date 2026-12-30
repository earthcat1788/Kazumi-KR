import 'package:html/parser.dart' as html;
import 'episode_match.dart';
import 'subtitle_language.dart';

Uri? subdlPage(String input){
  final u=Uri.tryParse(input.trim());
  if(u==null||u.scheme!='https'||u.host!='subdl.com'||u.userInfo.isNotEmpty||u.port!=443||
    !RegExp(r'^/s/info/[a-zA-Z0-9_-]+/[a-zA-Z0-9_-]+/?$').hasMatch(u.path))return null;
  return Uri.https('subdl.com',u.path);
}

typedef MobileFile=({String label,String url});
({String lang,List<MobileFile> files}) mobileFiles(String page,int season,int episode){
  final doc=html.parse(page);
  final heading='${doc.querySelector("title")?.text??""} ${doc.querySelectorAll("h3").map((n)=>n.text).join(" ")}';
  final language=RegExp(r'(?:^|\bDownload\s+)([a-zA-Z() /-]{2,45}?)\s+Subtitles?\b',caseSensitive:false)
      .firstMatch(heading.trim())?[1];
  final lang=subtitleLanguage(language?.replaceFirst(RegExp(r'^Download\s+',caseSensitive:false),''));
  final found=<MobileFile>[];
  final seen=<String>{};
  for(final a in doc.querySelectorAll('a[href]')){
    final uri=Uri.tryParse(a.attributes['href']??'');
    if(uri==null||uri.scheme!='https'||uri.host!='dl.subdl.com'||uri.userInfo.isNotEmpty||
      uri.port!=443||!uri.path.startsWith('/subtitle/'))continue;
    final label=a.text.replaceAll(RegExp(r'\s+'),' ').trim();
    if(!RegExp(r'\.(?:ass|ssa|srt|vtt|smi|sami)',caseSensitive:false).hasMatch(label))continue;
    final sn=seasonOf(label);
    if(sn!=null&&sn!=0&&sn!=season)continue;
    final number=episodeOf(label);
    final fileNumber=episodeOf(label.replaceFirst(RegExp(r'S\d+E\d+',caseSensitive:false),''));
    if(number!=episode||fileNumber!=null&&fileNumber!=episode)continue;
    if(!seen.add(label.toLowerCase()))continue;
    found.add((label:label,url:uri.toString()));
  }
  return (lang:lang,files:found);
}
