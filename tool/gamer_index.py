"""Build a compact offline title index from bangumi-data (CC BY 4.0)."""
import io, json, tarfile, urllib.request, subprocess
from pathlib import Path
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
            names=[row['title']]
            for lang in ['zh-Hans','zh-Hant','en','ko']:
                names.extend((row.get('titleTranslate') or {}).get(lang) or [])
            for site,dest in [('gamer',items),('bilibili',bili)]:
                if str(sites.get(site)).isdigit() and int(sites[site])>0:
                    dest[bgm]=[int(sites[site]),*dict.fromkeys(n for n in names if isinstance(n,str) and n)]
assert len(items)>500 and items['622288'][0]==149355
print('Gamer index',len(items),'Bilibili',len(bili),'titles',len(bili.keys()|items.keys()))
output.write_text(json.dumps({'source':'Modified from bangumi-data, https://github.com/bangumi-data/bangumi-data/tree/'+rev+' CC BY 4.0 https://creativecommons.org/licenses/by/4.0/','items':items,'bili':bili},ensure_ascii=False))
