import 'bili_comments.dart';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:kazumi/utils/dandan_credentials.dart';
import 'gamer_data.dart';
import 'package:kazumi/modules/danmaku/danmaku_ch_convert.dart';
import 'package:kazumi/modules/danmaku/danmaku_episode_response.dart';
import 'package:kazumi/modules/danmaku/danmaku_module.dart';
import 'package:kazumi/modules/danmaku/danmaku_search_response.dart';
import 'package:kazumi/request/clients/danmaku_client.dart';
import 'package:kazumi/request/config/api_endpoints.dart';
import 'package:kazumi/services/logging/logger.dart';
import 'package:kazumi/services/storage/storage.dart';

class DanmakuApi {
  static final DanmakuClient _client = DanmakuClient.instance;

  // Negative series IDs identify Gamer video SNs. Keep namespaces separate.
  static final _catalog=rootBundle.loadString('assets/statements/gamer.json')
      .then((json)=>jsonDecode(json) as Map);
  static final _secondary=<int,int>{};
  static bool _bili(int id)=>id<=-BiliComments.offset;
  static Future<Map<int,int>> _episodes(int sn)=>sn>=BiliComments.offset?BiliComments.episodes(sn-BiliComments.offset):GamerData.episodes(sn);
  static final _fallback=<int,int>{};

  static Future<int> getDanDanBangumiIDByBgmBangumiID(int bgmBangumiID) async {
    int? first;
    try{
      final catalog=await _catalog;
      first=catalog['items']['$bgmBangumiID']?[0] as int?;
      final media=catalog['bili']['$bgmBangumiID']?[0] as int?;
      if(media!=null){
        if(first!=null)_secondary[first]=BiliComments.offset+media;
        first??=BiliComments.offset+media;
      }
    }catch(_){}
    if(hasDandan){
      try{
        final id=await _lookup(bgmBangumiID);
        if(id>0){
          if(first!=null)_fallback[id]=first;
          return id;
        }
      }catch(_){if(first==null)rethrow;}
    }
    if(first==null)throw StateError('No configured screen comment provider for this title');
    return -first;
  }

  static Future<int> _lookup(int bgmBangumiID) async {
    final path = ApiEndpoints.formatUrl(
      ApiEndpoints.dandanAPIInfoByBgmBangumiId,
      [bgmBangumiID],
    );
    final endPoint = ApiEndpoints.dandanAPIDomain + path;
    final jsonData = await _client.get(endPoint);
    return DanmakuEpisodeResponse.fromJson(jsonData).bangumiId;
  }

  static Future<DanmakuEpisodeResponse> getDanDanEpisodesByDanDanBangumiID(
    int bangumiID,
  ) async {
    if(bangumiID<0){
      final eps=await _episodes(-bangumiID);
      return DanmakuEpisodeResponse(bangumiId:bangumiID,success:true,errorCode:0,errorMessage:'',
        episodes:[for(final n in (eps.keys.toList()..sort()))DanmakuEpisode(episodeId:-eps[n]!-(_bili(bangumiID)?BiliComments.offset:0),episodeTitle:'${n}화')]);
    }
    final path = ApiEndpoints.dandanAPIInfo + bangumiID.toString();
    final endPoint = ApiEndpoints.dandanAPIDomain + path;
    final jsonData = await _client.get(endPoint);
    return DanmakuEpisodeResponse.fromJson(jsonData);
  }

  // v2 episode search avoids the anime search's 25-result cap.
  // Fetch full episode lists separately; search results can truncate them.
  static Future<DanmakuSearchResponse> searchAnimes(String title,{int? currentId}) async {
    final results=<DanmakuSearchAnime>[];
    bool more=false;
    if(hasDandan){
      try{
        final res=await _searchDandan(title);
        results.addAll(res.animes);
        more=res.hasMore;
      }catch(_){}
    }
    String norm(String t)=>t.toLowerCase().replaceAll(RegExp(r'[^a-z0-9가-힣ぁ-ヿ一-龥]'),'');
    final q=norm(title);
    if(q.isNotEmpty){
      final seen=<int>{};
      try{
        final catalog=await _catalog;
        for(final source in ['items','bili']){
          final bili=source=='bili';
          final rows=catalog[source] as Map;
          final current=rows['$currentId'];
          if(current is List){
            final id=(current.first as int)+(bili?BiliComments.offset:0);
            seen.add(id);
            results.add(DanmakuSearchAnime(animeId:-id,animeTitle:current[1],typeDescription:bili?'Bilibili':'Gamer'));
          }
          for(final row in rows.values.whereType<List>()){
          final id=(row.first as int)+(bili?BiliComments.offset:0);
          if(row.skip(1).any((n)=>norm(n as String).contains(q))&&seen.add(id)){
            results.add(DanmakuSearchAnime(animeId:-id,animeTitle:row[1],typeDescription:bili?'Bilibili':'Gamer'));
          }
          }
        }
      }catch(_){if(results.isEmpty)rethrow;}
    }
    return DanmakuSearchResponse(animes:results,hasMore:more);
  }

  static Future<DanmakuSearchResponse> _searchDandan(String title)async{
    final endPoint =
        ApiEndpoints.dandanAPIDomain + ApiEndpoints.dandanAPISearchEpisodes;
    final jsonData = await _client.get(
      endPoint,
      queryParameters: {'anime': title, 'v2': 'true'},
    );
    return DanmakuSearchResponse.fromJson(jsonData);
  }

  static Future<List<DanmakuEntry>> getDanDanmaku(
    int bangumiID,
    int episode,
  ) async {
    if (bangumiID == 0) {
      return [];
    }
    final first=bangumiID<0?-bangumiID:_fallback[bangumiID];
    if(bangumiID>0){
      try{
        final list=await _getComments('$bangumiID${episode.toString().padLeft(4, '0')}');
        if(list.isNotEmpty||first==null)return list;
      }catch(_){if(first==null)rethrow;}
    }
    if(first==null||episode<1)return [];
    for(final source in [first,if(_secondary.containsKey(first))_secondary[first]!]){
      try{
        final bili=source>=BiliComments.offset;
        final sn=episode==1&&!bili?source:(await _episodes(source))[episode];
        if(sn==null)continue;
        final rows=await _gamerComments(sn+(bili?BiliComments.offset:0));
        if(rows.isNotEmpty)return rows;
      }catch(_){if(source!=first||!_secondary.containsKey(first))rethrow;}
    }
    return [];
  }

  static Future<List<DanmakuEntry>> getDanDanmakuByEpisodeID(int episodeID) =>
      episodeID<0?_gamerComments(-episodeID):_getComments(episodeID.toString());

  static Future<List<DanmakuEntry>> _gamerComments(int sn)async{
    final rows=sn>=BiliComments.offset?await BiliComments.comments(sn-BiliComments.offset):await GamerData.comments(sn);
    return rows.map(DanmakuEntry.fromJson).toList();
  }

  static Future<List<DanmakuEntry>> _getComments(String episodeID) async {
    final endPoint =
        '${ApiEndpoints.dandanAPIDomain}${ApiEndpoints.dandanAPIComment}$episodeID';
    final conversion = DanmakuChConvert.fromValue(
      GStorage.getSetting(SettingsKeys.danmakuChConvert),
    );
    KazumiLogger().i('Danmaku: final request URL $endPoint');
    final jsonData = await _client.get(
      endPoint,
      queryParameters: {
        'withRelated': 'true',
        'chConvert': conversion.value.toString(),
      },
    );
    final List<dynamic> comments = jsonData['comments'];
    return [for (final comment in comments) DanmakuEntry.fromJson(comment)];
  }
}
