-- The looks of looks/looks.tsv. Run it after mod_retail_collection_uninstall.sql.
DELETE FROM `creature_model_info` WHERE `DisplayID` BETWEEN 900005 AND 900006;
DELETE FROM `creaturedisplayinfo_dbc` WHERE `ID` BETWEEN 900005 AND 900006;
DELETE FROM `creaturemodeldata_dbc` WHERE `ID` BETWEEN 900000 AND 900001;
