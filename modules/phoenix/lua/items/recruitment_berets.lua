-----------------------------------
-- Guide Beret and Sprout Beret before they granted capacity and experience point bonuses
-- The Guide matches the level of a Sprout they invited for 30 minutes, and that Sprout can lift it
-- Phoenix: the Guide earns experience points at the matched level, with no Level Sync penalty,
--          the match ends when that Sprout leaves the party or the area,
--          and the Guide cannot match in the area of an Eco-Warrior quest they are on
-- Date  : 2017-08-03 (JST), bonuses added
-- Source: https://forum.square-enix.com/ffxi/threads/52969
-- Notes : https://wiki.ffo.jp/html/2877.html
--         https://wiki.ffo.jp/html/1552.html
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('phoenix_recruitment_berets')

-- Eco-Warrior sets its own level restriction in these areas
local ecoWarriorQuests =
{
    [xi.zone.ORDELLES_CAVES   ] = { log = xi.questLog.SANDORIA, id = xi.quest.id.sandoria.ECO_WARRIOR },
    [xi.zone.GUSGEN_MINES     ] = { log = xi.questLog.BASTOK,   id = xi.quest.id.bastok.ECO_WARRIOR   },
    [xi.zone.MAZE_OF_SHAKHRAMI] = { log = xi.questLog.WINDURST, id = xi.quest.id.windurst.ECO_WARRIOR },
}

local function onGuideBeretCheck(target, item, caster)
    -- Refused in every state that also refuses Level Sync
    if
        caster:hasStatusEffect(xi.effect.LEVEL_RESTRICTION) or
        caster:hasStatusEffect(xi.effect.LEVEL_SYNC) or
        caster:hasStatusEffect(xi.effect.SJ_RESTRICTION) or
        caster:hasStatusEffect(xi.effect.CONFRONTATION) or
        caster:hasStatusEffect(xi.effect.BATTLEFIELD)
    then
        return xi.msg.basic.ITEM_UNABLE_TO_USE
    end

    local ecoWarrior = ecoWarriorQuests[caster:getZoneID()]
    if
        ecoWarrior and
        caster:getQuestStatus(ecoWarrior.log, ecoWarrior.id) == xi.questStatus.QUEST_ACCEPTED
    then
        return xi.msg.basic.ITEM_UNABLE_TO_USE
    end

    if
        target:getEquipID(xi.slot.HEAD) ~= xi.item.SPROUT_BERET or
        target:getJobLevel(target:getMainJob()) > 50 or
        not GetWorldPassInvite(caster:getID(), target:getID())
    then
        return xi.msg.basic.ITEM_CANNOT_USE_ON
    end

    return 0
end

m:addOverride('xi.items.guide_beret.onItemCheck', onGuideBeretCheck)

m:addOverride('xi.items.guide_beret.onItemUse', function(target, user, item, action)
    -- Either player may have changed during the cast
    if onGuideBeretCheck(target, item, user) ~= 0 then
        return
    end

    -- Buffs and TP are lost as they are on any other level restriction
    user:delStatusEffectsByFlag(bit.bor(xi.effectFlag.DISPELABLE, xi.effectFlag.ON_ZONE))
    user:setTP(0)
    user:addStatusEffect(xi.effect.LEVEL_RESTRICTION, {
        power    = target:getMainLvl(),
        duration = 1800,
        tick     = 3,
        origin   = target,
        subType  = xi.item.GUIDE_BERET,
    })
end)

m:addOverride('xi.items.sprout_beret.onItemCheck', function(target, item, caster)
    local restriction = target:getStatusEffect(xi.effect.LEVEL_RESTRICTION, xi.item.GUIDE_BERET)
    if
        not restriction or
        restriction:getOriginID() ~= caster:getID()
    then
        return xi.msg.basic.ITEM_CANNOT_USE_ON
    end

    return 0
end)

m:addOverride('xi.items.sprout_beret.onItemUse', function(target, user, item, action)
    target:delStatusEffect(xi.effect.LEVEL_RESTRICTION, xi.item.GUIDE_BERET)
end)

-- The match lasts only while the Sprout is in the Guide's party and area
m:addOverride('xi.effects.level_restriction.onEffectTick', function(target, effect)
    super(target, effect)

    if effect:getSubType() ~= xi.item.GUIDE_BERET then
        return
    end

    for _, member in pairs(target:getParty()) do
        if
            member:getID() == effect:getOriginID() and
            member:getZoneID() == target:getZoneID()
        then
            return
        end
    end

    target:delStatusEffect(xi.effect.LEVEL_RESTRICTION, xi.item.GUIDE_BERET)
end)

-- Level Sync takes the place of a Guide Beret restriction
m:addOverride('xi.effects.level_sync.onEffectGain', function(target, effect)
    target:delStatusEffect(xi.effect.LEVEL_RESTRICTION, xi.item.GUIDE_BERET)

    super(target, effect)
end)
