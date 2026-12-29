import 'title_catalog.dart';
part 'series.dart';
part 'direct_title.dart';
typedef TmdbFetch = Future<Map<String,dynamic>> Function(String path, Map<String,dynamic> params);

class KoreanMetadata {
  static String normalize(String s)=>s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9가-힣ぁ-ヿ一-龥]'),'');
  static const ichizon={
    'kind':'tv','tmdb':'56783','title':'학생회의 일존',
    'summary':'헤키요 학원은 인기투표로 학생회 임원을 뽑는다. 단 한 자리, 성적이 가장 뛰어난 학생에게 주어지는 우등생 특례를 빼고는. 스기사키 켄은 그 자리를 차지해 학생회의 유일한 남학생이 된다. 네 명의 여학생과 함께 꿈꾸던 학창 시절을 보내겠다는 켄. 하지만 학생회실에서는 오늘도 회의보다 엉뚱한 잡담과 장난이 먼저다.',
  };

  static String displayTitle(Map<String,String> data,String original,String fallback,{String translated=""}){
    final title=data['title']?.trim()??'';
    if(title.isNotEmpty)return title;
    final source=original.trim().isNotEmpty?original.trim():fallback.trim();
    final ko=translated.trim();
    if(source.isEmpty||source==ko||!RegExp('[가-힣]').hasMatch(ko))return source;
    return '$ko($source)';
  }

  static bool complete(Map<String,String> data)=>['title','summary'].every((k)=>RegExp('[가-힣]').hasMatch(data[k]??''));
  static bool known(int id,String name,int? year)=>id==2567||
    (year==2009&&normalize(name)=='生徒会の一存');

  static Map<String,String> readFields(Map row){
    final fields=<String,String>{};
    void add(Map r){
      for(final e in {'title':r['name']??r['title'],'summary':r['overview']}.entries){
        final value=e.value;
        if(value is String&&RegExp('[가-힣]').hasMatch(value))fields.putIfAbsent(e.key,()=>value.trim());
      }
    }
    add(row);
    final translations=row['translations'];
    if(translations is Map&&translations['translations'] is List){
      for(final tr in translations['translations']){
        if(tr is Map&&tr['iso_639_1']=='ko'&&tr['data'] is Map)add(tr['data']);
      }
    }
    final alternatives=row['alternative_titles'];
    if(alternatives is Map){
      final list=alternatives['results']??alternatives['titles'];
      if(list is List){
        for(final tr in list){
          if(tr is Map&&tr['iso_3166_1']=='KR')add(tr);
        }
      }
    }
    return fields;
  }

  static Future<Map<String,String>> load({
    required int id,required String name,required int? year,required List<String> aliases,
    required Map<String,String> cached, required TmdbFetch? fetch,
  })async{
    final pinned=known(id,name,year);
    final maken=id==21580||(year==2011&&normalize(name)=='マケン姫っ');
    final data=<String,String>{...cached};
    if(maken){
      if(data['tmdb']!='60732'||data['kind']!='tv'||data['revision']!='3')data.clear();
      data.addAll({'kind':'tv','tmdb':'60732','title':'마켄키!'});
    }
    if(pinned){
      if(data['tmdb']!='56783'||data['kind']!='tv'||data['revision']!='3')data.clear();
      data.addAll({'tmdb':'56783','kind':'tv','title':'학생회의 일존'});
    }
    if(complete(data)||fetch==null)return pinned?{...ichizon,...data}:data;
    try{
      if(data['tmdb']==null||!['movie','tv'].contains(data['kind'])){
        if(name.trim().isEmpty&&aliases.isEmpty)return {};
        final names={if(name.trim().isNotEmpty)name.trim(),...aliases.map((s)=>s.trim()).where((s)=>s.length>=3)}.take(12).toList();
        final valid=names.map(normalize).where((s)=>s.isNotEmpty).toSet();
        for(final q in names.take(3)){
          final response=await fetch('search/multi',{'query':q,'include_adult':false});
          final matches=<Map>[];
          for(final row in response['results'] as List){
            if(!['tv','movie'].contains(row['media_type']))continue;
            final original=normalize(row['original_name']??row['original_title']??'');
            final date=row['first_air_date']??row['release_date']??'';
            final localized=normalize(row['name']??row['title']??'');
            if(!valid.contains(original)&&!valid.contains(localized))continue;
            if(year!=null&&year>1900&&!date.startsWith('$year-'))continue;
            if(original!=normalize(name)&&(year==null||year<=1900))continue;
            matches.add(row as Map);
          }
          if(matches.length>1)return {};
          if(matches.isEmpty)continue;
          final row=matches.single;
          data.addAll({'tmdb':row['id'].toString(),'kind':row['media_type'] as String,...readFields(row)});
          break;
        }
      }
      if(data['tmdb']!=null&&data['season']==null&&!complete(data)){
        final details=await fetch('${data["kind"]}/${data["tmdb"]}',{'append_to_response':'translations,alternative_titles'});
        if(details['id'].toString()==data['tmdb']){
          data.addAll(readFields(details));
          data['revision']='3';
        }
      }
    }catch(_){
      // Keep usable values when offline. Incomplete entries are retried later.
    }
    if(maken)data['title']='마켄키!';
    if(pinned){
      data['title']='학생회의 일존';
      if(!complete(data))return {...ichizon,...data,'localSummary':'true'};
    }
    return data;
  }
}
