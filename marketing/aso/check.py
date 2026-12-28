# usage: python3 check.py meta.json
# {"locales": {"en-US": {"name": "", "subtitle": "", "keywords": "", "promo": ""}},
#  "cpps": [{"name": "", "locale": "en-US", "keywords": ["", ""]}]}
import json, re, sys, unicodedata as ud
d = json.load(open(sys.argv[1], encoding="utf-8")); L = d["locales"]; bad = 0
US = ["en-US","es-MX","pt-BR","fr-FR","ar","zh-Hans","zh-Hant","ko","ru","vi"]
STORES = {"US": US, "Canada": ["en-CA","fr-CA"], "Australia/NZ": ["en-AU","en-GB"]}
def words(s): return [w for w in re.split(r"[\s,:;.&|/()\-–—!?]+", re.sub(r"\b[dl]['’]", "", s.casefold())) if w]
def plain(w): return "".join(c for c in ud.normalize("NFD", w) if not ("\u0300" <= c <= "\u036f"))
def stem(w, loc):
    w = plain(w)
    return w[:-1] if loc[:2] in ("en","es","pt","fr") and len(w) > 4 and w.endswith("s") and not w.endswith("ss") else w
def say(kind, msg):
    global bad; bad += kind == "FIX"; print(f"{kind:5} {msg}")
SMALL = set("a an and by for in of on or the to with your de del el en la las los para por con tu y da do dos das com e o os as seu le les des du et pour vos votre un une une um uma".split())
bags = {}
for loc, m in L.items():
    k = m.get("keywords", "")
    print(f"\n{loc}: name {len(m['name'])}/30, subtitle {len(m['subtitle'])}/30, keywords {len(k)}/100 ({len(k.encode())} bytes)")
    for f, lim in (("name", 30), ("subtitle", 30), ("keywords", 100), ("promo", 170)):
        if len(m.get(f, "")) > lim: say("FIX", f"{f} is {len(m[f])}, limit {lim}")
        if f != "promo" and not m.get(f): say("FIX", f"{f} is empty")
        if re.search(r"[$€£¥]|#\s?1|\b(best|free)\b", m.get(f, ""), re.I): say("CHECK", f"price or claim wording in {f}")
    if len(k) <= 100 < len(k.encode()): say("CHECK", "over 100 bytes: confirm in App Store Connect")
    if len(k) < 85: say("CHECK", f"{100 - len(k)} characters unused in keywords")
    if re.search(r",\s|\s,|,,|^,|,$", k): say("FIX", "stray space or comma in keywords")
    seen = {}
    for f in ("name", "subtitle", "keywords"):
        for w in words(m.get(f, "")):
            s = stem(w, loc)
            if s in SMALL: continue
            if s in seen: say("CHECK", f"'{w}' in {f} may repeat {seen[s]}")
            seen.setdefault(s, f)
    for t in k.split(","):
        if 0 < len(t) <= 2: say("CHECK", f"'{t}' is two characters or fewer")
        if t.casefold() in ("app", "free", "the", "and", "best"): say("FIX", f"'{t}' wastes space")
    bags[loc] = set(seen)
print()
for store, locs in STORES.items():
    have = [l for l in locs if l in bags]
    for i, a in enumerate(have):
        for b in have[i+1:]:
            both = bags[a] & bags[b]
            if both: say("NOTE", f"{store}: {a} and {b} share {sorted(both)} (fine for the brand or to complete a phrase)")
used = {}
for c in d.get("cpps", []):
    if len(c.get("promo", "")) > 170: say("FIX", f"page '{c['name']}': promo over 170")
    field = {t.strip().casefold() for t in L[c["locale"]]["keywords"].split(",")}
    for t in map(str.casefold, c["keywords"]):
        if t not in field: say("FIX", f"page '{c['name']}': '{t}' is not in the {c['locale']} keyword field")
        o = used.setdefault((c["locale"], t), c["name"])
        if o != c["name"]: say("FIX", f"'{t}' is on both '{o}' and '{c['name']}'")
print(f"\n{bad} to fix")
