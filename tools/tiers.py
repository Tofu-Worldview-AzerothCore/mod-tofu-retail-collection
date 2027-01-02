"""Tofu Worldview: riding tiers for the collection's mounts, so they behave like stock mounts.

Every mount row of data/collection.tsv gets one tier:

- ground   a stock epic ground mount: +100% speed, Journeyman Riding (150). Its spell copies Amani War Bear (43688).
- flyer    a stock epic flying mount: +280% flight and +100% ground speed, Artisan Riding (300), summoned only where flying mounts can fly (the area check of SPELL_ATTR4_ONLY_FLYING_AREAS, which also asks the server's flying rules, such as mod-fly-in-old-world). Its spell copies Swift Blue Gryphon (32242).
- scaling  the special ones listed in data/scaling.tsv: Apprentice Riding (75), +60% on the ground below Journeyman Riding and +100% from it (this module's script spell_retail_mounts_scaling); a scaling row of kind "flyer" also flies like retail's mounts through wow-mod-retail-pets' flyer script (+150% with Expert, +280% with Artisan Riding, where flying mounts can fly). Its spell copies Amani War Bear (43688).

The row's kind ("mount" or "flyer", from the collection) picks ground or flyer unless the id is in data/scaling.tsv. The flyers of data/grounded.tsv count as "mount" (ground_flyers below): they have no wings, are no ghost, machine, or thing of the sky, and their model's flight is only its run (Chris, 2026-12-29). data/traits.tsv then changes single mounts of the ground and flyer tiers: their ground, flight, and swim speed, and what else they can do (rule_of below). build_items.py builds the spells and items from these rules; retier_sql.py applies the same rules to the module's SQL when the client patch tools are not at hand.
"""
import csv
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SCALING = os.path.join(HERE, "..", "data", "scaling.tsv")
TRAITS = os.path.join(HERE, "..", "data", "traits.tsv")
GROUNDED = os.path.join(HERE, "..", "data", "grounded.tsv")

SKILL_RIDING = 762
RIDING_APPRENTICE, RIDING_JOURNEYMAN, RIDING_EXPERT, RIDING_ARTISAN = 75, 150, 225, 300

SPELL_GROUND = 43688  # Amani War Bear: mounted aura (effect 0) and +100% mounted speed (effect 1)
SPELL_FLYER = 32242   # Swift Blue Gryphon: mounted aura (effect 0), +280% flight (effect 1), +100% mounted speed (effect 2)

FLYER_SCRIPT = "spell_retail_pets_flyer"        # wow-mod-retail-pets: flight by riding skill
SCALING_SCRIPT = "spell_retail_mounts_scaling"  # this module: +60% ground speed below Journeyman Riding

# The Spell.dbc fields where Swift Blue Gryphon differs from Amani War Bear, other than the fields build_items.py sets on every row (id, creature, visual, icon, strings). Read from the stock 3.3.5a Spell.dbc (build 12340) on 2026-12-19; build_items.py checks it against the patch it builds on.
#   8 AttributesEx4 (SPELL_ATTR4_ONLY_FLYING_AREAS), 11 AttributesEx7, 32 AuraInterruptFlags, 73 Effect[2] (apply aura), 76 EffectDieSides[2], 81 EffectBasePoints[1], 82 EffectBasePoints[2], 88 EffectImplicitTargetA[2] (caster), 96 EffectApplyAuraName[1] (mounted flight speed), 97 EffectApplyAuraName[2] (mounted speed), 231 EffectBonusMultiplier[2] (1.0)
FLYER_FROM_GROUND = {8: 67108864, 11: 512, 32: 128, 73: 6, 76: 1, 81: 279, 82: 99, 88: 1, 96: 207, 97: 32, 231: 1065353216}

SCRIPTS_COMMENT = "-- Mount scripts of this module: scaling mounts (data/scaling.tsv), and the speeds, swimming, water walking, slow fall, parachutes, and water-only mounts of data/traits.tsv. A scaling flyer also has wow-mod-retail-pets' flyer script.\n"

ONLY_FLYING = "It can only be summoned where flying mounts can fly."

# One word per speed, on the ground and in the air, for every mount's tooltip (Chris, 2026-12-27; the internal repo's client-patches/tools/build_mount_tooltips.py says the same of the stock mounts).
GROUND_WORD = {0: "very slow", 30: "slow", 60: "fast", 100: "very fast", 130: "extremely fast"}
FLIGHT_WORD = {60: "slow", 150: "fast", 280: "very fast", 310: "extremely fast"}


