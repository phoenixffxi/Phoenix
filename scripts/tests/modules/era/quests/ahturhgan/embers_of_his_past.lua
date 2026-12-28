-----------------------------------
-- Embers of His Past is not offered before WotG, and its two Mount Zhayolm targets are hidden.
-----------------------------------
local moduleTest = require('scripts.tests.helpers.modules')

describe('Era Embers of His Past', function()
    it('applies the overrides', function()
        moduleTest.assertOverridesApplied('modules/era/lua/quests/ahturhgan/embers_of_his_past.lua')
    end)

    it('is not offered once Soothing Waters is complete', function()
        local quest  = moduleTest.container('scripts/quests/ahtUrhgan/Embers_of_His_Past')
        local player = xi.test.world:spawnPlayer({ zone = xi.zone.AHT_URHGAN_WHITEGATE })
        player:completeQuest(xi.questLog.AHT_URHGAN, xi.quest.id.ahtUrhgan.SOOTHING_WATERS)

        assert(not quest.sections[1].check(player, xi.questStatus.QUEST_AVAILABLE, {}), 'Fari-Wari offers the quest')
    end)

    it('hides Sprightly Footsteps and Withered Petals', function()
        local player = xi.test.world:spawnPlayer({ zone = xi.zone.MOUNT_ZHAYOLM })
        local zone   = player:getZone()
        assert(zone, 'the player is in no zone')

        for _, name in ipairs({ 'Sprightly_Footsteps', 'Withered_Petals' }) do
            local npc = zone:queryEntitiesByName(name)[1]
            assert(npc, string.format('%s is missing from Mount Zhayolm', name))
            assert(npc:getStatus() == xi.status.DISAPPEAR, string.format('%s is visible', name))
        end
    end)
end)
