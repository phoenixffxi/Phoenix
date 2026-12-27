-----------------------------------
-- CoP 1-1 The Rites of Life: begin the mission when the intro ends with option 0, and complete it when Monberaux's
-- event 10 ends, for clients before 20110706_0.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_cop_rites_of_life')
-----------------------------------

local splitSceneClient = '20110706_0'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/missions/cop/1_1_The_Rites_of_Life', function(mission)
        local lowerDelkfutt = mission.sections[1][xi.zone.LOWER_DELKFUTTS_TOWER]
        local upperJeuno    = mission.sections[3][xi.zone.UPPER_JEUNO]
        local coreFinish10  = upperJeuno.onEventFinish[10]

        lowerDelkfutt.onEventFinish[22] = function(player, csid, option, npc)
            if option == 1 then
                player:startEvent(36, { isHidden = true })
                return
            end

            mission:begin(player)
            mission:setVar(player, 'Status', 1)
        end

        upperJeuno.onEventFinish[10] = function(player, csid, option, npc)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreFinish10(player, csid, option, npc)
            end

            mission:complete(player)
        end
    end)
end)

return m
