-----------------------------------
-- CoP 7-5 The Warrior's Path: events 32 and 34 play inside the battlefield events 32000 and 32001 on clients before the
-- split.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_cop_the_warriors_path')
-----------------------------------

local splitSceneClient = '20151103_0'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/missions/cop/7_5_The_Warriors_Path', function(mission)
        local sealionsDen     = mission.sections[1][xi.zone.SEALIONS_DEN]
        local airshipDoor     = sealionsDen['_0w0']
        local coreTrigger     = airshipDoor.onTrigger
        local coreZoneIn      = sealionsDen.onZoneIn
        local coreFinish34    = sealionsDen.onEventFinish[34]
        local coreFinish32001 = sealionsDen.onEventFinish[32001]

        airshipDoor.onTrigger = function(player, npc)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreTrigger(player, npc)
            end

            local missionStatus = mission:getVar(player, 'Status')

            if missionStatus == 0 then
                mission:setVar(player, 'Status', 1)

                return Battlefield.onEntryTrigger(player, npc)
            elseif missionStatus == 2 then -- Won before this override: 34 was skipped.
                coreFinish34(player, 34, 0, npc)

                return mission:noAction()
            end
        end

        sealionsDen.onZoneIn = function(player, prevZone)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreZoneIn(player, prevZone)
            end
        end

        sealionsDen.onEventFinish[32001] = function(player, csid, option, npc)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreFinish32001(player, csid, option, npc)
            end

            if
                mission:getVar(player, 'Status') == 1 and
                player:getLocalVar('battlefieldWin') == xi.battlefield.id.WARRIORS_PATH
            then
                coreFinish34(player, csid, option, npc)
            end
        end
    end)
end)

return m
