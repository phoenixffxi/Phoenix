-- Guide Beret and Sprout Beret had no skill-up bonus before the August 2017 update
-- Source: https://forum.square-enix.com/ffxi/threads/52969
DELETE FROM `item_mods` WHERE `itemId` IN (15198, 15199) AND `modId` IN (64, 65); -- COMBAT_SKILLUP_RATE, MAGIC_SKILLUP_RATE
