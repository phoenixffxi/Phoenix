-----------------------------------
-- San d'Oria 9-2 The Heir to the Light: event 32005, the skippable repeat of Trion's arrival (32004), is missing on
-- clients up to 20160203_0.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_sandoria_9_2_the_heir_to_the_light')
-----------------------------------

local lastWithoutEvent = '20160203_0'

m:addOverride('xi.server.onServerStart', function()
    super()

    local content = xi.battlefield.contents[xi.battlefield.id.HEIR_TO_THE_LIGHT]
    if not content then
        return
    end

    -- Same as the core, but clients without 32005 always get 32004: the second wave spawns when either ends.
    content.groups[1].allDeath = function(battlefield, mob)
        if battlefield:getLocalVar('arrivalCS') == 1 then
            return
        end

        battlefield:setLocalVar('arrivalCS', 1)

        local battlefieldArea = battlefield:getArea()

        for _, player in pairs(battlefield:getPlayers()) do
            if
                player:isClientVersionAfter(lastWithoutEvent) and
                (
                    player:getCharVar('Mission[0][23]Intro') == 1 or
                    player:hasCompletedMission(xi.mission.log_id.SANDORIA, xi.mission.id.sandoria.THE_HEIR_TO_THE_LIGHT)
                )
            then
                player:startEvent(32005, battlefieldArea, 0, 4, 0, 15)
            else
                player:startEvent(32004, battlefieldArea, 0, 4)
            end
        end
    end
end)

return m