def speed_text(ground, flight=0, swim=0, surface=0):
    """The sentence that names a mount's speeds; %% is a percent sign, since the name is filled in later."""
    word = FLIGHT_WORD[flight] if flight else GROUND_WORD[ground]
    where = ", ".join("+%d%%%% %s" % (speed, name) for speed, name in ((flight, "flying"), (ground, "ground"), (surface, "water walking"), (swim, "swimming")) if speed or name == "ground")
    return "This is %s %s %smount (%s)." % ("an" if word[0] in "aeiou" else "a", word, "flying " if flight else "", where)


# What the mounts that carry players say (data/traits.tsv), after "It c" in the description and "C" in the buff.
PASSENGERS = {"passenger": "%sarries one passenger.", "hivemind": "%sarries four passengers, and each makes it 10%% faster."}


def aura_text(ground, flight=0, swim=0, surface=0, traits=()):
    """The buff a rider has: one line for each speed and each other thing the mount gives (the client's Spell.dbc only; the same lines as the stock mounts', the internal repo's client-patches/tools/build_mount_tooltips.py)."""
    lines = ["Increases %s speed by %d%%." % (name, speed) for speed, name in ((flight, "flight"), (ground, "ground"), (surface, "water walking"), (swim, "swimming")) if speed]
    lines += [words for name, words in (("waterwalk", None if surface else "Walks on water."), ("slowfall", "Slows your fall."), ("parachute", "Opens a parachute when you dismount in the air."), ("caravan", "Carries a merchant and an auctioneer."), ("gilded", "Carries an auction house, a mailbox, a bank, a guild bank, and Gizzlo's daughter."), *((t, w % "C") for t, w in PASSENGERS.items())) if name in traits and words]
    return "\r\n".join(lines or ["Does not increase your speed."])


TIERS = {
    "ground": dict(spell=SPELL_GROUND, rank=RIDING_JOURNEYMAN, scripts=(), aura=aura_text(100), text="Summons and dismisses a rideable %s. This is a very fast mount (+100%% ground)."),
    "flyer": dict(spell=SPELL_FLYER, rank=RIDING_ARTISAN, scripts=(), aura=aura_text(100, 280), text="Summons and dismisses a rideable %s. This is a very fast flying mount (+280%% flying, +100%% ground). " + ONLY_FLYING),
    "scaling": dict(spell=SPELL_GROUND, rank=RIDING_APPRENTICE, scripts=(SCALING_SCRIPT,), aura="Increases ground speed by 60% or 100%, depending on your Riding skill.", text="Summons and dismisses a rideable %s. This mount is as fast as your Riding skill allows (+60%% or +100%% ground)."),
    "scaling flyer": dict(spell=SPELL_GROUND, rank=RIDING_APPRENTICE, scripts=(SCALING_SCRIPT, FLYER_SCRIPT), aura="Increases flight speed by 150% or 280%, depending on your Riding skill.\r\nIncreases ground speed by 60% or 100%, depending on your Riding skill.", text="Summons and dismisses a rideable %s. This mount is as fast as your Riding skill allows (+150%% or +280%% flying where flying mounts can fly, +60%% or +100%% ground)."),
}


def load_scaling(path=SCALING):
    """The ids of data/scaling.tsv (columns id and name; the name is only for people)."""
    if not os.path.exists(path):
        return set()
    with open(path, encoding="utf-8") as f:
        return {int(r["id"]) for r in csv.DictReader(f, delimiter="\t") if r.get("id", "").strip()}


def ground_flyers(rows, path=GROUNDED):
    """Makes every flyer of data/grounded.tsv (columns id and name; the name is only for people) a ground mount. Call it before the checks and tier_of."""
    with open(path, encoding="utf-8") as f:
        ids = {int(r["id"]) for r in csv.DictReader(f, delimiter="\t")}
    bad = ids - {r["id"] for r in rows if r["kind"] == "flyer"}
    if bad:
        raise SystemExit("data/grounded.tsv: not a flyer of the collection: %s" % ", ".join(map(str, sorted(bad))))
    for r in rows:
        if r["id"] in ids:
            r["kind"] = "mount"


def tier_of(kind, row_id, scaling):
    """The tier name of a collection row, or None for a pet."""
    if kind == "pet":
        return None
    if row_id in scaling:
        return "scaling flyer" if kind == "flyer" else "scaling"
    return "flyer" if kind == "flyer" else "ground"


def check_scaling(rows, scaling):
    """Every id of data/scaling.tsv must be a mount of the collection."""
    mounts = {r["id"] for r in rows if r["kind"] != "pet"}
    bad = sorted(scaling - mounts)
    if bad:
        raise SystemExit("data/scaling.tsv: not a mount of the collection: %s" % ", ".join(map(str, bad)))


