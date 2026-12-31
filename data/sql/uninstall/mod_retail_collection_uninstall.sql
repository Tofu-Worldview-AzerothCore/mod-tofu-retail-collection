-- acore_world. Run by hand to remove mod-retail-collection's rows: everything in its block
-- 400000-419999 (a mount's or pet's spell, item and creature share one id there).
-- Learned mounts and pets are lost for good: at the next login the core deletes every spell it no
-- longer knows from all characters (character_spell), and reinstalling doesn't bring them back.
-- Put the spell patch back to a build without the collection as well.
DELETE FROM `item_template` WHERE `entry` BETWEEN 400000 AND 419999;
DELETE FROM `spell_script_names` WHERE `spell_id` BETWEEN 400000 AND 419999;
DELETE FROM `skilllineability_dbc` WHERE `ID` BETWEEN 400000 AND 419999;
DELETE FROM `spell_dbc` WHERE `ID` BETWEEN 400000 AND 419999;
DELETE FROM `creature_template_model` WHERE `CreatureID` BETWEEN 400000 AND 419999;
DELETE FROM `creature_template` WHERE `entry` BETWEEN 400000 AND 419999;
-- Tofu Worldview: the hidden auras of data/traits.tsv.
DELETE FROM `spell_dbc` WHERE `ID` BETWEEN 900091 AND 900097;
DELETE FROM `spell_script_names` WHERE `ScriptName` = 'spell_retail_mounts_slow_fall';
-- Tofu Worldview: the goblins on the Mighty Caravan Brutosaur.
DELETE FROM `vehicle_template_accessory` WHERE `entry` IN (401039, 402265);
DELETE FROM `npc_spellclick_spells` WHERE `npc_entry` IN (401039, 402265);
DELETE FROM `vehicle_seat_addon` WHERE `SeatEntry` BETWEEN 900000 AND 900006;
DELETE FROM `vehicleseat_dbc` WHERE `ID` BETWEEN 900000 AND 900006;
DELETE FROM `vehicle_dbc` WHERE `ID` BETWEEN 900000 AND 900002;
DELETE FROM `npc_vendor` WHERE `entry` BETWEEN 900143 AND 900146;
DELETE FROM `gossip_menu_option` WHERE `MenuID` = 900123;
DELETE FROM `gossip_menu` WHERE `MenuID` = 900123;
DELETE FROM `npc_text` WHERE `ID` = 900317;
DELETE FROM `creature_text` WHERE `CreatureID` IN (900141, 900142);
DELETE FROM `creature_template_model` WHERE `CreatureID` IN (900141, 900142);
DELETE FROM `creature_template` WHERE `entry` IN (900141, 900142);
-- Tofu Worldview: the riders of the mounts a player turns into.
DELETE FROM `spell_dbc` WHERE `ID` BETWEEN 900130 AND 900135;
DELETE FROM `creature_template_model` WHERE `CreatureID` BETWEEN 900182 AND 900187;
DELETE FROM `creature_template` WHERE `entry` BETWEEN 900182 AND 900187;
DELETE FROM `creature_model_info` WHERE `DisplayID` BETWEEN 900010 AND 900016;
DELETE FROM `creaturedisplayinfo_dbc` WHERE `ID` BETWEEN 900010 AND 900016;
