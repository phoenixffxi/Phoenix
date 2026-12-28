-----------------------------------
-- The 2007 New Year event: the sheep herd, the three kids, Dilauriome and the New Year's Gift.
-----------------------------------
local moduleTest   = require('scripts.tests.helpers.modules')
local packetReader = require('scripts.tests.helpers.packet_reader')

-- New Year's Gift has no xi.item entry.
local gifts2007 = { 4176, 4177, 4178, 4179, 4180 }
local olderGift = 4230

local kids =
{
    { zone = xi.zone.NORTHERN_SAN_DORIA, name = 'Jeanparmand', ground =   8.000, talk = 823, gift = 824 },
    { zone = xi.zone.BASTOK_MARKETS,     name = 'Bunta',       ground = -10.004, talk = 457, gift = 458 },
    { zone = xi.zone.PORT_WINDURST,      name = 'Pyru-Copyru', ground =  -8.188, talk = 626, gift = 627 },
}

local herd = { 'Mirthful_Ovis', 'Elated_Ovis', 'Smiling_Ovis', 'Estatic_Ovis', 'Playful_Ovis' }

-- The sheep's lines in West Ronfaure's text. The six fortunes are 7891 to 7896.
local greeting     = 7888
local giftGreeting = 7889
local fortune1     = 7891

