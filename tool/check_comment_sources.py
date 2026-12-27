"""Check public comment-service schemas without logging any user comments or credentials."""
import json,urllib.request,urllib.parse
def schema(v,depth=0):
    if depth>6:return type(v).__name__
    if isinstance(v,list):return [schema(v[0],depth+1)] if v else []
    if isinstance(v,dict):return {k:schema(x,depth+1) if isinstance(x,(list,dict)) else x if k in ['animeSn','videoSn','acgSn','volume','sn','anime_sn','video_sn','acg_sn','title','message','code'] else type(x).__name__ for k,x in list(v.items())[:70]}
    return type(v).__name__

def fetch(path,params):
    url='https://api.gamer.com.tw/'+path+'?'+urllib.parse.urlencode(params)
    try:
        req=urllib.request.Request(url,headers={'Accept':'application/json','Referer':'https://ani.gamer.com.tw/'})
        res=json.load(urllib.request.urlopen(req,timeout=8))
        if 'anime_list' in path:
            rows=res['data']['animeList']
            print(path,params,res['data']['totalPage'],len(rows),rows[0]['title'])
        elif 'danmu' in path:
            print(path,params,len(res['data']['danmu']))
        else:print(path,params,str(schema(res))[:2500])
    except Exception as e:print(path,str(e)[:120])
fetch('anime/v1/video.php',{'videoSn':51705})
fetch('anime/v1/danmu.php',{'videoSn':51705,'geo':'TW,HK'})
fetch('anime/v1/anime_list.php',{'keyword':'FX 戰士久留美'})
fetch('mobile_app/anime/v3/video.php',{'anime_sn':114196})
fetch('mobile_app/anime/v3/video.php',{'acg_sn':149355})
fetch('anime/v1/video.php',{'acgSn':149355})
fetch('anime/v1/anime_list.php',{'page':2})
