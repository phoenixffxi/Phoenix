-----------------------------------
-- ZM8 Return to Delkfutt's Tower: event 17 plays inside the battlefield win event 32001 on clients before the split.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_rotz_return_to_delkfutts_tower')
-----------------------------------

local splitSceneClient = '20151103_0'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/missions/rotz/08_Return_to_Delkfutts_Tower', function(mission)
        local stellarFulcrum  = mission.sections[1][xi.zone.STELLAR_FULCRUM]
        local coreZoneIn      = stellarFulcrum.onZoneIn
        local coreFinish17    = stellarFulcrum.onEventFinish[17]
        local coreFinish32001 = stellarFulcrum.onEventFinish[32001]

        stellarFulcrum.onZoneIn = function(player, prevZone)
            if
                player:isClientVersionAfter(splitSceneClient, true) or
                player:getMissionStatus(mission.areaId) ~= 2
            then
                return coreZoneIn(player, prevZone)
            end
        end

        -- Won before this override: 17 was skipped.
        stellarFulcrum.afterZoneIn = function(player)
            if
                not player:isClientVersionAfter(splitSceneClient, true) and
                player:getMissionStatus(mission.areaId) == 2
            then
                coreFinish17(player, 17, 0)
            end
        end

        stellarFulcrum.onEventFinish[32001] = function(player, csid, option, npc)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreFinish32001(player, csid, option, npc)
            end

            if player:getLocalVar('battlefieldWin') == xi.battlefield.id.RETURN_TO_DELKFUTTS_TOWER then
                coreFinish17(player, csid, option, npc)
                player:setPos(-519.99, 1.076, -19.943, 64, xi.zone.STELLAR_FULCRUM)
            end
        end
    end)
end)

return m
