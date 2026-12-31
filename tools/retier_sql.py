#!/usr/bin/env python3
"""Tofu Worldview: apply the riding tiers of tools/tiers.py to the module's SQL in place, without the client, the spell patch, or the retail cache that build_items.py needs.

    python3 tools/retier_sql.py [--sql data/sql/db-world/mod_retail_collection.sql]

For every mount row it rewrites, from the row's tier: the summon spell's fields that differ between the ground template (Amani War Bear) and the flyer template (Swift Blue Gryphon), the speeds of data/traits.tsv, its description, the teaching item's RequiredSkill and RequiredSkillRank, the VehicleId of the mounts that carry someone, and the whole spell_script_names block. Everything else (creatures, looks, visuals, icons, pets) is kept as it is. Running it again changes nothing. build_items.py writes the same SQL when it runs with --sql.
"""
import argparse
import csv
import os
import re
import sys

import tiers

HERE = os.path.dirname(os.path.abspath(__file__))
COLLECTION = os.path.join(HERE, "..", "data", "collection.tsv")
SQL = os.path.join(HERE, "..", "data", "sql", "db-world", "mod_retail_collection.sql")
F_DESCRIPTION = 170
ITEM_SKILL = 10  # RequiredSkill in the module's item_template column list
ITEM_RANK = 11  # RequiredSkillRank in the module's item_template column list
GROUND_VALUES = {i: 0 for i in tiers.FLYER_FROM_GROUND}  # Amani War Bear's values of those fields
GROUND_VALUES.update({72: 6, 75: 1, 81: 99, 87: 1, 96: 32})


def sql_str(s):
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'") + "'"


def split_tuple(line):
    """The raw value tokens of one `(v, v, 'text', ...)` line, quotes and escapes kept."""
    body = line.strip().rstrip(",;")
    if not (body.startswith("(") and body.endswith(")")):
        raise ValueError(line[:80])
    body = body[1:-1]
    out, cur, quoted, i = [], [], False, 0
    while i < len(body):
        c = body[i]
        if quoted:
            cur.append(c)
            if c == "\\":
                cur.append(body[i + 1])
                i += 1
            elif c == "'":
                quoted = False
        elif c == "'":
            quoted = True
            cur.append(c)
        elif c == ",":
            out.append("".join(cur).strip())
            cur = []
        else:
            cur.append(c)
        i += 1
    out.append("".join(cur).strip())
    return out


def join_tuple(values, line):
    end = line.rstrip("\n")[-1]
    return "(" + ", ".join(values) + ")" + (end if end in ",;" else "") + "\n"


def signed(v):
    return v - (1 << 32) if v >= 1 << 31 else v


def spell_value(i, v):
    if i == 231:  # EffectBonusMultiplier[2], a float column
        return "1" if v == 1065353216 else "0"
    return str(signed(v))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sql", default=SQL)
    ap.add_argument("--collection", default=COLLECTION)
    args = ap.parse_args()

    with open(args.collection, encoding="utf-8") as f:
        rows = [dict(r, id=int(r["id"])) for r in csv.DictReader(f, delimiter="\t")]
    tiers.ground_flyers(rows)
    scaling = tiers.load_scaling()
    tiers.check_scaling(rows, scaling)
    tier = {r["id"]: tiers.tier_of(r["kind"], r["id"], scaling) for r in rows}
    name = {r["id"]: r["name"] for r in rows}
    traits = tiers.load_traits()
    tiers.check_traits(rows, scaling, traits)
    rule = {i: tiers.rule_of(t, traits.get(i)) for i, t in tier.items() if t}

    lines = open(args.sql, encoding="utf-8").readlines()
    out, section, changed, seen_spells, seen_items = [], None, 0, set(), set()
    vehicles = tiers.vehicle_lines(traits)
    if [l for l in lines if l.startswith("UPDATE `creature_template` SET `VehicleId`")] != vehicles:
        changed += 1
    lines = [l for l in lines if not l.startswith("UPDATE `creature_template` SET `VehicleId`")]
    at = next(k for k, l in enumerate(lines) if l.startswith("INSERT INTO `creature_template_model`"))
    lines[at:at] = vehicles
    i = 0
    while i < len(lines):
        line = lines[i]
        if line.startswith("INSERT INTO `spell_dbc`"):
            section = "spell"
        elif line.startswith("INSERT INTO `item_template`"):
            section = "item"
        elif line.startswith("INSERT INTO") or line.startswith("DELETE") or line.startswith("--"):
            section = None
        if line.startswith("-- Flyers fly by") or line.startswith(("-- Scaling mounts (data/scaling.tsv)", "-- Mount scripts")):
            # the script block: its comment, DELETE, and INSERTs, up to the blank line
            j = i + 1
            while j < len(lines) and lines[j].strip():
                j += 1
            block = [tiers_comment(), "DELETE FROM `spell_script_names` WHERE `spell_id` BETWEEN 400000 AND 419999;\n"]
            scripts = ["(%d, %s)" % (r["id"], sql_str(s)) for r in rows if tier[r["id"]] for s in rule[r["id"]]["scripts"]]
            for k in range(0, len(scripts), 500):
                block.append("INSERT INTO `spell_script_names` (`spell_id`, `ScriptName`) VALUES\n" + ",\n".join(scripts[k:k + 500]) + ";\n")
            if "".join(block) != "".join(lines[i:j]):
                changed += 1
            out.extend(block)
            i = j
            continue
        if section and line.startswith("("):
            values = split_tuple(line)
            row_id = int(values[0])
            t = tier.get(row_id)
            if t:
                new = list(values)
                if section == "spell":
                    seen_spells.add(row_id)
                    want = dict(tiers.FLYER_FROM_GROUND if rule[row_id]["spell"] == tiers.SPELL_FLYER else GROUND_VALUES)
                    want.update(rule[row_id]["fields"])
                    for f, v in want.items():
                        new[f] = spell_value(f, v)
                    new[F_DESCRIPTION] = sql_str(tiers.description(rule[row_id], name[row_id]))
                else:
                    seen_items.add(row_id)
                    new[ITEM_RANK] = str(rule[row_id]["rank"])
                    new[ITEM_SKILL] = str(tiers.SKILL_RIDING if rule[row_id]["rank"] else 0)
                if new != values:
                    line = join_tuple(new, line)
                    changed += 1
        out.append(line)
        i += 1

    mounts = {r["id"] for r in rows if tier[r["id"]]}
    if seen_spells != mounts or seen_items != mounts:
        sys.exit("%s: %d mount spells and %d mount items found, the collection has %d mounts" % (args.sql, len(seen_spells), len(seen_items), len(mounts)))
    with open(args.sql, "w", encoding="utf-8", newline="") as f:
        f.writelines(out)
    print("%s: %d lines changed; %d mounts, %d with traits (%s)" % (args.sql, changed, len(mounts), len(traits), ", ".join("%s %d" % (t, sum(1 for v in tier.values() if v == t)) for t in tiers.TIERS)))


def tiers_comment():
    return tiers.SCRIPTS_COMMENT


if __name__ == "__main__":
    main()
