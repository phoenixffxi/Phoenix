-----------------------------------
-- ID: 18040
-- Item: Webcutter
-- Additional Effect: Stun (vs. Vermin)
-----------------------------------
---@type TItem
local itemObject = {}

itemObject.onItemAdditionalEffect = function(actor, target, baseAttackDamage, item)
    local ecosystem = target:isMob() and target:getEcosystem() or xi.ecosystem.UNCLASSIFIED

    if ecosystem ~= xi.ecosystem.VERMIN then
        return 0, 0, 0
    end

    local pTable =
    {
        chance   = 10,
        effectId = xi.effect.STUN,
        power    = 1,
        duration = 5,
    }

    return xi.combat.action.executeAddEffectEnfeeblement(actor, target, pTable)
end

return itemObject
