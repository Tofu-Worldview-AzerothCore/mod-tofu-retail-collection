-- Tofu Worldview: the goblins on the two brutosaurs. On the Mighty Caravan Brutosaur (mount 401039), in place of retail's Merchant Maku and Collector Unta (Chris, 2026-12-29):
--   900141 Merchant Razzik   seat 1, right: a greeting with four shops, and repairs
--   900142 Collector Vexa    seat 2, left: opens the auction house
-- On the Trader's Gilded Brutosaur (mount 402265; Chris, 2026-12-30), both made by mod-tofu-exchange (its creatures 900149 and 900150; without that module the seats stay empty and the core logs two accessory errors at start):
--   900149 Tilly Coinwhistle   seat 1, right: auction house, mailbox, bank, and guild bank
--   900150 Gizzy Coinwhistle   seat 2, left: the services of Gizzlo Coinwhistle
-- Both mounts' creatures are vehicles (VehicleId 900000, set in mod_retail_collection.sql from the traits "caravan" and "gilded" of data/traits.tsv), so the core seats these passengers when a player mounts, as on the Traveler's Tundra Mammoth. All are neutral, so both factions can use them.
-- Vehicle 900000 is the mammoth's (312) with seats of its own for index 1 and 2: VehicleSeat 900000 (copy of 2764: field 14, the client's attachment 40, which is the right bench of both models, turned 90 degrees to the right) and 900001 (copy of 2765: field 13, attachment 39, the left bench, turned to the left). They sit on the side benches as on a chair (RideAnimLoop 102; the mammoth's 91 straddles a saddle), AttachmentOffsetZ below the attachment, because that animation keeps its feet at the origin. The client reads the same rows: client-patches/tools/build_vehicle_rows.py of wow-tofuworld-internal puts them into Vehicle.dbc and VehicleSeat.dbc of patch-z from this file, so every change here also needs Publish Patches.
-- Also the vehicles of the mounts that carry other players (traits passenger and hivemind; Chris, 2026-12-31): 900001 with one seat (Sandstone Drake, Obsidian Nightwing) and 900002 with four (The Hivemind). Nobody waits in them: players of the group board with a right-click, as on a Mechano-hog. Their riders are invisible (mod_retail_collection_forms.sql), so the passenger of the first two sits where the rider would: field 21, the client's attachment 0, straddling (91). The four of the Hivemind sit on the ground (97) around the top of its dome, facing outward: front, right, back, left. The values are the X-53 Touring Rocket's (774, seat 7770), without its picture of the seats.
-- The core loads vehicle_template_accessory rows only for a creature that has a row in npc_spellclick_spells (ObjectMgr::LoadVehicleTemplateAccessories), so both get the mammoths' (32633 and 32640).
-- They use the core's script of the mammoth's vendors (npc_traveler_mammoth_vendor): they stay a few seconds when the mount goes, and say something from creature_text group 0.
-- The shops (npc_vendor lists with no creature of their own, stock items at their stock prices, no limits): 900143 vials, flux, and thread; 900144 parchment, cooking, and fishing; 900145 food and drink; 900146 engineering and luxuries.
-- IDs (registry/ids.tsv of wow-tofuworld-internal): creature 900141 to 900146, gossip_menu 900123, npc_text 900317, vehicle 900000 to 900002, vehicleseat 900000 to 900006.
--
-- Check: SELECT entry, COUNT(*) FROM acore_world.npc_vendor WHERE entry BETWEEN 900143 AND 900146 GROUP BY entry; -- expected 900143 9, 900144 9, 900145 8, 900146 6
--        SELECT accessory_entry, seat_id FROM acore_world.vehicle_template_accessory WHERE entry IN (401039, 402265) ORDER BY entry, seat_id; -- expected 900141 1, 900142 2, 900149 1, 900150 2
--        SELECT npc_entry, spell_id, cast_flags, user_type FROM acore_world.npc_spellclick_spells WHERE npc_entry IN (401039, 402265); -- expected 401039 61424 1 0, 402265 61424 1 0
--        SELECT VehicleId FROM acore_world.creature_template WHERE entry IN (401039, 402265); -- expected 900000 twice
--        SELECT entry, VehicleId FROM acore_world.creature_template WHERE entry IN (400407, 400455, 401025); -- expected 900001, 900001, 900002
--        SELECT ID, AttachmentID, PassengerYaw, RideAnimLoop FROM acore_world.vehicleseat_dbc WHERE ID IN (900000, 900001); -- expected 900000 14 -1.5708 102, 900001 13 1.5708 102
-- Re-runnable. Needs a restart. Hand-written: tools/build_items.py and tools/retier_sql.py do not touch this file.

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

INSERT INTO `creature_template` (`entry`, `name`, `subname`, `gossip_menu_id`, `minlevel`, `maxlevel`, `exp`, `faction`, `npcflag`, `speed_walk`, `speed_run`, `BaseAttackTime`, `RangeAttackTime`, `unit_class`, `unit_flags`, `unit_flags2`, `type`, `flags_extra`, `ScriptName`) VALUES
(900141, 'Merchant Razzik', 'Caravan Supplies', 900123, 80, 80, 2, 35, 4225, 1, 1.14286, 2000, 2000, 1, 33536, 2048, 7, 2, 'npc_traveler_mammoth_vendor'),
(900142, 'Collector Vexa', 'Auctioneer', 0, 80, 80, 2, 35, 2097153, 1, 1.14286, 2000, 2000, 1, 33536, 2048, 7, 2, 'npc_traveler_mammoth_vendor');

-- Stock goblins: Jabbey (Gadgetzan) and Evie Whirlbrew (Everlook)
INSERT INTO `creature_template_model` (`CreatureID`, `Idx`, `CreatureDisplayID`, `DisplayScale`, `Probability`) VALUES
(900141, 0, 7355, 1, 1),
(900142, 0, 10745, 1, 1);

INSERT INTO `creature_text` (`CreatureID`, `GroupID`, `ID`, `Text`, `Type`, `Language`, `Probability`, `Emote`, `Duration`, `Sound`, `BroadcastTextId`, `TextRange`, `comment`) VALUES
(900141, 0, 0, 'Hey! I had inventory up there!', 12, 0, 100, 0, 0, 0, 0, 0, 'Merchant Razzik dismissed'),
(900141, 0, 1, 'Closing time already? I only just dusted the shelves!', 12, 0, 100, 0, 0, 0, 0, 0, 'Merchant Razzik dismissed'),
(900141, 0, 2, 'Fine, I''ll walk. But my boots are going on your tab.', 12, 0, 100, 0, 0, 0, 0, 0, 'Merchant Razzik dismissed'),
(900142, 0, 0, 'Going once, going twice... gone. I see how it is.', 12, 0, 100, 0, 0, 0, 0, 0, 'Collector Vexa dismissed'),
(900142, 0, 1, 'You''re leaving in the middle of a bidding war?!', 12, 0, 100, 0, 0, 0, 0, 0, 'Collector Vexa dismissed'),
(900142, 0, 2, 'The auction house will hear about this. I am the auction house.', 12, 0, 100, 0, 0, 0, 0, 0, 'Collector Vexa dismissed');

INSERT INTO `npc_text` (`ID`, `text0_0`, `text0_1`, `BroadcastTextID0`, `lang0`, `Probability0`) VALUES
(900317, 'Mind the tail, $n, and welcome to the tallest shop on Azeroth!$B$BEverything the caravan carries is sorted by saddlebag, so just tell me which one to open. I''ll buy whatever you''re tired of hauling, too, and hammer out your armor while you browse.', 'Mind the tail, $n, and welcome to the tallest shop on Azeroth!$B$BEverything the caravan carries is sorted by saddlebag, so just tell me which one to open. I''ll buy whatever you''re tired of hauling, too, and hammer out your armor while you browse.', 0, 0, 1);

INSERT INTO `gossip_menu` (`MenuID`, `TextID`) VALUES (900123, 900317);
INSERT INTO `gossip_menu_option` (`MenuID`, `OptionID`, `OptionIcon`, `OptionText`, `OptionBroadcastTextID`, `OptionType`, `OptionNpcFlag`, `ActionMenuID`, `ActionPoiID`, `BoxCoded`, `BoxMoney`, `BoxText`, `BoxBroadcastTextID`) VALUES
(900123, 0, 1, 'Vials, Flux, and Thread', 0, 3, 128, 900143, 0, 0, 0, '', 0),
(900123, 1, 1, 'Parchment, Cooking, and Fishing', 0, 3, 128, 900144, 0, 0, 0, '', 0),
(900123, 2, 1, 'Food and Drink', 0, 3, 128, 900145, 0, 0, 0, '', 0),
(900123, 3, 1, 'Engineering and Luxuries', 0, 3, 128, 900146, 0, 0, 0, '', 0);

INSERT INTO `npc_vendor` (`entry`, `slot`, `item`, `maxcount`, `incrtime`, `ExtendedCost`) VALUES
(900143, 0, 8925, 0, 0, 0),
(900143, 1, 18256, 0, 0, 0),
(900143, 2, 40411, 0, 0, 0),
(900143, 3, 3466, 0, 0, 0),
(900143, 4, 18567, 0, 0, 0),
(900143, 5, 3857, 0, 0, 0),
(900143, 6, 4289, 0, 0, 0),
(900143, 7, 14341, 0, 0, 0),
(900143, 8, 38426, 0, 0, 0),
(900144, 0, 39354, 0, 0, 0),
(900144, 1, 10648, 0, 0, 0),
(900144, 2, 39501, 0, 0, 0),
(900144, 3, 39502, 0, 0, 0),
(900144, 4, 39489, 0, 0, 0),
(900144, 5, 30817, 0, 0, 0),
(900144, 6, 2678, 0, 0, 0),
(900144, 7, 6256, 0, 0, 0),
(900144, 8, 6530, 0, 0, 0),
(900145, 0, 33445, 0, 0, 0),
(900145, 1, 33444, 0, 0, 0),
(900145, 2, 35950, 0, 0, 0),
(900145, 3, 35952, 0, 0, 0),
(900145, 4, 35953, 0, 0, 0),
(900145, 5, 35951, 0, 0, 0),
(900145, 6, 35948, 0, 0, 0),
(900145, 7, 35947, 0, 0, 0),
(900146, 0, 39684, 0, 0, 0),
(900146, 1, 40533, 0, 0, 0),
(900146, 2, 44501, 0, 0, 0),
(900146, 3, 44500, 0, 0, 0),
(900146, 4, 44499, 0, 0, 0),
(900146, 5, 51809, 0, 0, 0);

INSERT INTO `npc_spellclick_spells` (`npc_entry`, `spell_id`, `cast_flags`, `user_type`) VALUES
(401039, 61424, 1, 0),
(402265, 61424, 1, 0);

INSERT INTO `vehicle_dbc` (`ID`, `Flags`, `TurnSpeed`, `PitchSpeed`, `PitchMin`, `PitchMax`, `SeatID_1`, `SeatID_2`, `SeatID_3`, `SeatID_4`, `SeatID_5`, `SeatID_6`, `SeatID_7`, `SeatID_8`, `MouseLookOffsetPitch`, `CameraFadeDistScalarMin`, `CameraFadeDistScalarMax`, `CameraPitchOffset`, `FacingLimitRight`, `FacingLimitLeft`, `MsslTrgtTurnLingering`, `MsslTrgtPitchLingering`, `MsslTrgtMouseLingering`, `MsslTrgtEndOpacity`, `MsslTrgtArcSpeed`, `MsslTrgtArcRepeat`, `MsslTrgtArcWidth`, `MsslTrgtImpactRadius_1`, `MsslTrgtImpactRadius_2`, `MsslTrgtArcTexture`, `MsslTrgtImpactTexture`, `MsslTrgtImpactModel_1`, `MsslTrgtImpactModel_2`, `CameraYawOffset`, `UilocomotionType`, `MsslTrgtImpactTexRadius`, `VehicleUIIndicatorID`, `PowerDisplayID_1`, `PowerDisplayID_2`, `PowerDisplayID_3`) VALUES
(900000, 1073741824, 3.142, 3.142, 0.0, 0.0, 0, 900000, 900001, 0, 0, 0, 0, 0, 0.0, 1.0, 1.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, '', '', '', '', 0.0, 0, 0.0, 225, 0, 0, 0),
(900001, 1073741824, 3.142, 3.142, 0.0, 0.0, 0, 900002, 0, 0, 0, 0, 0, 0, 0.0, 1.0, 1.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, '', '', '', '', 0.0, 0, 0.0, 0, 0, 0, 0),
(900002, 1073741824, 3.142, 3.142, 0.0, 0.0, 0, 900003, 900004, 900005, 900006, 0, 0, 0, 0.0, 1.0, 1.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, '', '', '', '', 0.0, 0, 0.0, 0, 0, 0, 0);

INSERT INTO `vehicleseat_dbc` (`ID`, `Flags`, `AttachmentID`, `AttachmentOffsetX`, `AttachmentOffsetY`, `AttachmentOffsetZ`, `EnterPreDelay`, `EnterSpeed`, `EnterGravity`, `EnterMinDuration`, `EnterMaxDuration`, `EnterMinArcHeight`, `EnterMaxArcHeight`, `EnterAnimStart`, `EnterAnimLoop`, `RideAnimStart`, `RideAnimLoop`, `RideUpperAnimStart`, `RideUpperAnimLoop`, `ExitPreDelay`, `ExitSpeed`, `ExitGravity`, `ExitMinDuration`, `ExitMaxDuration`, `ExitMinArcHeight`, `ExitMaxArcHeight`, `ExitAnimStart`, `ExitAnimLoop`, `ExitAnimEnd`, `PassengerYaw`, `PassengerPitch`, `PassengerRoll`, `PassengerAttachmentID`, `VehicleEnterAnim`, `VehicleExitAnim`, `VehicleRideAnimLoop`, `VehicleEnterAnimBone`, `VehicleExitAnimBone`, `VehicleRideAnimLoopBone`, `VehicleEnterAnimDelay`, `VehicleExitAnimDelay`, `VehicleAbilityDisplay`, `EnterUISoundID`, `ExitUISoundID`, `UiSkin`, `FlagsB`, `CameraEnteringDelay`, `CameraEnteringDuration`, `CameraExitingDelay`, `CameraExitingDuration`, `CameraOffsetX`, `CameraOffsetY`, `CameraOffsetZ`, `CameraPosChaseRate`, `CameraFacingChaseRate`, `CameraEnteringZoom`, `CameraSeatZoomMin`, `CameraSeatZoomMax`) VALUES
(900000, -570392565, 14, 0.0, 0.0, -0.6, 0.0, 10.0, 19.290001, 0.6, 1.0, 1.5, 4.0, 37, 38, -1, 102, 128, 123, 0.0, 10.0, 19.290001, 0.6, 2.0, 1.5, 2.0, 37, 38, 39, -1.570796, 0.0, 0.0, -1, 226, 107, 158, 1, 1, 1, 0.0, 0.0, 1, 0, 0, 0, 1073741872, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
(900001, -570392565, 13, 0.0, 0.0, -0.6, 0.0, 10.0, 19.290001, 0.6, 1.0, 1.5, 4.0, 37, 38, -1, 102, 128, 123, 0.0, 10.0, 19.290001, 0.6, 2.0, 1.5, 2.0, 37, 38, 39, 1.570796, 0.0, 0.0, -1, 226, 107, 158, 1, 1, 1, 0.0, 0.0, 1, 0, 0, 0, 1073741872, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
(900002, -632520693, 21, 0.0, 0.0, 0.0, 0.0, 10.0, 19.290001, 0.75, 1.5, 1.0, 3.0, 37, 38, -1, 91, 128, 123, 0.0, 10.0, 19.290001, 0.5, 1.0, 1.0, 4.0, 37, 38, 39, 0.0, 0.0, 0.0, -1, 226, 107, 158, 1, 1, 1, 0.0, 0.0, 1, 0, 0, 0, 1073741872, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
(900003, -632520693, 21, 1.2, 0.0, -0.4, 0.0, 10.0, 19.290001, 0.75, 1.5, 1.0, 3.0, 37, 38, -1, 97, 128, 123, 0.0, 10.0, 19.290001, 0.5, 1.0, 1.0, 4.0, 37, 38, 39, 0.0, 0.0, 0.0, -1, 226, 107, 158, 1, 1, 1, 0.0, 0.0, 1, 0, 0, 0, 1073741872, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
(900004, -632520693, 21, 0.0, -1.2, -0.4, 0.0, 10.0, 19.290001, 0.75, 1.5, 1.0, 3.0, 37, 38, -1, 97, 128, 123, 0.0, 10.0, 19.290001, 0.5, 1.0, 1.0, 4.0, 37, 38, 39, -1.570796, 0.0, 0.0, -1, 226, 107, 158, 1, 1, 1, 0.0, 0.0, 1, 0, 0, 0, 1073741872, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
(900005, -632520693, 21, -1.2, 0.0, -0.4, 0.0, 10.0, 19.290001, 0.75, 1.5, 1.0, 3.0, 37, 38, -1, 97, 128, 123, 0.0, 10.0, 19.290001, 0.5, 1.0, 1.0, 4.0, 37, 38, 39, 3.141593, 0.0, 0.0, -1, 226, 107, 158, 1, 1, 1, 0.0, 0.0, 1, 0, 0, 0, 1073741872, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0),
(900006, -632520693, 21, 0.0, 1.2, -0.4, 0.0, 10.0, 19.290001, 0.75, 1.5, 1.0, 3.0, 37, 38, -1, 97, 128, 123, 0.0, 10.0, 19.290001, 0.5, 1.0, 1.0, 4.0, 37, 38, 39, 1.570796, 0.0, 0.0, -1, 226, 107, 158, 1, 1, 1, 0.0, 0.0, 1, 0, 0, 0, 1073741872, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);

-- Where a passenger lands when it leaves the seat: the rows of 2765 (right) and 2764 (left).
INSERT INTO `vehicle_seat_addon` SELECT 900000, `SeatOrientation`, `ExitParamX`, `ExitParamY`, `ExitParamZ`, `ExitParamO`, `ExitParamValue` FROM `vehicle_seat_addon` WHERE `SeatEntry` = 2765;
INSERT INTO `vehicle_seat_addon` SELECT 900001, `SeatOrientation`, `ExitParamX`, `ExitParamY`, `ExitParamZ`, `ExitParamO`, `ExitParamValue` FROM `vehicle_seat_addon` WHERE `SeatEntry` = 2764;

INSERT INTO `vehicle_template_accessory` (`entry`, `accessory_entry`, `seat_id`, `minion`, `description`, `summontype`, `summontimer`) VALUES
(401039, 900141, 1, 0, 'Mighty Caravan Brutosaur - Merchant Razzik', 6, 30000),
(401039, 900142, 2, 0, 'Mighty Caravan Brutosaur - Collector Vexa', 6, 30000),
(402265, 900149, 1, 0, 'Trader''s Gilded Brutosaur - Tilly Coinwhistle', 6, 30000),
(402265, 900150, 2, 0, 'Trader''s Gilded Brutosaur - Gizzy Coinwhistle', 6, 30000);
