"""Builds assets/geo/countries.json and assets/geo/regions.json from GeoNames
and Unicode CLDR files (run with the folder of downloaded raw files):

  python tool/build_geo.py <raw-dir> assets/geo

Raw files: countryInfo.txt, admin1CodesASCII.txt (as admin1.txt),
cities5000.txt, CLDR en/ar territories.json, and alt/<CC>.txt GeoNames
alternate names for Arab countries (for Arabic place names).

Each country gets its main regions: the governorates / states / provinces
(GeoNames admin level 1), biggest first. Countries with fewer than 6 of those
(e.g. the UK, Bahrain) get their 40 biggest cities instead.

countries.json: [[code, en, ar], ...]
regions.json:   {"JO": [[id, en, ar], ...], ...}   (ar is "" when unknown)
"""
import json
import os
import re
import sys

raw, out = sys.argv[1], sys.argv[2]
ARAB = set('JO PS SA AE KW QA BH OM YE IQ SY LB EG LY TN DZ MA MR SD SO DJ KM'.split())
arabic_ok = re.compile('^[ء-غف-يً-ْ \\-]+$')
AR_PREFIX = re.compile('^(محافظة|ولاية|منطقة|إمارة|امارة|لواء|شعبية|بلدية|إقليم|اقليم|جهة|مقاطعة|قضاء) +')

# Hand-checked names for Jordan's 12 governorates.
JO_FIX = {
    'Amman': 'عمّان', 'Zarqa': 'الزرقاء', 'Irbid': 'إربد', 'Balqa': 'البلقاء', 'Ajloun': 'عجلون',
    'Aqaba': 'العقبة', 'Mafraq': 'المفرق', 'Madaba': 'مادبا', 'Ma’an': 'معان', 'Jerash': 'جرش',
    'Tafielah': 'الطفيلة', 'Karak': 'الكرك',
}
EN_SUFFIX = re.compile(r' (Governorate|Province|Region|Municipality|Emirate)$')


def load_json(name, lang):
    d = json.load(open(os.path.join(raw, name), encoding='utf8'))
    return d['main'][lang]['localeDisplayNames']['territories']


en_names, ar_names = load_json('en_territories.json', 'en'), load_json('ar_territories.json', 'ar')

geo_countries = {}
for line in open(os.path.join(raw, 'countryInfo.txt'), encoding='utf8'):
    if line.startswith('#'):
        continue
    p = line.rstrip('\n').split('\t')
    if len(p) > 4:
        geo_countries[p[0]] = p[4]

admin1 = {}  # "JO.02" -> (gid, name)
for line in open(os.path.join(raw, 'admin1.txt'), encoding='utf8'):
    p = line.rstrip('\n').split('\t')
    if len(p) >= 4:
        admin1[p[0]] = (int(p[3]), p[1])

pop = {}      # "JO.02" -> people living in its 5000+ towns
cities = {}   # "JO" -> [(pop, gid, name)]
for line in open(os.path.join(raw, 'cities5000.txt'), encoding='utf8'):
    p = line.rstrip('\n').split('\t')
    gid, name, cc, a1, n = int(p[0]), p[1], p[8], p[10], int(p[14] or 0)
    pop[f'{cc}.{a1}'] = pop.get(f'{cc}.{a1}', 0) + n
    cities.setdefault(cc, []).append((n, gid, name))


def arabic_names(cc):
    """geonameid -> best Arabic name, from GeoNames alternate names."""
    path = os.path.join(raw, 'alt', f'{cc}.txt')
    best = {}
    if not os.path.exists(path):
        return best
    for line in open(path, encoding='utf8'):
        p = line.rstrip('\n').split('\t')
        if len(p) < 5 or p[2] != 'ar':
            continue
        name = AR_PREFIX.sub('', re.sub('[ً-ْٰ]', '', p[3]).strip())
        if not arabic_ok.match(name):
            continue
        gid, preferred = int(p[1]), p[4] == '1'
        if gid not in best or (preferred and not best[gid][1]):
            best[gid] = (name, preferred)
    return {k: v[0] for k, v in best.items()}


countries, regions = [], {}
for cc in sorted(geo_countries):
    if cc not in cities and not any(k.startswith(cc + '.') for k in admin1):
        continue
    en = en_names.get(cc) or geo_countries[cc]
    countries.append([cc, en, ar_names.get(cc) or en])
    ar = arabic_names(cc) if cc in ARAB else {}
    units = [(pop.get(k, 0), gid, name) for k, (gid, name) in admin1.items() if k.startswith(cc + '.')]
    if len(units) < 6:
        seen, units = set(), []
        for n, gid, name in sorted(cities.get(cc, []), reverse=True):
            if name not in seen:
                seen.add(name)
                units.append((n, gid, name))
        units = units[:40]
    units.sort(key=lambda u: (-u[0], u[2]))
    rows = []
    for _, gid, name in units:
        en_name = EN_SUFFIX.sub('', name)
        ar_name = JO_FIX.get(name, '') if cc == 'JO' else ''
        rows.append([gid, en_name, ar_name or ar.get(gid, '')])
    regions[cc] = rows

countries.sort(key=lambda c: c[1])
os.makedirs(out, exist_ok=True)
json.dump(countries, open(os.path.join(out, 'countries.json'), 'w', encoding='utf8'), ensure_ascii=False,
          separators=(',', ':'))
json.dump(regions, open(os.path.join(out, 'regions.json'), 'w', encoding='utf8'), ensure_ascii=False,
          separators=(',', ':'))
print(len(countries), 'countries,', sum(len(r) for r in regions.values()), 'regions')