describe('Phoenix New Year 2007', function()
    local player

    -- The module checks the settings on the time server tick.
    local function runEvent(year, round)
        xi.test.world:setSetting('main.NEW_YEAR_YEAR', year)
        xi.test.world:setSetting('main.NEW_YEAR_YEAR_ROUND', round)
        xi.test.world:tick(xi.tick.TIME)
    end

    local function cityNpc(zoneId, name)
        return GetZone(zoneId):queryEntitiesByName(name)[1]
    end

    local function sheep(index)
        return GetZone(xi.zone.WEST_RONFAURE):queryEntitiesByName(herd[index])[1]
    end

    local function holds2007Gift()
        for _, giftId in ipairs(gifts2007) do
            if player:hasItem(giftId) then
                return true
            end
        end

        return false
    end

    local function fillInventory()
        for _ = 1, 100 do
            if player:getFreeSlotsCount() == 0 then
                break
            end

            player:addItem(xi.item.BRONZE_DAGGER)
        end
    end

    -- True when the player was told about the item since the last packet clear. offset counts from ITEM_CANNOT_BE_OBTAINED.
    local function toldNoRoom(itemId, offset)
        for _, packet in ipairs(player.packets:getIncoming()) do
            if
                packet.type == 0x02A and
                packetReader.readU32(packet.data, 0x08) == itemId and
                packetReader.readU16(packet.data, 0x1A) % 0x8000 == zones[player:getZoneID()].text.ITEM_CANNOT_BE_OBTAINED + offset
            then
                return true
            end
        end

        return false
    end

    -- Checks everything the Mirthful Ovis has said since the last packet clear, in order.
    local function assertSheepLines(expected)
        local lines = {}
        for _, packet in ipairs(player.packets:getIncoming()) do
            if
                packet.type == 0x036 and
                packet.data[0x0C] == 2 and
                packetReader.readU32(packet.data, 0x04) == sheep(1):getID()
            then
                table.insert(lines, packetReader.readU16(packet.data, 0x0A))
            end
        end

        assert(table.concat(lines, ' ') == table.concat(expected, ' '), string.format('expected "%s", got "%s"', table.concat(expected, ' '), table.concat(lines, ' ')))
    end

    setup(function()
        -- GetZone only finds a zone a player has been in.
        local scout = xi.test.world:spawnPlayer()
        for _, zoneId in ipairs({ xi.zone.WEST_RONFAURE, xi.zone.NORTHERN_SAN_DORIA, xi.zone.BASTOK_MARKETS, xi.zone.PORT_WINDURST, xi.zone.WINDURST_JEUNO_AIRSHIP }) do
            scout:gotoZone(zoneId)
        end
    end)

    before_each(function()
        runEvent(0, 0)
        player = xi.test.world:spawnPlayer()
    end)

    teardown(function()
        -- The settings are back to their defaults here, so this tick ends the event.
        xi.test.world:tick(xi.tick.TIME)
    end)

    it('applies its overrides', function()
        moduleTest.assertOverridesApplied('modules/phoenix/lua/events/new_year_2007.lua')
    end)

    it('shows the kids, Dilauriome and the herd while it runs, and hides them after', function()
        runEvent(2007, 1)

        for _, kid in ipairs(kids) do
            assert(cityNpc(kid.zone, kid.name):getStatus() == xi.status.NORMAL, string.format('%s stayed hidden', kid.name))
        end

        assert(cityNpc(xi.zone.WINDURST_JEUNO_AIRSHIP, 'Dilauriome'):getStatus() == xi.status.NORMAL, 'Dilauriome stayed hidden')

        for i = 1, #herd do
            assert(sheep(i):getStatus() == xi.status.NORMAL, string.format('%s stayed hidden', herd[i]))
        end

        runEvent(0, 0)

        for _, kid in ipairs(kids) do
            assert(cityNpc(kid.zone, kid.name):getStatus() == xi.status.DISAPPEAR, string.format('%s stayed out', kid.name))
        end

        assert(cityNpc(xi.zone.WINDURST_JEUNO_AIRSHIP, 'Dilauriome'):getStatus() == xi.status.DISAPPEAR, 'Dilauriome stayed out')

        for i = 1, #herd do
            assert(sheep(i):getStatus() == xi.status.DISAPPEAR, string.format('%s stayed out', herd[i]))
        end
    end)

    it('starts in a zone that loads after the event did', function()
        player:gotoZone(xi.zone.EAST_RONFAURE)
        runEvent(2007, 1)

        -- Puts the zone back to how it loads, with nothing started.
        local zone = GetZone(xi.zone.EAST_RONFAURE)
        assert(zone, 'East Ronfaure never loaded')

        local lead = zone:queryEntitiesByName('Mirthful_Ovis')[1]
        assert(lead, 'East Ronfaure has no sheep')

        lead:setStatus(xi.status.DISAPPEAR)
        zone:setLocalVar('[NewYear2007]Active', 0)
        xi.test.world:tick(xi.tick.TIME)

        assert(lead:getStatus() == xi.status.NORMAL, 'East Ronfaure got no herd')
    end)

    it('tries a zone again when its NPC was not found', function()
        local trace       = {}
        local realGetZone = GetZone
        local missing     = moduleTest.standIn(trace, 'zone', { getLocalVar = 0, queryEntitiesByName = {} })
        stub('GetZone', function(zoneId)
            if
                zoneId == xi.zone.NORTHERN_SAN_DORIA or
                zoneId == xi.zone.WEST_RONFAURE
            then
                return missing
            end

            return realGetZone(zoneId)
        end)

        runEvent(2007, 1)

        -- Jeanparmand and the five sheep.
        assert(#moduleTest.callsTo(trace, 'zone:queryEntitiesByName') == 6, 'The zones were not searched')
        assert(#moduleTest.callsTo(trace, 'zone:setLocalVar') == 0, 'A zone was marked with nobody in it')
    end)

    it('gives fishing image support when a New Year\'s Gift is used', function()
        player:addItem(gifts2007[1])
        player.actions:useItem(player, player:findItem(gifts2007[1]):getSlotID())

        -- The item state ends a tick after the use.
        xi.test.world:skipTime(3)
        xi.test.world:skipTime(3)

        local effect = player:getStatusEffect(xi.effect.FISHING_IMAGERY)
        assert(effect and effect:getPower() == 1, 'No fishing image support')
        assert(not player:hasItem(gifts2007[1]), 'The gift was not used up')
    end)

    it('keeps a New Year\'s Gift while fishing image support is up', function()
        player:addStatusEffect(xi.effect.FISHING_IMAGERY, { power = 1, duration = 3600, origin = player })
        player:addItem(gifts2007[1])
        player.actions:useItem(player, player:findItem(gifts2007[1]):getSlotID())
        xi.test.world:skipTime(3)
        xi.test.world:skipTime(3)
        assert(player:hasItem(gifts2007[1]), 'The gift was used on top of the support')

        player:delStatusEffect(xi.effect.FISHING_IMAGERY)
        player.actions:useItem(player, player:findItem(gifts2007[1]):getSlotID())
        xi.test.world:skipTime(3)
        xi.test.world:skipTime(3)
        assert(not player:hasItem(gifts2007[1]), 'The gift was refused with no support up')
    end)

    describe('dates', function()
        local month
        local day
        local hour

        before_each(function()
            stub('JstMonth', function()
                return month
            end)

            stub('JstDayOfTheMonth', function()
                return day
            end)

            stub('JstHour', function()
                return hour
            end)
        end)

        it('runs from January 1 00:00 JST until January 15 17:00 JST', function()
            local rows =
            {
                { 12, 31, 23, false },
                {  1,  1,  0, true  },
                {  1, 15, 17, false },
                {  1, 15, 16, true  },
                {  1, 16,  0, false },
                {  1, 14, 23, true  },
                {  2,  1,  0, false },
            }

            for _, row in ipairs(rows) do
                month, day, hour = row[1], row[2], row[3]
                runEvent(2007, 0)

                local shown = cityNpc(xi.zone.NORTHERN_SAN_DORIA, 'Jeanparmand'):getStatus() == xi.status.NORMAL
                assert(shown == row[4], string.format('month %d day %d hour %d: shown %s', month, day, hour, tostring(shown)))
            end
        end)

        it('runs outside its dates with NEW_YEAR_YEAR_ROUND', function()
            month, day, hour = 7, 1, 0
            runEvent(2007, 1)

            assert(cityNpc(xi.zone.NORTHERN_SAN_DORIA, 'Jeanparmand'):getStatus() == xi.status.NORMAL, 'Jeanparmand stayed hidden')
        end)

        it('runs nothing for any year but 2007', function()
            month, day, hour = 1, 1, 0
            runEvent(2007, 1)
            assert(cityNpc(xi.zone.NORTHERN_SAN_DORIA, 'Jeanparmand'):getStatus() == xi.status.NORMAL, 'Jeanparmand stayed hidden for 2007')

            runEvent(2008, 1)
            assert(cityNpc(xi.zone.NORTHERN_SAN_DORIA, 'Jeanparmand'):getStatus() == xi.status.DISAPPEAR, 'Jeanparmand stayed out for 2008')
        end)
    end)

    describe('herd', function()
        before_each(function()
            -- Zones only tick with a player in them.
            player:gotoZone(xi.zone.WEST_RONFAURE)
            runEvent(2007, 1)
        end)

        it('sends the Mirthful Ovis bigger than the others', function()
            local sizes = {}
            player.packets:clear()
            player.entities:moveTo(sheep(1):getID())
            xi.test.world:skipTime(1)

            for _, packet in ipairs(player.packets:getIncoming()) do
                for i = 1, #herd do
                    -- 0x0A bit 2 marks a packet that carries the flags, and the size is bits 1 and 2 of 0x21.
                    if
                        packet.type == 0x00E and
                        packetReader.readU32(packet.data, 0x04) == sheep(i):getID() and
                        bit.band(packet.data[0x0A], 0x04) ~= 0
                    then
                        sizes[i] = bit.band(bit.rshift(packet.data[0x21], 1), 0x03)
                    end
                end
            end

            assert(sizes[1], 'The Mirthful Ovis was never sent')
            for i = 2, #herd do
                assert(sizes[i] and sizes[i] < sizes[1], string.format('%s is size %s and the Mirthful Ovis is %s', herd[i], tostring(sizes[i]), sizes[1]))
            end
        end)

        it('walks from point to point with the Mirthful Ovis in front', function()
            local lead      = sheep(1)
            local last      = sheep(5)
            local leadStart = { x = lead:getXPos(), z = lead:getZPos() }
            local lastStart = { x = last:getXPos(), z = last:getZPos() }

            xi.test.world:skipTime(5)
            assert(lead:checkDistance(leadStart.x, lead:getYPos(), leadStart.z) > 0, 'The Mirthful Ovis never set off')
            assert(last:checkDistance(lastStart.x, last:getYPos(), lastStart.z) == 0, 'The Playful Ovis set off with the Mirthful Ovis')

            -- Each skipTime moves a walker one 400 ms step.
            for _ = 1, 3000 do
                if last:getLocalVar('[NewYear2007]Point') == 3 then
                    break
                end

                xi.test.world:skipTime(1)
            end

            assert(lead:getLocalVar('[NewYear2007]Point') >= 3, 'The Mirthful Ovis stopped at its first point')
            assert(last:getLocalVar('[NewYear2007]Point') == 3, 'The Playful Ovis stopped following')
        end)

        it('stands still for about 10 seconds when the Mirthful Ovis is talked to', function()
            for _ = 1, 30 do
                xi.test.world:skipTime(1)
            end

            local lead       = sheep(1)
            local last       = sheep(5)
            local lastBefore = { x = last:getXPos(), z = last:getZPos() }
            for _ = 1, 3 do
                xi.test.world:skipTime(1)
                if last:checkDistance(lastBefore.x, last:getYPos(), lastBefore.z) > 0 then
                    break
                end
            end

            assert(last:checkDistance(lastBefore.x, last:getYPos(), lastBefore.z) > 0, 'The Playful Ovis was not walking')

            player.entities:gotoAndTrigger(lead:getID())

            local leadSpot = { x = lead:getXPos(), z = lead:getZPos() }
            local lastSpot = { x = last:getXPos(), z = last:getZPos() }
            xi.test.world:skipTime(9)

            assert(lead:checkDistance(leadSpot.x, lead:getYPos(), leadSpot.z) == 0, 'The Mirthful Ovis kept walking')
            assert(last:checkDistance(lastSpot.x, last:getYPos(), lastSpot.z) == 0, 'The Playful Ovis kept walking')

            xi.test.world:skipTime(2)
            for _ = 1, 3 do
                xi.test.world:skipTime(1)
            end

            assert(lead:checkDistance(leadSpot.x, lead:getYPos(), leadSpot.z) > 0, 'The Mirthful Ovis never walked on')
            assert(last:checkDistance(lastSpot.x, last:getYPos(), lastSpot.z) > 0, 'The Playful Ovis never walked on')
        end)

        it('pauses only once at a time', function()
            for _ = 1, 30 do
                xi.test.world:skipTime(1)
            end

            -- The followers show the pause, since only the Mirthful Ovis is talked to.
            local lead = sheep(1)
            local last = sheep(5)
            player.entities:gotoAndTrigger(lead:getID())
            xi.test.world:skipTime(5)
            player.entities:gotoAndTrigger(lead:getID())

            local lastSpot = { x = last:getXPos(), z = last:getZPos() }
            xi.test.world:skipTime(6)
            for _ = 1, 2 do
                xi.test.world:skipTime(1)
            end

            assert(last:checkDistance(lastSpot.x, last:getYPos(), lastSpot.z) > 0, 'The second talk paused the herd again')

            player.entities:gotoAndTrigger(lead:getID())
            lastSpot = { x = last:getXPos(), z = last:getZPos() }
            xi.test.world:skipTime(3)
            xi.test.world:skipTime(3)
            assert(last:checkDistance(lastSpot.x, last:getYPos(), lastSpot.z) == 0, 'The herd did not pause again once it walked on')
        end)

        it('stands still when the Mirthful Ovis is traded an item', function()
            for _ = 1, 30 do
                xi.test.world:skipTime(1)
            end

            local lead = sheep(1)
            player:addItem(xi.item.CHUNK_OF_COPPER_ORE)
            player.actions:tradeNpc(lead, { xi.item.CHUNK_OF_COPPER_ORE })
            assert(not player:hasItem(xi.item.CHUNK_OF_COPPER_ORE), 'The ore was not taken')

            local leadSpot = { x = lead:getXPos(), z = lead:getZPos() }
            xi.test.world:skipTime(5)
            assert(lead:checkDistance(leadSpot.x, lead:getYPos(), leadSpot.z) == 0, 'The Mirthful Ovis kept walking')
        end)
    end)

    describe('Mirthful Ovis', function()
        local rolls
        local picks
        local longest

        -- Trades one of an item the player is given first.
        local function tradeOne(itemId)
            player:addItem(itemId)
            player.packets:clear()
            player.actions:tradeNpc(sheep(1), { itemId })
        end

        local function dropGifts()
            for _, giftId in ipairs(gifts2007) do
                if player:hasItem(giftId) then
                    player:delItem(giftId, 1)
                end
            end
        end

        before_each(function()
            player:gotoZone(xi.zone.WEST_RONFAURE)
            runEvent(2007, 1)

            -- Percent rolls come from the queue. picks holds the fortune (6), the gift (5) and the blessing (4).
            -- A blessing lasts as long as it can when longest is true, and as short as it can otherwise.
            rolls   = {}
            picks   = { [4] = 1, [5] = 1, [6] = 1 }
            longest = false

            local realRandomInt = math.randomInt
            stub('math.randomInt', function(low, high)
                if
                    high == 100 and
                    #rolls > 0
                then
                    return table.remove(rolls, 1)
                elseif high == 60 then
                    return longest and high or low
                end

                return picks[high] or realRandomInt(low, high)
            end)
        end)

        it('greets a player who talks to it', function()
            player.packets:clear()
            player.entities:gotoAndTrigger(sheep(1):getID())
            assertSheepLines({ greeting })
        end)

        it('takes an item that sells, greets, and gives a New Year\'s Gift with the fortune', function()
            rolls = { 5, 1 }
            tradeOne(xi.item.CHUNK_OF_COPPER_ORE)

            assert(not player:hasItem(xi.item.CHUNK_OF_COPPER_ORE), 'The ore was not taken')
            assert(player:hasItem(gifts2007[1]), 'No New Year\'s Gift was given')
            assert(not player:hasStatusEffect(xi.effect.PROTECT), 'A blessing came with the gift')
            assertSheepLines({ giftGreeting, fortune1 })
        end)

        it('gives any of the five 2007 gifts', function()
            for i, giftId in ipairs(gifts2007) do
                rolls    = { 1 }
                picks[5] = i
                tradeOne(xi.item.CHUNK_OF_COPPER_ORE)
                assert(player:hasItem(giftId), string.format('Gift %d was not given', giftId))
                dropGifts()
            end
        end)

        it('gives the gift more often for items that sell for more', function()
            -- Each roll loses for the first item and wins for the second.
            local rows =
            {
                { xi.item.KNIFE,       xi.item.HARP,          10 },
                { xi.item.SACRED_MACE, xi.item.SOCKS,         15 },
                { xi.item.KILIJ,       xi.item.MIGHTY_TALWAR, 20 },
            }

            for _, row in ipairs(rows) do
                rolls = { row[3], 100 }
                tradeOne(row[1])
                assert(not player:hasItem(row[1]), string.format('Item %d was not taken', row[1]))
                assert(not holds2007Gift(), string.format('Item %d won on a roll of %d', row[1], row[3]))

                rolls = { row[3] }
                tradeOne(row[2])
                assert(holds2007Gift(), string.format('Item %d lost on a roll of %d', row[2], row[3]))
                dropGifts()
            end

            rolls = { 6, 100 }
            tradeOne(xi.item.CHUNK_OF_COPPER_ORE)
            assert(not holds2007Gift(), 'A cheap item won on a roll of 6')

            rolls = { 21, 100 }
            tradeOne(xi.item.MIGHTY_TALWAR)
            assert(not holds2007Gift(), 'A costly item won on a roll of 21')
        end)

        it('gives the gift most of the time for a La Theine Cabbage', function()
            rolls = { 76, 100 }
            tradeOne(xi.item.LA_THEINE_CABBAGE)
            assert(not player:hasItem(xi.item.LA_THEINE_CABBAGE), 'The cabbage was not taken')
            assert(not holds2007Gift(), 'A cabbage won on a roll of 76')

            rolls = { 75 }
            tradeOne(xi.item.LA_THEINE_CABBAGE)
            assert(holds2007Gift(), 'A cabbage lost on a roll of 75')
        end)

        it('hands back gil, stacks and items that can\'t be sold, with a fortune and a blessing', function()
            local function check(name)
                assert(not holds2007Gift(), string.format('%s won a gift', name))
                assert(player:hasStatusEffect(xi.effect.PROTECT), string.format('%s got no blessing', name))
                assertSheepLines({ greeting, fortune1 })
                player:delStatusEffect(xi.effect.PROTECT)
            end

            -- The Battledore has no price, and the batagreens have one but can't be sold.
            for _, itemId in ipairs({ xi.item.BATTLEDORE, xi.item.CLUMP_OF_BATAGREENS }) do
                rolls = { 1, 1 }
                tradeOne(itemId)
                assert(player:hasItem(itemId), string.format('Item %d was taken', itemId))
                check(string.format('Item %d', itemId))
            end

            player:setGil(100)
            player.packets:clear()
            rolls = { 1, 1 }
            player.actions:tradeNpc(sheep(1), { { itemId = xi.item.GIL, quantity = 100 } })
            assert(player:getGil() == 100, 'The gil was taken')
            check('Gil')

            player:addItem({ id = xi.item.JAR_OF_BLACK_INK, quantity = 2 })
            player.packets:clear()
            rolls = { 1, 1 }
            player.actions:tradeNpc(sheep(1), { { itemId = xi.item.JAR_OF_BLACK_INK, quantity = 2 } })
            assert(player:getItemCount(xi.item.JAR_OF_BLACK_INK) == 2, 'The stack was taken')
            check('A stack')
        end)

        it('says a second gift can\'t be obtained, and casts a blessing instead', function()
            player:addItem(olderGift)
            rolls = { 1, 1 }
            tradeOne(xi.item.CHUNK_OF_COPPER_ORE)

            assert(not player:hasItem(xi.item.CHUNK_OF_COPPER_ORE), 'The ore was not taken')
            assert(not holds2007Gift(), 'A second gift was given')
            assert(toldNoRoom(gifts2007[1], 0), 'The player was told nothing')
            assert(player:hasStatusEffect(xi.effect.PROTECT), 'No blessing was cast')
        end)

        it('keeps the item when the inventory has no room for a gift', function()
            player:addItem(xi.item.CHUNK_OF_COPPER_ORE)
            fillInventory()
            player.packets:clear()
            rolls = { 1 }
            player.actions:tradeNpc(sheep(1), { xi.item.CHUNK_OF_COPPER_ORE })
            assert(player:hasItem(xi.item.CHUNK_OF_COPPER_ORE), 'The ore was taken with no room for the gift')
            assert(toldNoRoom(gifts2007[1], 0), 'The player was told nothing')

            player:delItem(xi.item.BRONZE_DAGGER, 1)
            rolls = { 1 }
            player.actions:tradeNpc(sheep(1), { xi.item.CHUNK_OF_COPPER_ORE })
            assert(not player:hasItem(xi.item.CHUNK_OF_COPPER_ORE), 'The ore was not taken once there was room')
            assert(holds2007Gift(), 'No gift came once there was room')
        end)

        it('gives a player one fortune a day', function()
            for i = 1, 6 do
                picks[6] = i
                rolls    = { 100, 100 }
                tradeOne(xi.item.CHUNK_OF_COPPER_ORE)
                assertSheepLines({ greeting, fortune1 + i - 1 })

                picks[6] = i % 6 + 1
                rolls    = { 100, 100 }
                tradeOne(xi.item.MIGHTY_TALWAR)
                assertSheepLines({ greeting, fortune1 + i - 1 })

                -- 25 Vana'diel days are one Earth day, so this always passes a JST midnight.
                xi.test.world:skipVanaDays(25)
            end
        end)

        it('casts each blessing for 30 to 60 seconds on four trades in five', function()
            local effects = { xi.effect.PROTECT, xi.effect.SHELL, xi.effect.SHOCK_SPIKES, xi.effect.ENTHUNDER }
            for i, effectId in ipairs(effects) do
                picks[4] = i
                rolls    = { 100, 81 }
                tradeOne(xi.item.CHUNK_OF_COPPER_ORE)
                assert(not player:hasStatusEffect(effectId), string.format('Effect %d came on a losing roll', effectId))

                for _, seconds in ipairs({ 30, 60 }) do
                    longest = seconds == 60
                    rolls   = { 100, 80 }
                    tradeOne(xi.item.CHUNK_OF_COPPER_ORE)
                    local effect = player:getStatusEffect(effectId)
                    assert(effect and effect:getDuration() == seconds * 1000, string.format('Effect %d did not come for %d seconds', effectId, seconds))
                    player:delStatusEffect(effectId)
                end
            end
        end)

        it('never replaces a buff the player already has', function()
            local buffs = { xi.effect.PROTECT, xi.effect.SHELL, xi.effect.ICE_SPIKES, xi.effect.ENFIRE }
            for i, effectId in ipairs(buffs) do
                player:addStatusEffect(effectId, { power = 1, duration = 1800, origin = player })
                picks[4] = i
                rolls    = { 100, 1 }
                tradeOne(xi.item.CHUNK_OF_COPPER_ORE)

                assertSheepLines({ greeting, fortune1 })
                local effect = player:getStatusEffect(effectId)
                assert(effect and effect:getDuration() == 1800000, string.format('Effect %d was replaced', effectId))
            end
        end)

        it('reads one item at a time', function()
            player:addItem(xi.item.CHUNK_OF_COPPER_ORE)
            player:addItem(xi.item.BRONZE_DAGGER)
            player.packets:clear()
            player.actions:tradeNpc(sheep(1), { xi.item.CHUNK_OF_COPPER_ORE, xi.item.BRONZE_DAGGER })
            assert(player:hasItem(xi.item.CHUNK_OF_COPPER_ORE), 'The ore was taken with the dagger')
            assertSheepLines({})

            player.actions:tradeNpc(sheep(1), { xi.item.CHUNK_OF_COPPER_ORE })
            assert(not player:hasItem(xi.item.CHUNK_OF_COPPER_ORE), 'The ore was not taken on its own')
        end)
    end)

    describe('kids', function()
        before_each(function()
            runEvent(2007, 1)
        end)

        it('each tell about the herd, and take a New Year\'s Gift for a reading or a hint', function()
            for _, kid in ipairs(kids) do
                player:gotoZone(kid.zone)

                -- Talks from the ground, where players stand.
                local npc = player.entities:moveTo(kid.name)
                player.actions:move(npc:getXPos(), kid.ground, npc:getZPos())
                player.actions:trigger(npc, { eventId = kid.talk })

                player:addItem(olderGift)
                player.packets:clear()
                player.actions:tradeNpc(kid.name, { olderGift })
                assert(packetReader.lastEventStart(player).params[0] == xi.item.BATTLEDORE, string.format('%s sent the wrong item', kid.name))

                -- Test characters are named T and a number, and only the letter counts.
                local reading = player.events:updateWithPosition(kid.gift, 1)
                assert(reading == 2, string.format('%s read %s', kid.name, tostring(reading)))
                player.events:finish(kid.gift, 1)
                assert(not player:hasItem(olderGift), string.format('%s did not take the gift for a reading', kid.name))

                player:addItem(olderGift)
                player.actions:tradeNpc(kid.name, { olderGift }, { eventId = kid.gift, finishOption = 0 })
                assert(not player:hasItem(olderGift), string.format('%s did not take the gift for a hint', kid.name))
            end
        end)

        it('take every version of the gift and nothing else', function()
            for _, kid in ipairs(kids) do
                player:gotoZone(kid.zone)
                player:addItem(xi.item.BRONZE_DAGGER)
                player.actions:tradeNpc(kid.name, { xi.item.BRONZE_DAGGER })
                assert(not player:isInEvent(), string.format('%s took a dagger', kid.name))

                player:addItem(olderGift)
                player.actions:tradeNpc(kid.name, { olderGift, xi.item.BRONZE_DAGGER })
                assert(not player:isInEvent(), string.format('%s took a dagger with the gift', kid.name))

                player.actions:tradeNpc(kid.name, { olderGift }, { eventId = kid.gift, finishOption = 0 })
                assert(not player:hasItem(olderGift), string.format('%s did not take the gift on its own', kid.name))
            end

            for _, giftId in ipairs({ 4176, 4177, 4178, 4179, 4180, 4230, 4231, 4232, 4233 }) do
                player:addItem(giftId)
                player.actions:tradeNpc('Pyru-Copyru', { giftId }, { eventId = 627, finishOption = 0 })
                assert(not player:hasItem(giftId), string.format('Gift %d was not taken', giftId))
            end
        end)

        it('reads a name down to one digit, 11 or 22', function()
            local handler = InteractionGlobal.lookup.data[xi.zone.NORTHERN_SAN_DORIA].onEventUpdate[824][1].handler
            for name, expected in pairs({ Alice = 3, Fennel = 11, Lily = 22, Rowan = 8 }) do
                local trace = {}
                handler(moduleTest.standIn(trace, 'player', { getName = name }), 824, 1, nil)

                local reading = moduleTest.callsTo(trace, 'player:updateEvent')[1][1]
                assert(reading == expected, string.format('%s read %s', name, tostring(reading)))
            end
        end)

        it('gives a Battledore from the pocket, then fireworks', function()
            player:gotoZone(xi.zone.NORTHERN_SAN_DORIA)
            player:addItem(olderGift)
            player.actions:tradeNpc('Jeanparmand', { olderGift }, { eventId = 824, finishOption = 2 })
            assert(player:hasItem(xi.item.BATTLEDORE), 'No Battledore was given')

            player:addItem(olderGift)
            player.actions:tradeNpc('Jeanparmand', { olderGift }, { eventId = 824, finishOption = 2 })
            assert(
                player:hasItem(xi.item.MUTEPPO) or
                player:hasItem(xi.item.PAPILLION) or
                player:hasItem(xi.item.LITTLE_COMET),
                'No fireworks were given'
            )
            assert(not player:hasItem(olderGift), 'The gift was not used up')
        end)

        it('keeps the gift when the player backs out or has no room', function()
            player:gotoZone(xi.zone.NORTHERN_SAN_DORIA)
            player:addItem(olderGift)
            player.actions:tradeNpc('Jeanparmand', { olderGift }, { eventId = 824, finishOption = utils.EVENT_CANCELLED_OPTION })
            assert(player:hasItem(olderGift), 'Backing out used up the gift')

            fillInventory()
            player.packets:clear()
            player.actions:tradeNpc('Jeanparmand', { olderGift }, { eventId = 824, finishOption = 2 })
            assert(player:hasItem(olderGift), 'A full inventory used up the gift')
            assert(not player:hasItem(xi.item.BATTLEDORE), 'A Battledore fit in a full inventory')
            assert(toldNoRoom(xi.item.BATTLEDORE, 4), 'The player was not told to sort their inventory and trade again')

            player:delItem(xi.item.BRONZE_DAGGER, 1)
            player.actions:tradeNpc('Jeanparmand', { olderGift }, { eventId = 824, finishOption = 2 })
            assert(player:hasItem(xi.item.BATTLEDORE), 'No Battledore once there was room')
            assert(not player:hasItem(olderGift), 'The gift was not used up once there was room')
        end)
    end)

    describe('Dilauriome', function()
        local paints = { { itemId = xi.item.JAR_OF_BLACK_INK, quantity = 2 }, xi.item.SHEET_OF_BAST_PARCHMENT }

        before_each(function()
            player:gotoZone(xi.zone.WINDURST_JEUNO_AIRSHIP)
            player:addItem({ id = xi.item.JAR_OF_BLACK_INK, quantity = 2 })
            player:addItem(xi.item.SHEET_OF_BAST_PARCHMENT)
            runEvent(2007, 1)
        end)

        it('only knows players wearing a Battledore', function()
            player.packets:clear()
            player.entities:gotoAndTrigger('Dilauriome', { eventId = 119 })
            assert(packetReader.lastEventStart(player).params[0] == 3, 'He knew a player with no Battledore')

            player.actions:tradeNpc('Dilauriome', paints)
            assert(not player:isInEvent(), 'He answered a trade from a player with no Battledore')

            player:addItem(xi.item.BATTLEDORE)
            player:equipItem(xi.item.BATTLEDORE, xi.inv.INVENTORY, xi.slot.MAIN)
            player.packets:clear()
            player.entities:gotoAndTrigger('Dilauriome', { eventId = 119 })
            assert(packetReader.lastEventStart(player).params[0] == 4, 'He did not know a player wearing a Battledore')

            player.actions:tradeNpc('Dilauriome', paints, { eventId = 120, finishOption = xi.item.COPY_OF_HOARY_SPIRE })
            assert(player:hasItem(xi.item.COPY_OF_HOARY_SPIRE), 'He did not take the trade with a Battledore on')
        end)

        it('knows a player with a Battledore in the off hand', function()
            local ninja = xi.test.world:spawnPlayer({ job = xi.job.NIN, level = 10 })
            ninja:gotoZone(xi.zone.WINDURST_JEUNO_AIRSHIP)
            ninja:addItem(xi.item.BRONZE_DAGGER)
            ninja:addItem(xi.item.BATTLEDORE)
            ninja:equipItem(xi.item.BRONZE_DAGGER, xi.inv.INVENTORY, xi.slot.MAIN)
            ninja:equipItem(xi.item.BATTLEDORE, xi.inv.INVENTORY, xi.slot.SUB)
            assert(ninja:getEquipID(xi.slot.SUB) == xi.item.BATTLEDORE, 'The Battledore did not go in the off hand')

            ninja.packets:clear()
            ninja.entities:gotoAndTrigger('Dilauriome', { eventId = 119 })
            assert(packetReader.lastEventStart(ninja).params[0] == 4, 'He did not know a player with a Battledore in the off hand')

            ninja:addItem({ id = xi.item.JAR_OF_BLACK_INK, quantity = 2 })
            ninja:addItem(xi.item.SHEET_OF_BAST_PARCHMENT)
            ninja.actions:tradeNpc('Dilauriome', paints, { eventId = 120, finishOption = xi.item.COPY_OF_HOARY_SPIRE })
            assert(ninja:hasItem(xi.item.COPY_OF_HOARY_SPIRE), 'He did not paint for a Battledore in the off hand')
        end)

        it('paints a Hoary Spire for 2 Black Ink and a Bast Parchment', function()
            player:addItem(xi.item.BATTLEDORE)
            player:equipItem(xi.item.BATTLEDORE, xi.inv.INVENTORY, xi.slot.MAIN)
            player.packets:clear()
            player.actions:tradeNpc('Dilauriome', paints, { eventId = 120, finishOption = xi.item.COPY_OF_HOARY_SPIRE })

            assert(packetReader.lastEventStart(player).params[0] == 5, 'He did not paint')
            assert(player:hasItem(xi.item.COPY_OF_HOARY_SPIRE), 'No Hoary Spire was given')
            assert(not player:hasItem(xi.item.SHEET_OF_BAST_PARCHMENT), 'The parchment was not taken')
            assert(not player:hasItem(xi.item.JAR_OF_BLACK_INK), 'The ink was not taken')
        end)

        it('turns down the wrong materials', function()
            player:addItem(xi.item.BATTLEDORE)
            player:equipItem(xi.item.BATTLEDORE, xi.inv.INVENTORY, xi.slot.MAIN)
            player.actions:tradeNpc('Dilauriome', { xi.item.JAR_OF_BLACK_INK, xi.item.SHEET_OF_BAST_PARCHMENT })
            assert(not player:isInEvent(), 'He answered one ink and a parchment')

            player.actions:tradeNpc('Dilauriome', paints, { eventId = 120, finishOption = xi.item.COPY_OF_HOARY_SPIRE })
            assert(player:hasItem(xi.item.COPY_OF_HOARY_SPIRE), 'No Hoary Spire for the right materials')
        end)

        it('keeps the ink and parchment when the player skips the painting or has no room', function()
            player:addItem(xi.item.BATTLEDORE)
            player:equipItem(xi.item.BATTLEDORE, xi.inv.INVENTORY, xi.slot.MAIN)
            player.actions:tradeNpc('Dilauriome', paints, { eventId = 120, finishOption = utils.EVENT_CANCELLED_OPTION })
            assert(not player:hasItem(xi.item.COPY_OF_HOARY_SPIRE), 'A skipped painting gave a Hoary Spire')
            assert(player:hasItem(xi.item.SHEET_OF_BAST_PARCHMENT), 'The parchment was taken when skipped')

            fillInventory()
            player.actions:tradeNpc('Dilauriome', paints, { eventId = 120, finishOption = xi.item.COPY_OF_HOARY_SPIRE })
            assert(not player:hasItem(xi.item.COPY_OF_HOARY_SPIRE), 'A Hoary Spire fit in a full inventory')
            assert(player:hasItem(xi.item.SHEET_OF_BAST_PARCHMENT), 'The parchment was taken with no room')

            player:delItem(xi.item.BRONZE_DAGGER, 1)
            player.actions:tradeNpc('Dilauriome', paints, { eventId = 120, finishOption = xi.item.COPY_OF_HOARY_SPIRE })
            assert(player:hasItem(xi.item.COPY_OF_HOARY_SPIRE), 'No Hoary Spire once there was room')
        end)

        it('turns away a player who already has a Hoary Spire', function()
            player:addItem(xi.item.BATTLEDORE)
            player:equipItem(xi.item.BATTLEDORE, xi.inv.INVENTORY, xi.slot.MAIN)
            player:addItem(xi.item.COPY_OF_HOARY_SPIRE)
            player.packets:clear()
            player.actions:tradeNpc('Dilauriome', paints, { eventId = 120, finishOption = xi.item.COPY_OF_HOARY_SPIRE })

            assert(packetReader.lastEventStart(player).params[0] == 6, 'He painted a second Hoary Spire')
            assert(player:hasItem(xi.item.SHEET_OF_BAST_PARCHMENT), 'The parchment was taken')

            player.packets:clear()
            player.actions:tradeNpc('Dilauriome', { xi.item.SHEET_OF_BAST_PARCHMENT }, { eventId = 120, finishOption = 0 })
            assert(packetReader.lastEventStart(player).params[0] == 6, 'He did not turn down the wrong items')
        end)
    end)
end)
