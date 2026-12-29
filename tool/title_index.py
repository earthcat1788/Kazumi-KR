"""Build an offline index from the same pinned archive as the comment catalog."""
from pathlib import Path
import json, re

def add_title(rows, row, bgm):
    name = (row.get('title') or '').strip()
    if not name:
        return
    paths = {s.get("id", "") for s in row.get("sites", []) if s.get("site") == "tmdb"}
    paths = {x for x in paths if isinstance(x,str) and re.fullmatch(
        r'(?:tv/[1-9]\d*(?:/season/\d+(?:/episode/[1-9]\d*)?)?|movie/[1-9]\d*)', x)}
    rows[bgm].append((name, (row.get("begin") or "")[:10],
                      row.get("officialSite") or "", next(iter(paths)) if len(paths)==1 else ""))

def save_titles(rows, rev):
    result={}
    for key, candidates in rows.items():
        # Avoid picking a random season when multiple broadcast entries share a subject.
        unique = set(candidates)
        if len(unique)==1:
            result[key]=list(unique.pop())
        elif len({r[3] for r in unique})==1 and candidates[0][3]:
            result[key]=["","","",candidates[0][3]]
    assert result['624085'][3]=='tv/312850'
    out=Path('assets/statements/ko_index.json')
    data={'source':'Adapted from https://github.com/bangumi-data/bangumi-data/tree/'+rev+
          ' under CC BY 4.0 https://creativecommons.org/licenses/by/4.0/', 'rows':result}
    out.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':'),sort_keys=True))
    print('Korean title index',len(result),'TMDB links',sum(bool(row[3]) for row in result.values()))
