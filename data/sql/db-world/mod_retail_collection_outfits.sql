-- The looks of looks/outfits.tsv: the pets that are characters in clothes (Guild Page 900021 and 900022, Guild Herald 900023 and 900024, Rotten Little Helper 900028). Written by hand; looks/outfit_build.py adds the same displays to the client and stops the build when they differ.
-- Character models 49 (human male), 51 (orc male), and 182 (gnome male) are stock. Their clothes come from the client's CreatureDisplayInfoExtra rows, which only the client draws.
DELETE FROM `creaturedisplayinfo_dbc` WHERE `ID` IN (900021, 900022, 900023, 900024, 900028);
INSERT INTO `creaturedisplayinfo_dbc` (`ID`, `ModelID`, `SoundID`, `ExtendedDisplayInfoID`, `CreatureModelScale`, `CreatureModelAlpha`, `TextureVariation_1`, `TextureVariation_2`, `TextureVariation_3`, `PortraitTextureName`, `BloodLevel`, `BloodID`, `NPCSoundID`, `ParticleColorID`, `CreatureGeosetData`, `ObjectEffectPackageID`) VALUES
(900021, 49, 0, 900000, 1, 255, '', '', '', '', 1, 0, 0, 0, 0, 0),
(900022, 51, 0, 900001, 1, 255, '', '', '', '', 1, 0, 0, 0, 0, 0),
(900023, 49, 0, 900002, 1, 255, '', '', '', '', 1, 0, 0, 0, 0, 0),
(900024, 51, 0, 900003, 1, 255, '', '', '', '', 1, 0, 0, 0, 0, 0),
(900028, 182, 0, 900004, 0.4, 255, '', '', '', '', 1, 0, 0, 0, 0, 0);

DELETE FROM `creature_model_info` WHERE `DisplayID` IN (900021, 900022, 900023, 900024, 900028);
INSERT INTO `creature_model_info` (`DisplayID`, `BoundingRadius`, `CombatReach`, `Gender`, `DisplayID_Other_Gender`) VALUES
(900021, 0.306, 1.5, 0, 0),
(900022, 0.372, 1.5, 0, 0),
(900023, 0.306, 1.5, 0, 0),
(900024, 0.372, 1.5, 0, 0),
(900028, 0.1236, 0.6, 0, 0);
