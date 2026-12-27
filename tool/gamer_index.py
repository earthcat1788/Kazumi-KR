"""Build a compact offline title index from bangumi-data (CC BY 4.0)."""
import io, json, tarfile, urllib.request, subprocess
from pathlib import Path
rev='719e1f51a25cfea3f440e170eeac5389ada4c5b3'
output=Path('assets/statements/gamer.json')
source=f'https://codeload.github.com/bangumi-data/bangumi-data/tar.gz/{rev}'
blob=subprocess.check_output(['curl','-fsSL','--max-time','45','--retry','2',source])
items={}
with tarfile.open(fileobj=io.BytesIO(blob),mode='r:gz') as archive:
    for file in archive:
        if not file.isfile() or '/data/items/' not in file.name or not file.name.endswith('.json'): continue
        for row in json.load(archive.extractfile(file)):
            sites={s['site']:s.get('id') for s in row.get('sites',[])}
            if not all(str(sites.get(k)).isdigit() for k in ['bangumi','gamer']): continue
            bgm=str(sites['bangumi'])
            names=[row['title']]
            for lang in ['zh-Hans','zh-Hant','en','ko']:
                names.extend(row.get('titleTranslate',{}).get(lang,[]))
            if bgm=='622288': names.append('FX 전사 쿠루미')
            items[bgm]=[int(sites['gamer']),*dict.fromkeys(n for n in names if n)]
assert len(items)>500 and items['622288'][0]==149355
print('Gamer index',len(items))
output.write_text(json.dumps({'source':'Modified from bangumi-data, https://github.com/bangumi-data/bangumi-data/tree/'+rev+' CC BY 4.0 https://creativecommons.org/licenses/by/4.0/','items':items},ensure_ascii=False))
