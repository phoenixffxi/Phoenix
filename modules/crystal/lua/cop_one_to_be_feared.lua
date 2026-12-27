-----------------------------------
-- CoP 6-4 One to be Feared: events 31 and 33 play inside the battlefield events 32000 and 32001 on clients before the
-- split.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_cop_one_to_be_feared')
-----------------------------------

local splitSceneClient = '20151103_0'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/missions/cop/6_4_One_to_be_Feared', function(mission)
        local sealionsDen     = mission.sections[1][xi.zone.SEALIONS_DEN]
        local airshipDoor     = sealionsDen['_0w0']
        local coreTrigger     = airshipDoor.onTrigger
        local coreZoneIn      = sealionsDen.onZoneIn
        local coreFinish33    = sealionsDen.onEventFinish[33]
        local coreFinish32001 = sealionsDen.onEventFinish[32001]

        airshipDoor.onTrigger = function(player, npc)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreTrigger(player, npc)
            end

            local missionStatus = mission:getVar(player, 'Status')

            if missionStatus == 2 then
                mission:setVar(player, 'Status', 3)

                return Battlefield.onEntryTrigger(player, npc)
            elseif missionStatus == 4 then -- Won before this override: 33 was skipped.
                coreFinish33(player, 33, 0, npc)

                return mission:noAction()
            end
        end

        sealionsDen.onZoneIn = function(player, prevZone)
            if
                player:isClientVersionAfter(splitSceneClient, true) or
                mission:getVar(player, 'Status') ~= 4
            then
                return coreZoneIn(player, prevZone)
            end
        end

        sealionsDen.onEventFinish[32001] = function(player, csid, option, npc)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreFinish32001(player, csid, option, npc)
            end

            if
                mission:getVar(player, 'Status') == 3 and
                player:getLocalVar('battlefieldWin') == xi.battlefield.id.ONE_TO_BE_FEARED
            then
                coreFinish33(player, csid, option, npc)
            end
        end
    end)
end)

return m
