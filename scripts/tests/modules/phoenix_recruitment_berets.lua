-----------------------------------
-- Guide Beret and Sprout Beret enchantments as they stood before the berets granted bonuses
-- Phoenix lets a Guide match only a Sprout they invited, and keeps the Guide earning experience points
-- Covers: modules/phoenix/lua/items/recruitment_berets.lua
-----------------------------------
describe('Module: phoenix_recruitment_berets', function()
    ---@type CClientEntityPair
    local guide
    ---@type CClientEntityPair
    local sprout

    local invited

    local guideBeret
    local sproutBeret

    before_each(function()
        guideBeret  = xi.items['guide_beret']
        sproutBeret = xi.items['sprout_beret']

        guide  = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 75 })
        sprout = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 30 })
        guide.actions:inviteToParty(sprout)
        sprout.actions:acceptPartyInvite()

        guide:addItem(xi.item.GUIDE_BERET)
        guide:equipItem(xi.item.GUIDE_BERET, nil, xi.slot.HEAD)
        sprout:addItem(xi.item.SPROUT_BERET)
        sprout:equipItem(xi.item.SPROUT_BERET, nil, xi.slot.HEAD)

        invited = true

        stub('GetWorldPassInvite', function(inviterId, inviteeId)
            if
                invited and
                inviterId == guide:getID() and
                inviteeId == sprout:getID()
            then
                return { joined = GetSystemTime(), inviteeClaims = 0, inviterClaims = 0 }
            end

            return nil
        end)
    end)

    describe('Guide Beret', function()
        it('restricts the guide to the level of their sprout for 30 minutes', function()
            assert(guideBeret.onItemCheck(sprout, nil, guide) == 0, 'use was refused')

            guideBeret.onItemUse(sprout, guide)

            local restriction = guide:getStatusEffect(xi.effect.LEVEL_RESTRICTION)
            assert(restriction, 'no level restriction')
            assert(restriction:getPower() == 30, string.format('restricted to %d', restriction:getPower()))
            assert(restriction:getDuration() == 1800000, string.format('lasts %d ms', restriction:getDuration()))
            assert(guide:getMainLvl() == 30, string.format('guide is level %d', guide:getMainLvl()))
            assert(sprout:getMainLvl() == 30, 'sprout level changed')
        end)

        it('keeps the level it matched when the sprout levels up', function()
            guideBeret.onItemUse(sprout, guide)
            sprout:setLevel(31)

            assert(guide:getMainLvl() == 30, string.format('guide is level %d', guide:getMainLvl()))
        end)

        it('wears off after 30 minutes', function()
            guideBeret.onItemUse(sprout, guide)
            xi.test.world:skipTime(1801)
            xi.test.world:tick(xi.tick.EFFECT)

            guide.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
            assert(guide:getMainLvl() == 75, string.format('guide is level %d', guide:getMainLvl()))
        end)

        it('removes buffs and TP from the guide', function()
            guide:addStatusEffect(xi.effect.PROTECT, { power = 50, duration = 1800, origin = guide })
            guide:setTP(1000)

            guideBeret.onItemUse(sprout, guide)

            guide.assert.no:hasEffect(xi.effect.PROTECT)
            assert(guide:getTP() == 0, string.format('guide has %d TP', guide:getTP()))
        end)

        it('is refused on a party member without a sprout beret', function()
            sprout:unequipItem(xi.slot.HEAD)

            assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)

        it('is refused on the guide themself with the same message', function()
            local beret = guide:findItem(xi.item.GUIDE_BERET)
            assert(beret, 'no guide beret')

            -- the use delay starts when the beret is equipped
            xi.test.world:skipTime(31)
            guide.packets:clear()
            guide.actions:useItem(guide, beret:getSlotID())
            xi.test.world:tickEntity(guide)

            local message = nil
            for _, packet in ipairs(guide.packets:getIncoming()) do
                if packet.type == 0x029 then
                    message = packet.data[0x18] + packet.data[0x19] * 0x100
                end
            end

            assert(message == xi.msg.basic.ITEM_CANNOT_USE_ON, string.format('refused with message %s', tostring(message)))
        end)

        it('is refused on a sprout the guide did not invite', function()
            invited = false

            assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)

        it('is refused on a sprout above level 50', function()
            sprout:setLevel(51)

            assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)

        it('works on a sprout at level 50', function()
            sprout:setLevel(50)

            assert(guideBeret.onItemCheck(sprout, nil, guide) == 0)
        end)

        it('is refused on a sprout above level 50 whose level is restricted', function()
            sprout:setLevel(51)
            sprout:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 20, origin = sprout })

            assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)

        it('matches the level a sprout is restricted to', function()
            sprout:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 20, origin = sprout })

            guideBeret.onItemUse(sprout, guide)

            assert(guide:getMainLvl() == 20, string.format('guide is level %d', guide:getMainLvl()))
        end)

        it('does nothing when the sprout takes the beret off during the cast', function()
            assert(guideBeret.onItemCheck(sprout, nil, guide) == 0, 'use was refused')
            sprout:unequipItem(xi.slot.HEAD)

            guideBeret.onItemUse(sprout, guide)

            guide.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
        end)

        it('leaves a level restriction gained during the cast in place', function()
            assert(guideBeret.onItemCheck(sprout, nil, guide) == 0, 'use was refused')
            guide:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 20, origin = guide })

            guideBeret.onItemUse(sprout, guide)

            assert(guide:getMainLvl() == 20, string.format('guide is level %d', guide:getMainLvl()))
            assert(sproutBeret.onItemCheck(guide, nil, sprout) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)

        it('leaves level sync gained during the cast in place', function()
            assert(guideBeret.onItemCheck(sprout, nil, guide) == 0, 'use was refused')
            guide.actions:setLevelSync(sprout)

            guideBeret.onItemUse(sprout, guide)

            guide.assert:hasEffect(xi.effect.LEVEL_SYNC)
            guide.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
        end)

        it('is refused while the guide is under another level restriction', function()
            guide:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 40, origin = guide })

            assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_UNABLE_TO_USE)
        end)

        it('is refused while the guide is level synced', function()
            guide.actions:setLevelSync(sprout)
            guide.assert:hasEffect(xi.effect.LEVEL_SYNC)

            assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_UNABLE_TO_USE)
        end)

        it('is refused while the guide cannot use a support job', function()
            guide:addStatusEffect(xi.effect.SJ_RESTRICTION, { origin = guide })

            assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_UNABLE_TO_USE)
        end)

        it('is refused while the guide is in a confrontation', function()
            guide:addStatusEffect(xi.effect.CONFRONTATION, { power = 1, origin = guide })

            assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_UNABLE_TO_USE)
        end)

        it('is refused while the guide is in a battlefield', function()
            guide:addStatusEffect(xi.effect.BATTLEFIELD, { power = 1, origin = guide })

            assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_UNABLE_TO_USE)
        end)

        for _, quest in ipairs(
            {
                { name = 'San d\'Oria', zone = xi.zone.ORDELLES_CAVES,    log = xi.questLog.SANDORIA, id = xi.quest.id.sandoria.ECO_WARRIOR },
                { name = 'Bastok',      zone = xi.zone.GUSGEN_MINES,      log = xi.questLog.BASTOK,   id = xi.quest.id.bastok.ECO_WARRIOR   },
                { name = 'Windurst',    zone = xi.zone.MAZE_OF_SHAKHRAMI, log = xi.questLog.WINDURST, id = xi.quest.id.windurst.ECO_WARRIOR },
            })
        do
            it(string.format('is refused in the area of the %s eco-warrior quest while the guide is on it', quest.name), function()
                guide:gotoZone(quest.zone)
                sprout:gotoZone(quest.zone)
                assert(guideBeret.onItemCheck(sprout, nil, guide) == 0, 'refused without the quest')

                guide:addQuest(quest.log, quest.id)
                assert(guideBeret.onItemCheck(sprout, nil, guide) == xi.msg.basic.ITEM_UNABLE_TO_USE)
            end)
        end

        it('works outside the area of an eco-warrior quest the guide is on', function()
            guide:addQuest(xi.questLog.SANDORIA, xi.quest.id.sandoria.ECO_WARRIOR)

            assert(guideBeret.onItemCheck(sprout, nil, guide) == 0)
        end)

        it('leaves a support job restriction gained during the cast in place', function()
            assert(guideBeret.onItemCheck(sprout, nil, guide) == 0, 'use was refused')
            guide:addStatusEffect(xi.effect.SJ_RESTRICTION, { origin = guide })

            guideBeret.onItemUse(sprout, guide)

            guide.assert:hasEffect(xi.effect.SJ_RESTRICTION)
            guide.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
        end)
    end)

    describe('Sprout Beret', function()
        it('lifts the restriction from the guide', function()
            guideBeret.onItemUse(sprout, guide)

            assert(sproutBeret.onItemCheck(guide, nil, sprout) == 0, 'use was refused')

            sproutBeret.onItemUse(guide, sprout)

            guide.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
            assert(guide:getMainLvl() == 75, string.format('guide is level %d', guide:getMainLvl()))
        end)

        it('is refused on a party member who is not restricted', function()
            assert(sproutBeret.onItemCheck(guide, nil, sprout) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)

        it('is refused on a restriction that did not come from a guide beret', function()
            guide:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 30, origin = sprout })

            assert(sproutBeret.onItemCheck(guide, nil, sprout) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)

        it('leaves a restriction that did not come from a guide beret in place', function()
            guide:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 30, origin = sprout })

            sproutBeret.onItemUse(guide, sprout)

            assert(guide:getMainLvl() == 30, string.format('guide is level %d', guide:getMainLvl()))
        end)

        it('is refused for a sprout the guide did not match', function()
            local other = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 30 })
            guide.actions:inviteToParty(other)
            other.actions:acceptPartyInvite()

            guideBeret.onItemUse(sprout, guide)

            assert(sproutBeret.onItemCheck(guide, nil, other) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)

        it('grants no experience point bonus', function()
            sproutBeret.onItemUse(guide, sprout)

            sprout.assert.no:hasEffect(xi.effect.DEDICATION)
            guide.assert.no:hasEffect(xi.effect.DEDICATION)
        end)
    end)

    describe('while matched', function()
        before_each(function()
            guideBeret.onItemUse(sprout, guide)
        end)

        it('lasts while the sprout stays in the party and area', function()
            xi.test.world:skipTime(3)
            xi.test.world:tick(xi.tick.EFFECT)

            assert(guide:getMainLvl() == 30, string.format('guide is level %d', guide:getMainLvl()))
        end)

        it('ends when the sprout leaves the party', function()
            sprout.actions:leaveParty()
            xi.test.world:skipTime(3)
            xi.test.world:tick(xi.tick.EFFECT)

            guide.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
            assert(guide:getMainLvl() == 75, string.format('guide is level %d', guide:getMainLvl()))
        end)

        it('ends when the sprout leaves the area', function()
            sprout:gotoZone(xi.zone.SOUTHERN_SAN_DORIA)
            xi.test.world:skipTime(3)
            xi.test.world:tick(xi.tick.EFFECT)

            guide.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
            assert(guide:getMainLvl() == 75, string.format('guide is level %d', guide:getMainLvl()))
        end)

        it('leaves a restriction that did not come from a guide beret in place', function()
            guide:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 20, tick = 3, origin = sprout })
            sprout.actions:leaveParty()
            xi.test.world:skipTime(3)
            xi.test.world:tick(xi.tick.EFFECT)

            assert(guide:getMainLvl() == 20, string.format('guide is level %d', guide:getMainLvl()))
        end)
    end)

    describe('with other level limits', function()
        before_each(function()
            guideBeret.onItemUse(sprout, guide)
        end)

        it('stops the party from level syncing', function()
            guide.actions:setLevelSync(sprout)

            guide.assert.no:hasEffect(xi.effect.LEVEL_SYNC)
            sprout.assert.no:hasEffect(xi.effect.LEVEL_SYNC)
        end)

        it('gives way to level sync', function()
            guide:addStatusEffect(xi.effect.LEVEL_SYNC, { power = 20, origin = guide })

            guide.assert.no:hasEffect(xi.effect.LEVEL_RESTRICTION)
            assert(guide:getMainLvl() == 20, string.format('guide is level %d', guide:getMainLvl()))
        end)

        it('keeps another level restriction when level sync is gained', function()
            guide:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 40, origin = guide })
            guide:addStatusEffect(xi.effect.LEVEL_SYNC, { power = 50, origin = guide })

            guide.assert:hasEffect(xi.effect.LEVEL_RESTRICTION)
        end)

        it('gives way to a lower level restriction', function()
            guide:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 20, origin = guide })

            assert(guide:getMainLvl() == 20, string.format('guide is level %d', guide:getMainLvl()))
            assert(sproutBeret.onItemCheck(guide, nil, sprout) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)

        it('gives way to a higher level restriction', function()
            guide:addStatusEffect(xi.effect.LEVEL_RESTRICTION, { power = 40, origin = guide })

            assert(guide:getMainLvl() == 40, string.format('guide is level %d', guide:getMainLvl()))
            assert(sproutBeret.onItemCheck(guide, nil, sprout) == xi.msg.basic.ITEM_CANNOT_USE_ON)
        end)
    end)

    describe('experience points', function()
        before_each(function()
            stub('GetServerVariable', function(name)
                if name == '[SyncPenalty]RatePerLevel' then
                    return 25
                end

                return 0
            end)
        end)

        it('are penalised for the guide under level sync', function()
            guide.actions:setLevelSync(sprout)

            assert(guide:getMod(xi.mod.EXP_BONUS) < 0, string.format('EXP_BONUS is %d', guide:getMod(xi.mod.EXP_BONUS)))
        end)

        it('are not penalised for the guide under a beret', function()
            guideBeret.onItemUse(sprout, guide)

            assert(guide:getMod(xi.mod.EXP_BONUS) == 0, string.format('EXP_BONUS is %d', guide:getMod(xi.mod.EXP_BONUS)))
        end)
    end)
end)
