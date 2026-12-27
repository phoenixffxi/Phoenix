-----------------------------------
-- BLU limit break The Beast Within: event 6 plays inside the battlefield win event 32001 on clients before the split.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_blu_lb_the_beast_within')
-----------------------------------

local splitSceneClient = '20151103_0'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/quests/ahtUrhgan/BLU_LB_The_Beast_Within', function(quest)
        local finish          = quest.sections[2][xi.zone.JADE_SEPULCHER].onEventFinish
        local coreFinish6     = finish[6]
        local coreFinish32001 = finish[32001]

        finish[32001] = function(player, csid, option, npc)
            if player:isClientVersionAfter(splitSceneClient, true) then
                return coreFinish32001(player, csid, option, npc)
            end

            if player:getLocalVar('battlefieldWin') == xi.battlefield.id.BEAST_WITHIN then
                coreFinish6(player, 6, 0, npc)
            end
        end
    end)
end)

return m
