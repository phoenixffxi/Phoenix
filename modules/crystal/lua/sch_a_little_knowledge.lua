-----------------------------------
-- A Little Knowledge: a client up to 20100904_2 has no event 47 (Erlene teaches Embrava and Kaustra).
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_sch_a_little_knowledge')
-----------------------------------

local legacyClient = '20100904_2'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/quests/crystalWar/A_Little_Knowledge', function(quest)
        local erlene      = quest.sections[3][xi.zone.THE_ELDIEME_NECROPOLIS_S]['Erlene']
        local coreTrigger = erlene.onTrigger

        erlene.onTrigger = function(player, npc)
            if player:isClientVersionAfter(legacyClient) then
                return coreTrigger(player, npc)
            end

            return quest:event(15):replaceDefault()
        end
    end)
end)

return m
