#!/usr/bin/env python3
"""build_patch.py of wow-mod-retail-creatures, for models it refuses: those on a shared skeleton with .anim files, or whose copy of the parent's skeleton is rounded differently (the small gnomes: gnomeskeleton, robotgnome); and for the masks below.

Usage: as build_patch.py, with --converter <checkout of wow-mod-retail-creatures> before its own options. Nothing in that checkout is changed.

A skeleton file with a parent keeps only its own standing animations; walking, running, and the rest are in the parent. The parent's rig is taken when both have the same bones in the same places (same key bone and name, and a pivot within TOLERANCE yards); each bone hangs on the bone the model's own skeleton hangs it on (one of the gnomes' 202 differs). Its animations that are in .anim files (AFID) are left out: standing, walking, running, and jumping are in the skeleton itself.
Standard library only.
"""
import os
import re
import struct
import sys

TOLERANCE = 0.001
# Textures that are only a white mask for the second texture of their batches: those batches draw the second, which 3.3.5 would leave out (one texture per batch).
MASKS = {2339839}       # vaultguardian (Gleam): its swirls of sand would be white


def patch(m2):
    """Makes inline_skeleton() of the module m2creature accept those skeletons."""
    strict, chunks = m2.inline_skeleton, m2.chunks

    def join(parts):
        return b''.join(struct.pack('<4sI', k.encode('latin-1'), len(v)) + v for k, v in parts.items())

    def rig(sk):
        n, off = struct.unpack_from('<II', sk['SKB1'], 0)
        rows = [sk['SKB1'][off + i * m2.BONE_SIZE:off + (i + 1) * m2.BONE_SIZE] for i in range(n)]
        return off, [(r[:4], r[12:16]) for r in rows], [struct.unpack('<3f', r[76:88]) for r in rows], [r[8:10] for r in rows]

    def inline_skeleton(data, load):
        ch = chunks(data)
        if 'SKID' not in ch:
            return data
        own = struct.unpack_from('<I', ch['SKID'], 0)[0]
        skel = chunks(load(own))
        if 'SKPD' in skel:
            parent = chunks(load(struct.unpack_from('<I', skel['SKPD'], 8)[0]))
            (_, bones, at, over), (off, bones2, at2, _) = rig(skel), rig(parent)
            if 'SKPD' not in parent and bones == bones2 and all(abs(x - y) <= TOLERANCE for p, q in zip(at, at2) for x, y in zip(p, q)):
                rows = bytearray(parent['SKB1'])
                for i, up in enumerate(over):
                    rows[off + i * m2.BONE_SIZE + 8:off + i * m2.BONE_SIZE + 10] = up
                skel = dict(parent, SKB1=bytes(rows))
        skel.pop('AFID', None)
        return strict(data, lambda f: join(skel) if f == own else load(f))
    return inline_skeleton


def second(m2):
    """Makes Converter.pick() take the second texture where the first is one of MASKS."""
    pick = m2.Converter.pick

    def own(self, bt):
        look = self.m.arr('texture_lookup', '<h')
        if bt[8] > 1 and bt[9] + 1 < len(look) and 0 <= look[bt[9]][0] < len(self.m.txid) and self.m.txid[look[bt[9]][0]] in MASKS:
            return 1
        return pick(self, bt)
    return own


def exact(path):
    """The generator deletes from the first of the pack's IDs to the last; ours have other owners' rows between them (registry/ids.tsv), so each DELETE names its own."""
    text = open(path, encoding='utf-8', newline='').read()
    parts = re.split(r'(?m)^(DELETE FROM `\w+` WHERE `\w+` )BETWEEN \d+ AND \d+;$', text)
    for i in range(1, len(parts), 2):
        ids = re.findall(r'(?m)^\((\d+), ', parts[i + 1])
        parts[i] += 'IN (%s);' % ', '.join(ids)
    with open(path, 'w', encoding='utf-8', newline='') as f:
        f.write(''.join(parts))


def main():
    if len(sys.argv) < 3 or sys.argv[1] != '--converter':
        sys.exit(__doc__)
    tools = os.path.join(sys.argv[2], 'tools')
    sys.argv = [os.path.join(tools, 'build_patch.py')] + sys.argv[3:]
    sys.path.insert(0, tools)
    import m2creature
    m2creature.inline_skeleton = patch(m2creature)      # before build_patch imports it by name
    m2creature.Converter.pick = second(m2creature)
    import build_patch
    build_patch.main()
    if '--sql' in sys.argv:
        exact(sys.argv[sys.argv.index('--sql') + 1])


if __name__ == '__main__':
    main()
