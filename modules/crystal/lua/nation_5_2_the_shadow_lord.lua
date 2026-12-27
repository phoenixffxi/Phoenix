-----------------------------------
-- Nation 5-2 The Shadow Lord: event 6 plays inside the battlefield entry event 32000 and event 7 inside the win event
-- 32001 on clients before their splits.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_nation_5_2_the_shadow_lord')
-----------------------------------

local splitEntryClient = '20110914_0' -- event 6
local splitWinClient   = '20151103_0' -- event 7

local missionFiles =
{
    'scripts/missions/sandoria/5_2_The_Shadow_Lord',
    'scripts/missions/bastok/5_2_Xarcabard_Land_of_Truths',
    'scripts/missions/windurst/5_2_The_Shadow_Awaits',
}

local function overrideThroneRoom(mission, throneRoom)
    local coreZoneIn  = throneRoom.onZoneIn
    local coreFinish6 = throneRoom.onEventFinish[6]
    local coreFinish7 = throneRoom.onEventFinish[7]

    throneRoom.onZoneIn = function(player, prevZone)
        -- The door only opens the battlefield menu once event 6 has played.
        if
            not player:isClientVersionAfter(splitEntryClient, true) and
            player:getMissionStatus(mission.areaId) == 2
        then
            coreFinish6(player, 6, 0)
        end

        if player:isClientVersionAfter(splitWinClient, true) then
            return coreZoneIn(player, prevZone)
        end
    end

    -- The core win handler reloads the zone for event 7. Give its reward here instead.
    throneRoom.afterZoneIn = function(player)
        if
            not player:isClientVersionAfter(splitWinClient, true) and
            player:getMissionStatus(mission.areaId) == 3 and
            mission:getVar(player, 'PostBattle') == 1
        then
            coreFinish7(player, 7, 0)
        end
    end
end

m:addOverride('xi.server.onServerStart', function()
    super()

    for _, missionFile in ipairs(missionFiles) do
        xi.module.modifyInteractionEntry(missionFile, function(mission)
            for _, section in ipairs(mission.sections) do
                if section[xi.zone.THRONE_ROOM] then
                    overrideThroneRoom(mission, section[xi.zone.THRONE_ROOM])
                end
            end
        end)
    end
end)

return m
