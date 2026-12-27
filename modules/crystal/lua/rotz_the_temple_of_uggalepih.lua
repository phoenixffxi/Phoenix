-----------------------------------
-- ZM4 The Temple of Uggalepih: events 7 and 8 play inside the battlefield win event 32001 on clients before the split.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_rotz_the_temple_of_uggalepih')
-----------------------------------

local splitSceneClient = '20110914_0'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/missions/rotz/04_The_Temple_of_Uggalepih', function(mission)
        local sacrificialChamber = mission.sections[1][xi.zone.SACRIFICIAL_CHAMBER]
        local coreZoneIn         = sacrificialChamber.onZoneIn
        local coreFinish8        = sacrificialChamber.onEventFinish[8]
        local coreFinish32001    = sacrificialChamber.onEventFinish[32001]

        sacrificialChamber.onZoneIn = function(player, prevZone)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreZoneIn(player, prevZone)
            end
        end

        -- Won before this override: 7 and 8 were skipped.
        sacrificialChamber.afterZoneIn = function(player)
            if
                not player:isClientVersionAfter(splitSceneClient, true) and
                player:getMissionStatus(mission.areaId) >= 1
            then
                coreFinish8(player, 8, 0)
            end
        end

        sacrificialChamber.onEventFinish[32001] = function(player, csid, option, npc)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreFinish32001(player, csid, option, npc)
            end

            if player:getLocalVar('battlefieldWin') == xi.battlefield.id.TEMPLE_OF_UGGALEPIH then
                coreFinish8(player, csid, option, npc)
                player:setPos(-329.762, -0.015, -300.172, 127, xi.zone.SACRIFICIAL_CHAMBER)
            end
        end
    end)
end)

return m
