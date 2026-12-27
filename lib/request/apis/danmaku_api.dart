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
      .then((json)=>jsonDecode(json)['items'] as Map);
  static final _fallback=<int,int>{};

  static Future<int> getDanDanBangumiIDByBgmBangumiID(int bgmBangumiID) async {
    int? first;
    try{first=(await _catalog)['$bgmBangumiID']?[0] as int?;}catch(_){}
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
      final eps=await GamerData.episodes(-bangumiID);
      return DanmakuEpisodeResponse(bangumiId:bangumiID,success:true,errorCode:0,errorMessage:'',
        episodes:[for(final n in (eps.keys.toList()..sort()))DanmakuEpisode(episodeId:-eps[n]!,episodeTitle:'${n}화')]);
    }
    final path = ApiEndpoints.dandanAPIInfo + bangumiID.toString();
    final endPoint = ApiEndpoints.dandanAPIDomain + path;
    final jsonData = await _client.get(endPoint);
    return DanmakuEpisodeResponse.fromJson(jsonData);
  }

  // v2 episode search avoids the anime search's 25-result cap.
  // Fetch full episode lists separately; search results can truncate them.
  static Future<DanmakuSearchResponse> searchAnimes(String title) async {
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
        for(final row in (await _catalog).values.whereType<List>()){
          if(row.skip(1).any((n)=>norm(n as String).contains(q))&&seen.add(row.first as int)){
            results.add(DanmakuSearchAnime(animeId:-(row.first as int),animeTitle:row[1],typeDescription:'Gamer'));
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
    final sn=episode==1?first:(await GamerData.episodes(first))[episode];
    if(sn==null)return [];
    return _gamerComments(sn);
  }

  static Future<List<DanmakuEntry>> getDanDanmakuByEpisodeID(int episodeID) =>
      episodeID<0?_gamerComments(-episodeID):_getComments(episodeID.toString());

  static Future<List<DanmakuEntry>> _gamerComments(int sn)async{
    final rows=await GamerData.comments(sn);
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
