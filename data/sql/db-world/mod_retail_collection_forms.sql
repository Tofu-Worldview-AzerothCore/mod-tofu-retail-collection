-- Tofu Worldview: the mounts a player turns into, as on retail (trait shapeshift of data/traits.tsv; Chris, 2026-12-31): Sandstone Drake, Obsidian Nightwing, The Hivemind, Divine Kiss of Ohn'ahra, Tarecgosa's Visage, and Jani's Trashpile.
--
-- The game takes each for an ordinary mount, so its speed, flight, passengers, dismounting, and look are those of any other. Only the rider is hidden: while the mount is up the player also has a hidden aura (script spell_retail_mounts_shapeshift in src/RetailMountsRide.cpp) that transforms its body (aura 56) into a creature with an invisible display. That display names the mount's icon as its portrait, which unit frames show.
--   spell 900130 to 900135                creature 900182 to 900187     display 900010 to 900015, in the order above
--   display 900016                        what Jani's Trashpile looks like: retail's display 79821, which the library lacks (278161 with another scale)
-- The displays have the same rows in the client's CreatureDisplayInfo.dbc: client-patches/data/mount_displays.tsv of wow-tofuworld-internal (step 1s). A change here needs one there and Publish Patches.
-- Attributes of the auras: those of mod_retail_collection_traits.sql, and SPELL_ATTR0_NO_IMMUNITIES (0x20000000), which makes this transform win over costumes and forms (Unit::RestoreDisplayId).
-- IDs: registry/ids.tsv of wow-tofuworld-internal.
--
-- Check: SELECT s.ID, m.CreatureDisplayID, d.PortraitTextureName FROM acore_world.spell_dbc s JOIN acore_world.creature_template_model m ON m.CreatureID = s.EffectMiscValue_1 JOIN acore_world.creaturedisplayinfo_dbc d ON d.ID = m.CreatureDisplayID WHERE s.ID BETWEEN 900130 AND 900135; -- expected 6 rows, displays 900010 to 900015, each with an icon
-- Re-runnable. Needs a restart. Hand-written: tools/build_items.py and tools/retier_sql.py do not touch this file.

DELETE FROM `spell_dbc` WHERE `ID` BETWEEN 900130 AND 900135;
DELETE FROM `creature_template_model` WHERE `CreatureID` BETWEEN 900182 AND 900187;
DELETE FROM `creature_template` WHERE `entry` BETWEEN 900182 AND 900187;
DELETE FROM `creature_model_info` WHERE `DisplayID` BETWEEN 900010 AND 900016;
DELETE FROM `creaturedisplayinfo_dbc` WHERE `ID` BETWEEN 900010 AND 900016;

INSERT INTO `creaturedisplayinfo_dbc` (`ID`, `ModelID`, `SoundID`, `ExtendedDisplayInfoID`, `CreatureModelScale`, `CreatureModelAlpha`, `TextureVariation_1`, `TextureVariation_2`, `TextureVariation_3`, `PortraitTextureName`, `BloodLevel`, `BloodID`, `NPCSoundID`, `ParticleColorID`, `CreatureGeosetData`, `ObjectEffectPackageID`) VALUES
(900010, 1731, 0, 0, 1, 255, '', '', '', 'inv_misc_stonedragonorange', 1, 0, 0, 0, 0, 0),
(900011, 1731, 0, 0, 1, 255, '', '', '', 'inv_misc_reforgedarchstone_01', 1, 0, 0, 0, 0, 0),
(900012, 1731, 0, 0, 1, 255, '', '', '', 'inv_hivemind', 1, 0, 0, 0, 0, 0),
(900013, 1731, 0, 0, 1, 255, '', '', '', 'inv_eagle2windmount_white', 1, 0, 0, 0, 0, 0),
(900014, 1731, 0, 0, 1, 255, '', '', '', 'stave_2h_tarecgosa_e_01stagefinal', 1, 0, 0, 0, 0, 0),
(900015, 1731, 0, 0, 1, 255, '', '', '', 'inv_compy_purple', 1, 0, 0, 0, 0, 0),
(900016, 201333, 0, 0, 2, 255, 'T1667745', '', '', '', 0, 0, 0, 0, 0, 0);

