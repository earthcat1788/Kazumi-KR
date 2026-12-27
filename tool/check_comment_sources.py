"""Report public API availability without logging comment text or credentials."""
import json
import urllib.parse
import urllib.request

def get(path, **params):
    url='https://api.gamer.com.tw/'+path+'?'+urllib.parse.urlencode(params)
    req=urllib.request.Request(url, headers={'Accept':'application/json','Referer':'https://ani.gamer.com.tw/'})
    with urllib.request.urlopen(req,timeout=10) as response:
        return json.load(response)['data']

try:
    series=get('mobile_app/anime/v3/video.php',anime_sn=114196)['anime']
    episodes={int(e['volume']):int(e['video_sn']) for e in series['volumes']['0'] if str(e['volume']).isdigit()}
    if str(series['acg_sn'])!='149355' or episodes.get(1)!=51705:
        raise ValueError('Unexpected mapping')
    for ep in (1,2):
        rows=get('anime/v1/danmu.php',videoSn=episodes[ep],geo='TW,HK')['danmu']
        print('Gamer episode',ep,'video',episodes[ep],'comments',len(rows))
except Exception as exc:
    print('::warning::Gamer sample unavailable',type(exc).__name__)
