-----------------------------------
-- Apocalypse Nigh: event 7 plays inside the battlefield win event 32001 on clients before the split.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_apocalypse_nigh')
-----------------------------------

local splitSceneClient = '20110427_0'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/quests/jeuno/Apocalypse_Nigh', function(quest)
        local empyrealParadox = quest.sections[2][xi.zone.EMPYREAL_PARADOX]
        local coreZoneIn      = empyrealParadox.onZoneIn
        local coreFinish7     = empyrealParadox.onEventFinish[7]
        local coreFinish32001 = empyrealParadox.onEventFinish[32001]

        empyrealParadox.onZoneIn = function(player, prevZone)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreZoneIn(player, prevZone)
            end
        end

        empyrealParadox.onEventFinish[32001] = function(player, csid, option, npc)
            local progressBefore = quest:getVar(player, 'Prog')

            coreFinish32001(player, csid, option, npc)

            -- Won just now: give the title and the warp to Al'Taieu that come with event 7.
            if
                not player:isClientVersionAfter(splitSceneClient, true) and
                progressBefore == 3 and
                quest:getVar(player, 'Prog') == 4
            then
                coreFinish7(player, 7, 0, npc)
            end
        end
    end)
end)

return m
