-----------------------------------
-- Phoenix version of systems/chocobo_raising/digging.lua.
-- phoenix/lua/globals/hobbies/chocobo_digging replaces xi.chocoboDig.start with era digging, keeps the daily dig count
-- in an account var, and gives a registered chocobo era Burrow and Bore. Its stats do nothing for digging.
-----------------------------------
local ffi = require('ffi')

local zoneId     = xi.zone.EAST_RONFAURE
local foundItem  = xi.item.LITTLE_WORM
local burrowItem = xi.item.CHAMOMILE
local boreItem   = xi.item.ARROWWOOD_LOG
local greens     = xi.item.BUNCH_OF_GYSAHL_GREENS

local ability = xi.chocoboRaising.ability
local whistle = xi.chocoboRaising.whistle

-- Amateur digging accuracy.
local accuracy = xi.chocoboDig.accuracy[xi.craftRank.AMATEUR]

describe('Chocobo digging', function()
    ---@type CClientEntityPair
    local player

    local originalTable
    local originalAbilityTable

    -- The regular roll (1 to 100), each Burrow and Bore try (1 to 200) and the order of the two tries (1 to 2) come from
    -- the front of these lists, and 1 once empty.
    local percentRolls
    local secondRolls
    local tableRolls
    local digging
    local entries

    -- Runs out the cooldowns. A last dig time of 0 would also switch off the same-spot rule; moveOn leaves the spot.
    local function dig(moveOn)
        player:setLocalVar('ZoneInTime', 0)
        player:setLocalVar('[DIG]LastDigTime', 1)
        if moveOn then
            player:setLocalVar('[DIG]LastXPos', 5000)
            player:setLocalVar('[DIG]LastXPosSign', 0)
        end

        local packet = ffi.new('uint8_t[28]')
        local id     = player:getID()
        for byte = 0, 3 do
            packet[4 + byte] = bit.band(bit.rshift(id, byte * 8), 0xFF)
        end

        packet[8]  = bit.band(player:getTargID(), 0xFF)
        packet[9]  = bit.rshift(player:getTargID(), 8)
        packet[10] = 0x11

        entries = nil
        digging = true
        player.packets:send(0x01A, packet, assert(ffi.sizeof(packet)))
        digging = false
    end

    -- The whistle and /mount both set the personal chocobo flag on the registered chocobo.
    local function ridePersonal(fields)
        local bird =
        {
            color              = xi.chocoboRaising.color.YELLOW,
            appearance         = 0,
            strength           = 0,
            endurance          = 0,
            discernment        = 0,
            receptivity        = 0,
            ability1           = ability.NONE,
            ability2           = ability.NONE,
            weather_preference = 0,
        }

        for key, value in pairs(fields) do
            bird[key] = value
        end

        player:delStatusEffectSilent(xi.effect.MOUNTED)
        player:registerChocobo(whistle.registration(bird))
        player:addStatusEffect(xi.effect.MOUNTED, { power = xi.mount.CHOCOBO, duration = 1800, origin = player, subPower = xi.chocoboRaising.personalChocoboFlag, silent = true })
    end

    local function rideRental()
        player:delStatusEffectSilent(xi.effect.MOUNTED)
        player:addStatusEffect(xi.effect.MOUNTED, { power = xi.mount.CHOCOBO, duration = 1800, origin = player, silent = true })
    end

    local function weightOf(itemId)
        for _, entry in ipairs(assert(entries, 'Expected an item roll')) do
            if entry.itemId == itemId then
                return entry.weight
            end
        end

        return nil
    end

    before_each(function()
        xi.test.world:setSetting('main.DIG_FATIGUE', 100)

        player = xi.test.world:spawnPlayer({ zone = zoneId, level = 20 })
        player:setGMLevel(0)
        player:deleteRaisedChocobo()
        player:addKeyItem(xi.keyItem.CHOCOBO_LICENSE)
        rideRental()
        player:setWeather(xi.weather.NONE)
        player:addItem(greens, 12)
        xi.chocoboDig.updateFatigue(player, 0)

        -- One row each, so any item roll finds it.
        originalTable = xi.chocoboDig.zoneTable[zoneId]
        xi.chocoboDig.zoneTable[zoneId] = { { foundItem, xi.craftRank.AMATEUR, 500, 500, 500, 500, 500, 500, 500, 500, 500, 500, 500 } }

        originalAbilityTable = xi.chocoboDig.abilityTable
        xi.chocoboDig.abilityTable =
        {
            [ability.BURROW] = { [zoneId] = { { burrowItem, xi.craftRank.AMATEUR, 500, 500, 500, 500, 500, 500, 500, 500, 500, 500, 500 } } },
            [ability.BORE]   = { [zoneId] = { { boreItem, xi.craftRank.AMATEUR, 500, 500, 500, 500, 500, 500, 500, 500, 500, 500, 500 } } },
        }

        percentRolls = {}
        secondRolls  = {}
        tableRolls   = {}
        digging      = false
        entries      = nil

        local originalRandomInt = math.randomInt
        stub('math.randomInt', function(low, high)
            if digging and low == 1 and high == 100 then
                return table.remove(percentRolls, 1) or 1
            end

            if digging and low == 1 and high == 200 then
                return table.remove(secondRolls, 1) or 1
            end

            if digging and low == 1 and high == 2 then
                return table.remove(tableRolls, 1) or 1
            end

            return originalRandomInt(low, high)
        end)

        local originalSelect = utils.selectFromLootGroups
        stub('utils.selectFromLootGroups', function(actor, lootTable)
            entries = lootTable[1]

            return originalSelect(actor, lootTable)
        end)
    end)

    after_each(function()
        xi.chocoboDig.zoneTable[zoneId] = originalTable
        xi.chocoboDig.abilityTable      = originalAbilityTable
        player:deleteRaisedChocobo()
    end)

    it('finds an item and counts the dig on the account', function()
        dig(true)

        assert(player:getItemCount(greens) == 11, 'the dig did not run')
        player.assert:hasItem(foundItem)
        assert(player:getAccountVar('[DIG]DigCount') == 1, 'dig not counted in the account var')
        assert(player:getCharVar('[DIG]DigCount') == 0, 'dig also counted on the character')
    end)

    it('finds nothing and counts nothing when the accuracy roll misses', function()
        percentRolls = { accuracy + 1 }
        dig(true)

        assert(player:getItemCount(greens) == 11, 'the dig did not run')
        player.assert.no:hasItem(foundItem)
        assert(xi.chocoboDig.fetchFatigue(player) == 0, 'a missed dig was counted')
    end)

    it('finds nothing in the spot it just dug', function()
        dig(true)
        dig(false)

        assert(player:getItemCount(greens) == 10, 'both digs did not run')
        assert(player:getItemCount(foundItem) == 1, 'found a second item in the same spot')
        assert(xi.chocoboDig.fetchFatigue(player) == 1, 'the empty dig was counted')
    end)

    it('finds nothing at the daily limit', function()
        xi.chocoboDig.updateFatigue(player, xi.settings.main.DIG_FATIGUE)
        dig(true)

        assert(player:getItemCount(greens) == 11, 'the dig did not run')
        player.assert.no:hasItem(foundItem)
    end)

    describe('Burrow and Bore', function()
        it('give a registered chocobo one more try at half the accuracy after the regular roll misses', function()
            ridePersonal({ ability1 = ability.BURROW, ability2 = ability.BORE })
            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy }
            dig(true)

            assert(player:getItemCount(greens) == 11, 'the dig did not run')
            player.assert.no:hasItem(foundItem)
            assert(player:hasItem(burrowItem) ~= player:hasItem(boreItem), 'Expected exactly one Burrow or Bore item')
            assert(xi.chocoboDig.fetchFatigue(player) == 1, 'Expected the find counted toward the daily limit')
            assert(player:getCharVar('[DIG]ExperiencePoints') > 0, 'Expected digging experience for the find')
        end)

        it('give Bore its own try when the Burrow try misses', function()
            ridePersonal({ ability1 = ability.BURROW, ability2 = ability.BORE })
            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy + 1, accuracy }
            dig(true)

            assert(#secondRolls == 0, 'Expected a try for each ability')
            assert(weightOf(burrowItem) == nil, 'Expected only the Bore table rolled')
            player.assert.no:hasItem(burrowItem)
            player.assert:hasItem(boreItem)
            assert(xi.chocoboDig.fetchFatigue(player) == 1, 'Expected one find counted')
        end)

        it('try Burrow and Bore in a random order when the chocobo has both', function()
            ridePersonal({ ability1 = ability.BURROW, ability2 = ability.BORE })

            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy }
            tableRolls   = { 1 }
            dig(true)
            player.assert:hasItem(burrowItem)
            player.assert.no:hasItem(boreItem)

            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy }
            tableRolls   = { 2 }
            dig(true)

            assert(#tableRolls == 0, 'Expected a roll for the order')
            assert(player:getItemCount(burrowItem) == 1, 'Expected Bore tried first on the second dig')
            player.assert:hasItem(boreItem)
        end)

        it('find nothing when both tries miss too', function()
            ridePersonal({ ability1 = ability.BURROW, ability2 = ability.BORE })
            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy + 1, accuracy + 1 }
            dig(true)

            assert(player:getItemCount(greens) == 11, 'the dig did not run')
            assert(#percentRolls == 0 and #secondRolls == 0, 'Expected all three tries rolled')
            player.assert.no:hasItem(foundItem)
            player.assert.no:hasItem(burrowItem)
            player.assert.no:hasItem(boreItem)
            assert(xi.chocoboDig.fetchFatigue(player) == 0, 'Expected nothing counted')
        end)

        it('are not rolled when the regular roll finds an item', function()
            ridePersonal({ ability1 = ability.BURROW, ability2 = ability.BORE })
            dig(true)

            player.assert:hasItem(foundItem)
            player.assert.no:hasItem(burrowItem)
            player.assert.no:hasItem(boreItem)
            assert(xi.chocoboDig.fetchFatigue(player) == 1, 'Expected one find counted')
        end)

        it('roll only the tables of the abilities the chocobo has', function()
            ridePersonal({ ability1 = ability.BORE, ability2 = ability.GALLOP })
            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy }
            dig(true)

            player.assert:hasItem(boreItem)
            assert(weightOf(burrowItem) == nil, 'Expected no Burrow table without Burrow')
        end)

        it('give a rental, a chocobo without them, or a /mount with none registered nothing from their tables', function()
            -- A rental ignores the abilities of the registered chocobo.
            ridePersonal({ ability1 = ability.BURROW, ability2 = ability.BORE })
            rideRental()
            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy }
            dig(true)

            ridePersonal({ ability1 = ability.GALLOP, ability2 = ability.CANTER })
            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy }
            dig(true)

            -- /mount sets the personal flag whether or not a chocobo is registered.
            -- A blank registration (every saved property 0) counts as none, even with Burrow saved beside it.
            player:deleteRaisedChocobo()
            player:registerChocobo({ ability1 = ability.BURROW })
            player:delStatusEffectSilent(xi.effect.MOUNTED)
            player:addStatusEffect(xi.effect.MOUNTED, { power = xi.mount.CHOCOBO, duration = 1800, origin = player, subPower = xi.chocoboRaising.personalChocoboFlag, silent = true })
            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy }
            dig(true)

            assert(player:getItemCount(greens) == 9, 'the three digs did not run')
            assert(#percentRolls == 0 and #secondRolls == 1, 'Expected the regular roll and no Burrow or Bore try on the last dig')
            player.assert.no:hasItem(foundItem)
            player.assert.no:hasItem(burrowItem)
            player.assert.no:hasItem(boreItem)
        end)

        it('give night-only items only at night', function()
            xi.chocoboDig.abilityTable[ability.BURROW][zoneId] = { { xi.item.BAG_OF_TREE_CUTTINGS, xi.craftRank.CRAFTSMAN, 500, 500, 500, 500, 500, 500, 500, 500, 500, 500, 500 } }
            ridePersonal({ ability1 = ability.BURROW, ability2 = ability.BORE })

            xi.test.world:setVanaTime(12, 0)
            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy }
            dig(true)
            assert(weightOf(boreItem), 'Expected the Bore table')
            assert(weightOf(xi.item.BAG_OF_TREE_CUTTINGS) == nil, 'Expected no tree cuttings by day')

            xi.test.world:setVanaTime(22, 0)
            percentRolls = { accuracy + 1 }
            secondRolls  = { accuracy }
            dig(true)
            assert(weightOf(xi.item.BAG_OF_TREE_CUTTINGS), 'Expected tree cuttings at night')
        end)
    end)

    it('ignores the stats of a registered chocobo', function()
        local rows = xi.chocoboDig.zoneTable[zoneId]
        table.insert(rows, { xi.item.SPRIG_OF_MISTLETOE, xi.craftRank.CRAFTSMAN, 50, 50, 50, 50, 50, 50, 50, 50, 50, 50, 50 })
        ridePersonal({ endurance = 255, discernment = 255, receptivity = 255 })
        xi.chocoboDig.updateFatigue(player, xi.settings.main.DIG_FATIGUE - 1)
        dig(true)

        assert(player:getItemCount(greens) == 11, 'Expected the greens eaten')
        assert(weightOf(xi.item.SPRIG_OF_MISTLETOE) == 50, string.format('Expected the Craftsman row unchanged, got %s', tostring(weightOf(xi.item.SPRIG_OF_MISTLETOE))))
        assert(xi.chocoboDig.fetchFatigue(player) == xi.settings.main.DIG_FATIGUE, 'Expected the find counted')

        dig(true)
        assert(player:getItemCount(greens) == 10, 'the second dig did not run')
        assert(xi.chocoboDig.fetchFatigue(player) == xi.settings.main.DIG_FATIGUE, 'Expected no find past the daily limit')
    end)
end)