INSERT INTO `creature_model_info` (`DisplayID`, `BoundingRadius`, `CombatReach`, `Gender`, `DisplayID_Other_Gender`, `VerifiedBuild`) VALUES
(900010, 0.5, 1, 2, 0, 0),
(900011, 0.5, 1, 2, 0, 0),
(900012, 0.5, 1, 2, 0, 0),
(900013, 0.5, 1, 2, 0, 0),
(900014, 0.5, 1, 2, 0, 0),
(900015, 0.5, 1, 2, 0, 0),
(900016, 1, 1, 2, 0, 0);

INSERT INTO `creature_template` (`entry`, `name`, `minlevel`, `maxlevel`, `faction`, `speed_walk`, `speed_run`, `BaseAttackTime`, `RangeAttackTime`, `unit_class`, `unit_flags`, `unit_flags2`, `type`, `movementId`, `flags_extra`) VALUES
(900182, 'Sandstone Drake (rider)', 1, 1, 35, 1, 1.14286, 2000, 2000, 1, 0, 2048, 10, 0, 0),
(900183, 'Obsidian Nightwing (rider)', 1, 1, 35, 1, 1.14286, 2000, 2000, 1, 0, 2048, 10, 0, 0),
(900184, 'The Hivemind (rider)', 1, 1, 35, 1, 1.14286, 2000, 2000, 1, 0, 2048, 10, 0, 0),
(900185, 'Divine Kiss of Ohn''ahra (rider)', 1, 1, 35, 1, 1.14286, 2000, 2000, 1, 0, 2048, 10, 0, 0),
(900186, 'Tarecgosa''s Visage (rider)', 1, 1, 35, 1, 1.14286, 2000, 2000, 1, 0, 2048, 10, 0, 0),
(900187, 'Jani''s Trashpile (rider)', 1, 1, 35, 1, 1.14286, 2000, 2000, 1, 0, 2048, 10, 0, 0);

INSERT INTO `creature_template_model` (`CreatureID`, `Idx`, `CreatureDisplayID`, `DisplayScale`, `Probability`) VALUES
(900182, 0, 900010, 1, 1),
(900183, 0, 900011, 1, 1),
(900184, 0, 900012, 1, 1),
(900185, 0, 900013, 1, 1),
(900186, 0, 900014, 1, 1),
(900187, 0, 900015, 1, 1);

INSERT INTO `spell_dbc` (`ID`, `Attributes`, `CastingTimeIndex`, `ProcChance`, `DurationIndex`, `RangeIndex`, `EquippedItemClass`, `Effect_1`, `EffectDieSides_1`, `EffectBasePoints_1`, `ImplicitTargetA_1`, `EffectAura_1`, `EffectMiscValue_1`, `SpellIconID`, `Name_Lang_enUS`, `Name_Lang_Mask`, `NameSubtext_Lang_Mask`, `Description_Lang_Mask`, `AuraDescription_Lang_Mask`, `EffectChainAmplitude_1`, `SchoolMask`, `EffectBonusMultiplier_1`, `EffectBonusMultiplier_2`, `EffectBonusMultiplier_3`) VALUES
(900130, 553648576, 1, 101, 21, 1, -1, 6, 1, 0, 1, 56, 900182, 1, 'Mount Shape: Sandstone Drake', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900131, 553648576, 1, 101, 21, 1, -1, 6, 1, 0, 1, 56, 900183, 1, 'Mount Shape: Obsidian Nightwing', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900132, 553648576, 1, 101, 21, 1, -1, 6, 1, 0, 1, 56, 900184, 1, 'Mount Shape: The Hivemind', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900133, 553648576, 1, 101, 21, 1, -1, 6, 1, 0, 1, 56, 900185, 1, 'Mount Shape: Divine Kiss of Ohn''ahra', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900134, 553648576, 1, 101, 21, 1, -1, 6, 1, 0, 1, 56, 900186, 1, 'Mount Shape: Tarecgosa''s Visage', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1),
(900135, 553648576, 1, 101, 21, 1, -1, 6, 1, 0, 1, 56, 900187, 1, 'Mount Shape: Jani''s Trashpile', 16712190, 16712188, 16712190, 16712188, 1, 1, 1, 1, 1);
