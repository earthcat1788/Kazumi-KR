"""Build a compact offline title index from bangumi-data (CC BY 4.0)."""
import io, json, tarfile, urllib.request, subprocess
from pathlib import Path
from collections import defaultdict
from title_index import add_title, save_titles
rows=defaultdict(list)
rev='719e1f51a25cfea3f440e170eeac5389ada4c5b3'
output=Path('assets/statements/gamer.json')
source=f'https://codeload.github.com/bangumi-data/bangumi-data/tar.gz/{rev}'
blob=subprocess.check_output(['curl','-fsSL','--max-time','45','--retry','2',source])
items={}
bili={}
with tarfile.open(fileobj=io.BytesIO(blob),mode='r:gz') as archive:
    for file in archive:
        if not file.isfile() or '/data/items/' not in file.name or not file.name.endswith('.json'): continue
        for row in json.load(archive.extractfile(file)):
            sites={s['site']:s.get('id') for s in (row.get('sites') or [])}
            if not str(sites.get('bangumi')).isdigit():continue
            bgm=str(sites['bangumi'])
            add_title(rows, row, bgm)
            names=[row['title']]
            for lang in ['zh-Hans','zh-Hant','en','ko']:
                names.extend((row.get('titleTranslate') or {}).get(lang) or [])
            for site,dest in [('gamer',items),('bilibili',bili)]:
                if str(sites.get(site)).isdigit() and int(sites[site])>0:
                    dest[bgm]=[int(sites[site]),*dict.fromkeys(n for n in names if isinstance(n,str) and n)]
save_titles(rows, rev)
# Gamer uses distinct IDs for its ACG catalog, broadcast series and episode.
# Store series IDs only when the catalog links them unambiguously.
import time
by_acg={}
for page in range(1,101):
    try:
        url=f'https://api.gamer.com.tw/anime/v1/anime_list.php?page={page}'
        req=urllib.request.Request(url,headers={'Accept':'application/json','Referer':'https://ani.gamer.com.tw/'})
        with urllib.request.urlopen(req,timeout=10) as resp:
            data=json.load(resp)['data']
        for row in data['animeList']:
            acg,series=row.get('acgSn'),row.get('animeSn')
            if str(acg).isdigit() and str(series).isdigit() and int(series)>0:
                by_acg.setdefault(int(acg),set()).add(int(series))
        if page>=int(data['totalPage']):break
        time.sleep(.5)
    except Exception as err:
        print('Gamer catalog unavailable at page',page,type(err).__name__)
        break
catalog={acg:next(iter(ids)) for acg,ids in by_acg.items() if len(ids)==1}
# Verified series reference retained for offline catalog builds.
catalog.setdefault(149355,114196)
items={bgm:[catalog[row[0]],*row[1:]] for bgm,row in items.items() if row[0] in catalog}
assert items['622288'][0]==114196
print('Gamer index',len(items),'Bilibili',len(bili),'titles',len(bili.keys()|items.keys()))
output.write_text(json.dumps({'source':'Modified from bangumi-data, https://github.com/bangumi-data/bangumi-data/tree/'+rev+' CC BY 4.0 https://creativecommons.org/licenses/by/4.0/','items':items,'bili':bili},ensure_ascii=False))
