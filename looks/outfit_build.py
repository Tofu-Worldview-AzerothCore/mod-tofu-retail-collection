#!/usr/bin/env python3
"""Client files for the pets that are characters in clothes (looks/outfits.tsv and outfit_items.tsv): the Guild Pages, the Guild Heralds, and Rotten Little Helper.

Usage:
  python outfit_build.py looks --converter <wow-mod-retail-creatures> --cache DIR --extra <stock CreatureDisplayInfoExtra.dbc> --displays <CreatureDisplayInfo.dbc> --out DIR
  python outfit_build.py items <ItemDisplayInfo.dbc in> <ItemDisplayInfo.dbc out>

`looks` writes to DIR the two display tables (the given CreatureDisplayInfo.dbc plus our five rows, and CreatureDisplayInfoExtra.dbc plus one row for each), the painted clothes texture of each (bake_fdid: a retail file data ID, or the file name of a stock 3.3.5a BakeName, which is used as it is), and the Heralds' helms, shoulders, and cape textures converted from retail; DIR/tables.txt and DIR/data.txt list them as sources for the client patches' assemble.py (tables for patch-z, data for patch-k). `items` adds the item looks those rows wear to ItemDisplayInfo.dbc. The server's rows are in data/sql/db-world/mod_retail_collection_outfits.sql, which `looks` checks against outfits.tsv.
A character in 3.3.5 wears one painted texture (BakeName) over its body, so the clothes need no items; the item rows only choose the geosets (boot, glove, and cape shapes) and the models. Standard library only, plus the converter.
"""
import argparse
import csv
import os
import re
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SQL = os.path.join(HERE, '..', 'data', 'sql', 'db-world', 'mod_retail_collection_outfits.sql')
SKIN_PREFIX = {1: 'HuM', 2: 'OrM'}     # the helm model file the client picks for a male of the race
FOLDER = {'helm': 'Head', 'shoulder': 'Shoulder', 'cape': 'Cape'}


def read_tsv(name):
    with open(os.path.join(HERE, name), encoding='utf-8', newline='') as f:
        return list(csv.DictReader(f, delimiter='\t'))


def read_dbc(path, fields):
    with open(path, 'rb') as f:
        b = f.read()
    magic, n, count, size, _ = struct.unpack_from('<4s4I', b)
    if magic != b'WDBC' or count != fields or size != fields * 4:
        sys.exit('%s: expected %d fields, found %d' % (path, fields, count))
    return [list(struct.unpack_from('<%dI' % fields, b, 20 + i * size)) for i in range(n)], bytearray(b[20 + n * size:])


def write_dbc(path, rows, strings, fields):
    rows.sort(key=lambda r: r[0])
    with open(path, 'wb') as f:
        f.write(struct.pack('<4s4I', b'WDBC', len(rows), fields, fields * 4, len(strings)))
        for r in rows:
            f.write(struct.pack('<%dI' % fields, *r))
        f.write(strings)


def add_string(strings, text):
    if not text:
        return 0
    at = len(strings)
    strings += text.encode('utf-8') + b'\0'
    return at


def add_rows(rows, new, path):
    taken = {r[0] for r in rows} & {r[0] for r in new}
    if taken:
        sys.exit('%s already has %s: pick other IDs in registry/ids.tsv' % (path, sorted(taken)))
    rows += new


def bits(value):
    return struct.unpack('<I', struct.pack('<f', value))[0]


def items(inp, out):
    rows, strings = read_dbc(inp, 25)
    new = []
    for r in read_tsv('outfit_items.tsv'):
        row = [0] * 25
        row[0], row[7] = int(r['display']), int(r['geoset'])
        row[13], row[14] = int(r['helmvis_male']), int(r['helmvis_female'])
        if r['slot'] == 'helm':
            row[1] = add_string(strings, r['name'] + '.mdx')
            row[3] = add_string(strings, r['name'])
        elif r['slot'] == 'shoulder':
            for side, prefix in enumerate(('L', 'R')):
                row[1 + side] = add_string(strings, prefix + r['name'] + '.mdx')
                row[3 + side] = add_string(strings, r['name'])
        else:
            row[3] = add_string(strings, r['name'])
        row[5] = add_string(strings, r['icon'])
        new.append(row)
    add_rows(rows, new, inp)
    write_dbc(out, rows, strings, 25)
    print('outfit items: %d rows added to ItemDisplayInfo.dbc' % len(new))


def check_sql(outfits):
    with open(SQL, encoding='utf-8') as f:
        text = f.read()
    for o in outfits:
        want = r"^\(%s, %s, 0, %s, %s, 255, " % (o['display'], o['model'], o['extra'], re.escape(o['scale']))
        if not re.search(want, text, re.M):
            sys.exit('%s: the creaturedisplayinfo_dbc row of display %s does not match outfits.tsv' % (SQL, o['display']))


