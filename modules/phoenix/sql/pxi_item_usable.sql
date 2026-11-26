-- ------------------------------------------------------
-- Item Usable Changes that require a DAT edit to change
-- ------------------------------------------------------
-- Structure
-- itemid
-- name
-- validTargets
-- activation
-- animation
-- animationTime
-- maxCharges
-- useDelay
-- reuseDelay
-- aoe

-- 24 Hour cooldown and 30 second use delay on Warp Cudgel
UPDATE `item_usable` SET reuseDelay = 86400, useDelay = 30 WHERE `name` = "warp_cudgel"; -- 24 hour cooldown, 30 second use delay

-- 16 Hour cooldown and 15 second use delay on all three Exp Bands
UPDATE `item_usable` SET reuseDelay = 57600, useDelay = 15 WHERE `name` = "chariot_band"; -- 16 hour cooldown, 15 second use delay
UPDATE `item_usable` SET reuseDelay = 57600, useDelay = 15 WHERE `name` = "empress_band"; -- 16 hour cooldown, 15 second use delay
UPDATE `item_usable` SET reuseDelay = 57600, useDelay = 15 WHERE `name` = "emperor_band"; -- 16 hour cooldown, 15 second use delay

-- 24 Hour cooldown on Trick Staff II and 120 Hour cooldown on Treat Staff II
UPDATE `item_usable` SET reuseDelay = 86400 WHERE `name` = "trick_staff_ii"; -- 24 hour cooldown
UPDATE `item_usable` SET reuseDelay = 432000 WHERE `name` = "treat_staff_ii"; -- 120 hour cooldown

-- Sprout Beret and Guide Beret are used on a party member with a 3 second cast, 30 second use delay and 10 / 30 minute cooldown
-- The wearer is a valid target too, so the beret itself refuses that use with its own message
UPDATE `item_usable` SET validTargets = 3, activation = 3, useDelay = 30, reuseDelay = 600 WHERE `name` = "sprout_beret"; -- self and party member, 3 second cast, 30 second use delay, 10 minute cooldown
UPDATE `item_usable` SET validTargets = 3, activation = 3, useDelay = 30, reuseDelay = 1800 WHERE `name` = "guide_beret"; -- self and party member, 3 second cast, 30 second use delay, 30 minute cooldown
