-----------------------------------
-- CoP 8-4 Dawn: event 6 plays inside the battlefield win event 32001 on clients before the split.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_cop_dawn')
-----------------------------------

local splitSceneClient = '20110427_0'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/missions/cop/8_4_Dawn', function(mission)
        local empyrealParadox = mission.sections[2][xi.zone.EMPYREAL_PARADOX]
        local coreZoneIn      = empyrealParadox.onZoneIn

        -- The win event leaves Status 2 and reloads the zone. Go straight to event 3.
        empyrealParadox.onZoneIn = function(player, prevZone)
            if
                not player:isClientVersionAfter(splitSceneClient, true) and
                mission:getVar(player, 'Status') == 2
            then
                mission:setVar(player, 'Status', 3)
            end

            return coreZoneIn(player, prevZone)
        end
    end)
end)

return m