def looks(a):
    sys.path.insert(0, os.path.join(a.converter, 'tools'))
    import fetch
    import m2creature
    from census import read_dbc_ids
    outfits, wear = read_tsv('outfits.tsv'), read_tsv('outfit_items.tsv')
    check_sql(outfits)
    os.makedirs(a.out, exist_ok=True)
    tables, data = [], []

    def put(listing, name, content):
        path = os.path.join(a.out, '%03d_%s' % (len(tables) + len(data), name.rsplit('\\', 1)[-1]))
        with open(path, 'wb') as f:
            f.write(content)
        listing.append('%s=%s' % (name, path))

    def texture(fdid, name):
        blp = fetch.casc(a.cache, fdid)
        if blp[:4] != b'BLP2' or blp[8] not in (1, 2, 3):
            sys.exit('texture %d is not a BLP2 file the 3.3.5a client reads' % fdid)
        put(data, name, blp)

    extra, strings = read_dbc(a.extra, 21)
    new = []
    for o in outfits:
        stock = not o['bake_fdid'].isdigit()    # a BakeName the 3.3.5a client already has: nothing to fetch
        bake = o['bake_fdid'] if stock else 'TofuOutfit%s.blp' % o['extra']
        row = [int(o[k]) for k in ('extra', 'race', 'sex', 'skin', 'face', 'hairstyle', 'haircolor', 'facialhair')]
        row += [int(i) for i in o['items'].split(',')] + [0, add_string(strings, bake)]
        new.append(row)
        if not stock:
            texture(int(o['bake_fdid']), 'Textures\\BakedNpcTextures\\' + bake)
    add_rows(extra, new, a.extra)
    path = os.path.join(a.out, 'CreatureDisplayInfoExtra.dbc')
    write_dbc(path, extra, strings, 21)
    tables.append('DBFilesClient\\CreatureDisplayInfoExtra.dbc=' + path)

    displays, strings = read_dbc(a.displays, 16)
    new = []
    for o in outfits:
        row = [0] * 16
        row[0], row[1], row[3], row[4], row[5], row[10] = int(o['display']), int(o['model']), int(o['extra']), bits(float(o['scale'])), 255, 1
        new.append(row)
    add_rows(displays, new, a.displays)
    path = os.path.join(a.out, 'CreatureDisplayInfo.dbc')
    write_dbc(path, displays, strings, 16)
    tables.append('DBFilesClient\\CreatureDisplayInfo.dbc=' + path)

    valid = read_dbc_ids(os.path.join(os.path.dirname(a.displays), 'AnimationData.dbc'))
    worn = {int(i): int(o['race']) for o in outfits for i in o['items'].split(',')}

    def model(fdid, name):
        """One retail item model as a 3.3.5 one. Its own texture (type 2) is the one the item row names; a fixed texture it draws is carried along."""
        raw = m2creature.inline_skeleton(fetch.casc(a.cache, fdid), lambda f: fetch.casc(a.cache, f))
        m = m2creature.Retail(raw)
        conv = m2creature.Converter(raw, fetch.casc(a.cache, m.sfid[0]), {}, valid, name.rsplit('\\', 1)[-1])
        conv.mask_textures = set()
        drawn = conv.batch_textures({})
        textures = []
        for i, (kind, flags, _n, _o) in enumerate(m.arr('textures', '<IIII')):
            fd = m.txid[i] if i < len(m.txid) else 0
            if kind == 2:
                textures.append((2, flags, None))
            elif fd and i in drawn:
                texture(fd, 'Item\\ObjectComponents\\Tofu\\T%d.blp' % fd)
                textures.append((0, flags, 'Item\\ObjectComponents\\Tofu\\T%d.blp' % fd))
            else:
                textures.append((None, flags, None))
        m2, skin = conv.convert(textures, {})
        put(data, name + '.m2', m2)
        put(data, name + '00.skin', skin)

    for r in wear:
        folder = 'Item\\ObjectComponents\\%s\\' % FOLDER[r['slot']]
        texture(int(r['texture']), folder + r['name'] + '.blp')
        if r['slot'] == 'helm':
            model(int(r['models']), folder + r['name'] + '_' + SKIN_PREFIX[worn[int(r['display'])]])
        elif r['slot'] == 'shoulder':
            for prefix, fdid in zip(('L', 'R'), r['models'].split(',')):
                model(int(fdid), folder + prefix + r['name'])

    for name, listing in (('tables.txt', tables), ('data.txt', data)):
        with open(os.path.join(a.out, name), 'w', encoding='utf-8', newline='\n') as f:
            f.write(''.join(line + '\n' for line in listing))
    print('outfits: %d characters in clothes, %d client files' % (len(outfits), len(data)))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = ap.add_subparsers(dest='what', required=True)
    p = sub.add_parser('looks')
    for name in ('--converter', '--cache', '--extra', '--displays', '--out'):
        p.add_argument(name, required=True)
    p = sub.add_parser('items')
    p.add_argument('inp')
    p.add_argument('out')
    a = ap.parse_args()
    if a.what == 'items':
        items(a.inp, a.out)
    else:
        looks(a)


if __name__ == '__main__':
    main()