# data/traits.tsv: the mounts that are not +100% on the ground or +280% in the air, or can do more. A flyer without a ground speed of its own runs at +100%, or +60% when it flies at +150% or less, as the stock ones do. Columns id, name (only for people), ground, flight, swim (percent, empty for the tier's own speed or stock swimming), and traits (comma list of TRAIT_SCRIPTS).
# The speeds allowed, with the riding skill the teaching item asks for. Up to +30% a mount needs no riding skill, so any character can learn it.
GROUND_RANK = {0: 0, 30: 0, 60: RIDING_APPRENTICE, 100: RIDING_JOURNEYMAN, 130: RIDING_ARTISAN}
FLIGHT_RANK = {60: RIDING_EXPERT, 150: RIDING_EXPERT, 280: RIDING_ARTISAN, 310: RIDING_ARTISAN}
SWIM_RANK = {30: 0, 60: RIDING_APPRENTICE, 100: RIDING_JOURNEYMAN, 150: RIDING_EXPERT, 280: RIDING_ARTISAN}  # of a mount that only swims (wateronly); any other mount's swim speed asks for nothing
SWIM = (30, 60, 100, 150, 280)
SURFACE = {"surface100": 100, "surface150": 150}  # trait: speed on the water's surface; the riding skill goes by its speed on land
TRAIT_SCRIPTS = {"waterwalk": "spell_retail_mounts_water_walk", "slowfall": "spell_retail_mounts_slow_fall", "parachute": "spell_retail_mounts_parachute", "wateronly": "spell_retail_mounts_water_only", "surface100": "spell_retail_mounts_surface_100", "surface150": "spell_retail_mounts_surface_150", "caravan": None, "gilded": None, "shapeshift": "spell_retail_mounts_shapeshift", "passenger": None, "hivemind": "spell_retail_mounts_hivemind"}
# caravan, gilded: carries passengers of its own; the creature is a vehicle (VEHICLE below) and its riders are rows of vehicle_template_accessory (data/sql/db-world/mod_retail_collection_caravan.sql).
# passenger, hivemind: one or four players of the group can ride along; a hivemind's speed grows with each of them (src/RetailMountsRide.cpp).
VEHICLE = {"caravan": 900000, "gilded": 900000, "passenger": 900001, "hivemind": 900002}  # Vehicle.dbc rows of this module (mod_retail_collection_caravan.sql)
# shapeshift: the player turns into the mount, as on retail. The mount is ridden as any other, but its rider has an invisible body (data/sql/db-world/mod_retail_collection_forms.sql), so every such mount needs its rows there, a line in SHAPES of src/RetailMountsRide.cpp, a display in the internal repo's client-patches/data/mount_displays.tsv, and its words here.
SHAPES = {400407: "a Sandstone Drake", 400455: "an Obsidian Nightwing", 401025: "the Hivemind", 401217: "a goblin war machine", 401545: "a great white eagle of the winds", 401727: "the likeness of Tarecgosa", 402339: "a saurid of the loa Jani"}
# wateronly: ridden only while swimming, with its swim speed alone. Its spell loses the ground speed effect (effect 1), so nothing takes it for a ground mount.
# surface100, surface150: runs at +100% or +150% on the water's surface and at its ground speed on land; one of them at most, and it needs waterwalk.
NO_GROUND = {72: 0, 75: 0, 81: 0, 87: 0, 96: 0}  # Effect, EffectDieSides, EffectBasePoints, EffectImplicitTargetA, EffectApplyAuraName of effect 1
SWIM_SCRIPT = "spell_retail_mounts_swim_%d"
F_GROUND, F_FLIGHT, F_FLYER_GROUND, F_INTERRUPT = 81, 81, 82, 32  # EffectBasePoints of the speed effects (ground template, flyer template), AuraInterruptFlags


def load_traits(path=TRAITS):
    """data/traits.tsv as {id: {ground, flight, swim (int or None), traits (list)}}."""
    if not os.path.exists(path):
        return {}
    out = {}
    with open(path, encoding="utf-8") as f:
        for r in csv.DictReader(f, delimiter="\t"):
            row_id = int(r["id"])
            if row_id in out:
                raise SystemExit("data/traits.tsv: %d is listed twice" % row_id)
            out[row_id] = {k: int(r[k]) if r[k] else None for k in ("ground", "flight", "swim")}
            out[row_id]["traits"] = [t for t in r["traits"].split(",") if t]
            if ("shapeshift" in out[row_id]["traits"]) != (row_id in SHAPES):
                raise SystemExit("data/traits.tsv: %d: the trait shapeshift and SHAPES of tools/tiers.py disagree" % row_id)
            out[row_id]["shape"] = SHAPES.get(row_id)
    return out


