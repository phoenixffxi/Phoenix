-----------------------------------
-- ID: 18040
-- Item: Webcutter
-- Additional Effect: Stun (vs. Vermin)
-----------------------------------
---@type TItemWeapon
local itemObject = {}

itemObject.onAdditionalEffect = function(player, target, damage)
    if target:getEcosystem() ~= xi.ecosystem.VERMIN then
        return 0, 0, 0
    end

    local params =
    {
        chance    = 10,
        subEffect = xi.subEffect.STUN,
        addStatus = xi.effect.STUN,
        power     = 1,
        duration  = 5,
        element   = xi.element.THUNDER,
    }

    return xi.additionalEffect.procFunctions[xi.additionalEffect.procType.DEBUFF](player, target, nil, params)
end

return itemObject
