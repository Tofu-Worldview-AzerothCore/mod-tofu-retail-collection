-- Tofu Worldview: the hidden auras behind what single mounts of the collection can do besides run and fly (data/traits.tsv; script spell_retail_mounts_helper in src/RetailMountsRide.cpp).
--
-- One effect each, on the rider, while the mount is up. The core tells the client their effect with its own speed, water walk, and feather fall packets; the client has no such spells and shows no buff.
--   900091 to 900094  swim speed +30%, +100%, +150%, +280% (aura 58)
--   900095            water walking (aura 104)
--   900096            slow fall (aura 105)
--   900097            swim speed +60% (aura 58)
-- Attributes: passive, hidden, not logged, allowed while mounted (0x40|0x80|0x100|0x1000000), as mod-retail-pets' flight auras 90230 and 90231.
-- IDs: spell 900091 to 900099 (registry/ids.tsv of wow-tofuworld-internal).
--
-- Re-runnable. Needs a restart. Hand-written: tools/build_items.py and tools/retier_sql.py do not touch this file.

DELETE FROM `spell_dbc` WHERE `ID` BETWEEN 900091 AND 900097;
INSERT INTO `spell_dbc` (`ID`, `Attributes`, `CastingTimeIndex`, `ProcChance`, `DurationIndex`, `RangeIndex`, `EquippedItemClass`, `Effect_1`, `EffectDieSides_1`, `EffectBasePoints_1`, `ImplicitTargetA_1`, `EffectAura_1`, `SpellIconID`, `Name_Lang_enUS`, `Name_Lang_Mask`, `NameSubtext_Lang_Mask`, `Description_Lang_Mask`, `AuraDescription_Lang_Mask`, `EffectChainAmplitude_1`, `SchoolMask`, `EffectBonusMultiplier_1`, `EffectBonusMultiplier_2`, `EffectBonusMultiplier_3`) VALUES
(900091, 16777664, 1, 101, 21, 1, -1, 6, 1, 29, 1, 58, 1, 'Mount Swimming +30%', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900092, 16777664, 1, 101, 21, 1, -1, 6, 1, 99, 1, 58, 1, 'Mount Swimming +100%', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900093, 16777664, 1, 101, 21, 1, -1, 6, 1, 149, 1, 58, 1, 'Mount Swimming +150%', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900094, 16777664, 1, 101, 21, 1, -1, 6, 1, 279, 1, 58, 1, 'Mount Swimming +280%', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900095, 16777664, 1, 101, 21, 1, -1, 6, 1, 0, 1, 104, 1, 'Mount Water Walking', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900096, 16777664, 1, 101, 21, 1, -1, 6, 1, 0, 1, 105, 1, 'Mount Slow Fall', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900097, 16777664, 1, 101, 21, 1, -1, 6, 1, 59, 1, 58, 1, 'Mount Swimming +60%', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1);

-- Stock mounts with a trait (Chris, 2026-12-29): slow fall for Raven Lord and the six Tallstriders, as on the collection's mounts of those models. The client's words for it: SLOW_FALL in the internal repo's client-patches/tools/build_mount_tooltips.py, the same spells.
DELETE FROM `spell_script_names` WHERE `ScriptName` = 'spell_retail_mounts_slow_fall' AND `spell_id` IN (41252, 8396, 10800, 10801, 10802, 10803, 10804);
INSERT INTO `spell_script_names` (`spell_id`, `ScriptName`) VALUES
(41252, 'spell_retail_mounts_slow_fall'),
(8396, 'spell_retail_mounts_slow_fall'),
(10800, 'spell_retail_mounts_slow_fall'),
(10801, 'spell_retail_mounts_slow_fall'),
(10802, 'spell_retail_mounts_slow_fall'),
(10803, 'spell_retail_mounts_slow_fall'),
(10804, 'spell_retail_mounts_slow_fall');
