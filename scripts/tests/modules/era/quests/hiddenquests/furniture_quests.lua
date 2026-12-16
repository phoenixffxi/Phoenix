-----------------------------------
-- The Armoire furniture quest holds its reward until the next conquest tally, not one minute.
-----------------------------------
local moduleTest = require('scripts.tests.helpers.modules')

describe('Era furniture quests', function()
    local questPath = 'scripts/quests/hiddenQuests/FurnitureQuest_Armoire'

    it('applies the overrides', function()
        moduleTest.assertOverridesApplied('modules/era/lua/quests/hiddenquests/furniture_quests.lua')
    end)

    it('holds the Armoire reward until the next conquest tally', function()
        local quest  = moduleTest.container(questPath)
        local player = xi.test.world:spawnPlayer({ zone = xi.zone.SOUTHERN_SAN_DORIA })

        quest.sections[2][xi.moghouse.moghouseZones[1]].armoire.onFurniturePlaced(player, nil)

        local readyTime = quest:getVar(player, 'RewardReadyTime')
        assert(readyTime == NextConquestTally(), string.format('expected %d, got %d', NextConquestTally(), readyTime))
    end)

    describe('every Mog House zone #exhaustive', function()
        it('holds the Armoire reward until the next conquest tally', function()
            local quest  = moduleTest.container(questPath)
            local player = xi.test.world:spawnPlayer({ zone = xi.zone.SOUTHERN_SAN_DORIA })

            for _, zoneId in ipairs(xi.moghouse.moghouseZones) do
                quest:setVar(player, 'RewardReadyTime', 0)
                quest.sections[2][zoneId].armoire.onFurniturePlaced(player, nil)
                assert(quest:getVar(player, 'RewardReadyTime') == NextConquestTally(), string.format('zone %d does not wait for the tally', zoneId))
            end
        end)
    end)
end)