def vehicle_lines(traits):
    """The SQL that makes the mounts that carry someone vehicles, for the module's SQL right after its creatures."""
    return ["UPDATE `creature_template` SET `VehicleId` = %d WHERE `entry` = %d;\n" % (VEHICLE[t], i) for i, trait in sorted(traits.items()) for t in trait["traits"] if t in VEHICLE]


def check_traits(rows, scaling, traits):
    """Every row of data/traits.tsv must be a ground or flyer mount with speeds and traits this file knows."""
    kind = {r["id"]: r["kind"] for r in rows}
    for row_id, t in traits.items():
        problem = None
        if kind.get(row_id, "pet") == "pet" or row_id in scaling:
            problem = "not a ground or flyer mount of the collection"
        elif kind[row_id] == "mount" and t["flight"] is not None:
            problem = "a ground mount has no flight speed"
        elif t["ground"] not in (None, *GROUND_RANK) or t["flight"] not in (None, *FLIGHT_RANK) or t["swim"] not in (None, *SWIM):
            problem = "a speed that is not one of the allowed ones"
        elif not set(t["traits"]) <= set(TRAIT_SCRIPTS):
            problem = "an unknown trait"
        elif "wateronly" in t["traits"] and (kind[row_id] != "mount" or t["traits"] != ["wateronly"] or t["ground"] is not None or not t["swim"]):
            problem = "a wateronly mount is a ground mount with a swim speed and nothing else"
        elif set(SURFACE) & set(t["traits"]) and (kind[row_id] != "mount" or "waterwalk" not in t["traits"] or set(SURFACE) <= set(t["traits"])):
            problem = "a mount with a surface speed is a ground mount that walks on water, with one such speed"
        if problem:
            raise SystemExit("data/traits.tsv: %d: %s" % (row_id, problem))


def description(rule, name):
    """A mount's description with its name in it (one that ends in a dot, G.M.O.D., gets no second one)."""
    return (rule["text"] % name).replace(name + ". ", name.rstrip(".") + ". ") if name.endswith(".") else rule["text"] % name


def rule_of(tier, trait=None):
    """What a mount of this tier gets: spell (the template), rank (riding skill of the item), scripts, text (its description, %s the name), aura (the buff's text), and fields (Spell.dbc fields that differ from the template)."""
    rule = dict(TIERS[tier], fields={})
    if not trait:
        return rule
    if "wateronly" in trait["traits"]:
        return dict(rule, rank=SWIM_RANK[trait["swim"]], scripts=(SWIM_SCRIPT % trait["swim"], TRAIT_SCRIPTS["wateronly"]), fields=dict(NO_GROUND), aura=aura_text(0, swim=trait["swim"]), text="Summons and dismisses a rideable %%s. This is a swimming mount (+%d%%%%). It can only be ridden while swimming." % trait["swim"])
    flyer = tier == "flyer"
    flight = (280 if trait["flight"] is None else trait["flight"]) if flyer else 0
    ground = trait["ground"]
    if ground is None:
        ground = 60 if flyer and flight <= 150 else 100
    scripts, text, fields = [], ["%%.0sTurns you into %s." % trait["shape"] if trait["shape"] else "Summons and dismisses a rideable %s."], {}
    if flyer:
        fields[F_FLIGHT] = flight - 1
        rule["rank"] = FLIGHT_RANK[flight]
        fields[F_FLYER_GROUND] = ground - 1
    else:
        fields[F_GROUND] = ground - 1
        rule["rank"] = GROUND_RANK[ground]
    surface = next((SURFACE[t] for t in trait["traits"] if t in SURFACE), 0)
    text.append(speed_text(ground, flight, trait["swim"] or 0, surface))
    if trait["swim"]:
        scripts.append(SWIM_SCRIPT % trait["swim"])
    if trait["swim"] or "waterwalk" in trait["traits"]:
        fields[F_INTERRUPT] = 0  # water does not dismount the rider
    for name, words in (("waterwalk", None if surface else "It walks on water."), ("surface100", None), ("surface150", None), ("slowfall", "It falls slowly."), ("parachute", "It opens a parachute when you dismount in the air."), ("caravan", "It carries a merchant and an auctioneer."), ("gilded", "It carries an auction house, a mailbox, a bank, a guild bank, and Gizzlo's daughter."), ("shapeshift", None), *((t, (w % "It c").replace("%", "%%")) for t, w in PASSENGERS.items())):
        if name in trait["traits"]:
            if TRAIT_SCRIPTS[name]:
                scripts.append(TRAIT_SCRIPTS[name])
            if words:
                text.append(words)
    if flyer:
        text.append(ONLY_FLYING)
    return dict(rule, scripts=tuple(scripts), text=" ".join(text), aura=aura_text(ground, flight, trait["swim"] or 0, surface, trait["traits"]), fields=fields)
