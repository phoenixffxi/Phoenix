-----------------------------------
-- DNC AF3 Comeback Queen: on a client up to 20100904_2, event 10151 plays the whole ending; 10208-10211 don't exist.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('crystal_dnc_af3_comeback_queen')
-----------------------------------

local legacyClient = '20100904_2'

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.module.modifyInteractionEntry('scripts/quests/jeuno/DNC_AF3_Comeback_Queen', function(quest)
        local upperJeuno      = quest.sections[2][xi.zone.UPPER_JEUNO]
        local coreZoneIn      = upperJeuno.onZoneIn
        local coreFinish10151 = upperJeuno.onEventFinish[10151]
        local coreFinish10211 = upperJeuno.onEventFinish[10211]

        upperJeuno.onZoneIn = function(player, prevZone)
            if player:isClientVersionAfter(legacyClient) then
                return coreZoneIn(player, prevZone)
            end

            -- Finished the show before this override: talk to Laila for the reward.
            local questProgress = quest:getVar(player, 'Prog')
            if questProgress >= 4 and questProgress <= 7 then
                quest:setVar(player, 'Prog', 8)
            end
        end

        upperJeuno.onEventFinish[10151] = function(player, csid, option, npc)
            -- Option 0: the audience was lost, try again tomorrow.
            if player:isClientVersionAfter(legacyClient) or option == 0 then
                return coreFinish10151(player, csid, option, npc)
            end

            -- Gives the Dancer's Casaque, or leaves it with Laila if the inventory is full.
            coreFinish10211(player, 10211, 0, npc)
        end
    end)
end)

return m
