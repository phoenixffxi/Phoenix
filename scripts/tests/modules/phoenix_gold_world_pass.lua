-----------------------------------
-- Gold World Pass benefits as they stood at the end of 2007
-- Phoenix opens the 40th, 100th and 365th day items once a job of the invited character reaches level 10, 50 and 65
-- Covers: modules/phoenix/lua/globals/world_pass.lua
-----------------------------------
local packetReader = require('scripts.tests.helpers.packet_reader')

describe('Module: phoenix_gold_world_pass', function()
    ---@type CClientEntityPair
    local inviter
    ---@type CClientEntityPair
    local invitee

    local invite
    local invites

    local inviterChoice = 0
    local inviteeChoice = 10
    local laterInvite   = 4

    local function claimed(...)
        local claims = 0
        for _, claimBit in ipairs({ ... }) do
            claims = utils.mask.setBit(claims, claimBit, true)
        end

        return claims
    end

    -- the event returns 7 for the first day items, or 7 + the option picked from the item list
    local function pick(player, state, option)
        xi.worldPass.onEventFinish(player, 710, bit.lshift(state, 16) + 7 + option, nil)
    end

    before_each(function()
        inviter = xi.test.world:spawnPlayer({ zone = xi.zone.PORT_SAN_DORIA, race = xi.race.HUME_M })
        invitee = xi.test.world:spawnPlayer({ zone = xi.zone.PORT_SAN_DORIA, race = xi.race.HUME_M })
        inviter.actions:inviteToParty(invitee)
        invitee.actions:acceptPartyInvite()

        invite  = { joined = GetSystemTime(), inviteeClaims = 0, inviterClaims = 0 }
        invites = 0

        stub('GetWorldPassInvite', function(inviterId, inviteeId)
            if
                inviterId == inviter:getID() and
                inviteeId == invitee:getID()
            then
                return invite
            end

            return nil
        end)

        stub('CountWorldPassInvites', function()
            return invites
        end)

        stub('SetWorldPassClaims', function(inviteeId, inviteeClaims, inviterClaims)
            invite.inviteeClaims = inviteeClaims
            invite.inviterClaims = inviterClaims
        end)
    end)

    it('gives the invitee chocopasses on the first day', function()
        pick(invitee, inviteeChoice, 0)

        assert(invitee:hasItem(xi.item.FREE_CHOCOPASS), 'no chocopasses')
        assert(not invitee:hasItem(xi.item.ECHAD_RING), 'echad ring was given')
        assert(invite.inviteeClaims == claimed(0), 'first day was not marked')
    end)

    it('gives nothing to the inviter on the first day', function()
        pick(inviter, inviteeChoice, 0)

        assert(not inviter:hasItem(xi.item.FREE_CHOCOPASS))
        assert(invite.inviterClaims == 0)
    end)

    it('offers nothing before the 40th day', function()
        invite.inviteeClaims = claimed(0)
        invitee:setLevel(9)
        pick(invitee, inviteeChoice + 1, 2)

        assert(not invitee:hasItem(xi.item.SPROUT_BERET))
    end)

    it('gives the invitee only the sprout beret on the 40th day', function()
        invite.inviteeClaims = claimed(0)
        invitee:setLevel(10)

        pick(invitee, inviteeChoice + 1, 9)
        assert(not invitee:hasItem(xi.item.PUMPKIN_HEAD), 'list I was open to the invitee')

        pick(invitee, inviteeChoice + 1, 2)
        assert(invitee:hasItem(xi.item.SPROUT_BERET), 'no sprout beret')
        assert(invite.inviteeClaims == claimed(0, 1))
    end)

    it('makes the inviter wait for the invitee', function()
        invite.inviteeClaims = claimed(0)
        invitee:setLevel(10)
        pick(inviter, inviterChoice + 1, 1)

        assert(not inviter:hasItem(xi.item.GUIDE_BERET))
    end)

    it('gives the inviter the guide beret for a first invite', function()
        invite.inviteeClaims = claimed(0, 1)
        invitee:setLevel(10)

        pick(inviter, inviterChoice + 1, 3)
        assert(not inviter:hasItem(xi.item.MANDRAGORA_BERET), 'first invite was given a choice')

        pick(inviter, inviterChoice + 1, 1)
        assert(inviter:hasItem(xi.item.GUIDE_BERET), 'no guide beret')
        assert(invite.inviterClaims == claimed(1))
    end)

    it('lets the inviter choose from list I for later invites', function()
        invite.inviteeClaims = claimed(0, 1)
        invites              = 1
        invitee:setLevel(10)

        pick(inviter, inviterChoice + 1, 1)
        assert(not inviter:hasItem(xi.item.GUIDE_BERET), 'guide beret was handed over without the list')

        pick(inviter, laterInvite, 5)
        assert(inviter:hasItem(xi.item.CHOCOBO_TICKET), 'no chocobo tickets')
        assert(invite.inviterClaims == claimed(1))
    end)

    it('offers nothing between the 40th and the 100th day', function()
        invite.inviteeClaims = claimed(0, 1)
        invitee:setLevel(49)
        pick(invitee, inviteeChoice + 2, 4)

        assert(not invitee:hasItem(xi.item.TIMEPIECE))
        assert(invite.inviteeClaims == claimed(0, 1))
    end)

    it('opens list I but not list II to the invitee on the 100th day', function()
        invite.inviteeClaims = claimed(0, 1)
        invitee:setLevel(50)

        pick(invitee, inviteeChoice + 2, 10)
        assert(not invitee:hasItem(xi.item.HORROR_HEAD), 'list II was open to the invitee')

        pick(invitee, inviteeChoice + 2, 3)
        assert(not invitee:hasItem(xi.item.MANDRAGORA_BERET), 'mandragora beret was open to the invitee')
        assert(invite.inviteeClaims == claimed(0, 1), 'a refused pick was marked')

        pick(invitee, inviteeChoice + 2, 19)
        assert(invitee:hasItem(xi.item.PITCHFORK), 'no pitchfork')
        assert(invite.inviteeClaims == claimed(0, 1, 3))
    end)

    it('opens list II to the inviter on the 100th day', function()
        invite.inviteeClaims = claimed(0, 1, 3)
        invite.inviterClaims = claimed(1)
        invites              = 1
        invitee:setLevel(50)

        pick(inviter, inviterChoice + 2, 31)
        assert(not inviter:hasItem(xi.item.MINIATURE_AIRSHIP), 'miniature airship before the 365th day')

        pick(inviter, inviterChoice + 2, 18)
        assert(inviter:hasItem(xi.item.KINGDOM_STABLES_COLLAR), 'no stables collar')
        assert(invite.inviterClaims == claimed(1, 3))
    end)

    it('opens list II to the invitee on the 365th day', function()
        invite.inviteeClaims = claimed(0, 1, 3)
        invitee:setLevel(65)
        pick(invitee, inviteeChoice + 3, 10)

        assert(invitee:hasItem(xi.item.HORROR_HEAD), 'no horror head')
        assert(invite.inviteeClaims == claimed(0, 1, 3, 4))
    end)

    it('offers the moogle belts with list I, list II and the 365th day', function()
        invite.inviteeClaims = claimed(0, 1, 3, 4)
        invites              = 1
        invitee:setLevel(65)

        pick(inviter, laterInvite, 6)
        assert(inviter:hasItem(xi.item.BRONZE_MOOGLE_BELT), 'no bronze moogle belt')

        pick(inviter, inviterChoice + 2, 7)
        assert(inviter:hasItem(xi.item.SILVER_MOOGLE_BELT), 'no silver moogle belt')

        pick(inviter, inviterChoice + 3, 8)
        assert(inviter:hasItem(xi.item.GOLD_MOOGLE_BELT), 'no gold moogle belt')
        assert(invite.inviterClaims == claimed(1, 3, 4))
    end)

    it('keeps the gold moogle belt for the inviter on the 365th day', function()
        invite.inviteeClaims = claimed(0, 1, 3)
        invite.inviterClaims = claimed(1)
        invites              = 1
        invitee:setLevel(65)

        pick(inviter, inviterChoice + 2, 8)
        assert(not inviter:hasItem(xi.item.GOLD_MOOGLE_BELT), 'gold moogle belt before the 365th day')

        pick(invitee, inviteeChoice + 3, 8)
        assert(not invitee:hasItem(xi.item.GOLD_MOOGLE_BELT), 'gold moogle belt was open to the invitee')
        assert(invite.inviteeClaims == claimed(0, 1, 3), 'a refused pick was marked')
    end)

    it('holds back the items of seasonal events not yet held', function()
        invite.inviteeClaims = claimed(0, 1, 3, 4)
        invite.inviterClaims = claimed(1, 3)
        invites              = 1
        invitee:setLevel(65)

        -- yukata, swimsuits, katanas and charm wands
        for _, option in ipairs({ 13, 14, 21, 22, 23, 24, 25, 26, 29, 30 }) do
            pick(inviter, inviterChoice + 3, option)
        end

        assert(invite.inviterClaims == claimed(1, 3), 'a held back item was given')
    end)

    it('gives the inviter the miniature airship on the 365th day', function()
        invite.inviteeClaims = claimed(0, 1, 3, 4)
        invite.inviterClaims = claimed(1, 3)
        invites              = 1
        invitee:setLevel(65)
        pick(inviter, inviterChoice + 3, 31)

        assert(inviter:hasItem(xi.item.MINIATURE_AIRSHIP), 'no miniature airship')
        assert(invite.inviterClaims == claimed(1, 3, 4))
    end)

    it('stops a new inviter item after fifteen invites', function()
        invite.inviteeClaims = claimed(0, 1)
        invites              = 15
        invitee:setLevel(10)
        pick(inviter, laterInvite, 5)

        assert(not inviter:hasItem(xi.item.CHOCOBO_TICKET))
        assert(invite.inviterClaims == 0)
    end)

    it('reads the level from the invited character', function()
        invite.inviteeClaims = claimed(0)
        inviter:setLevel(65)
        invitee:setLevel(9)
        pick(invitee, inviteeChoice + 1, 2)

        assert(not invitee:hasItem(xi.item.SPROUT_BERET), 'the inviter level was used')
    end)

    it('counts a job that is not the main job', function()
        invite.inviteeClaims = claimed(0)
        invitee:setLevel(10)
        invitee:changeJob(xi.job.MNK)
        pick(invitee, inviteeChoice + 1, 2)

        assert(invitee:hasItem(xi.item.SPROUT_BERET), 'no sprout beret')
    end)

    it('ignores the days since the character was made', function()
        invite.inviteeClaims = claimed(0)
        invite.joined        = GetSystemTime() - utils.days(400)
        invitee:setLevel(9)
        pick(invitee, inviteeChoice + 1, 2)

        assert(not invitee:hasItem(xi.item.SPROUT_BERET))
    end)

    it('holds the last items until level 65', function()
        invite.inviteeClaims = claimed(0, 1, 3)
        invitee:setLevel(64)
        pick(invitee, inviteeChoice + 3, 31)

        assert(not invitee:hasItem(xi.item.MINIATURE_AIRSHIP), 'airship at level 64')
    end)

    describe('dealer menu', function()
        -- params 0 to 2 are the state, the levels left and the people invited, and 5 is the item list mask
        local function talk(player)
            player.packets:clear()
            player.entities:gotoAndTrigger('Ambleon', { eventId = 710, finishOption = 0 })

            return packetReader.lastEventStart(player).params
        end

        local function assertState(params, state)
            assert(params[0] == state, string.format('opened with state %d', params[0]))
        end

        -- the event hides every option whose bit is set
        local function assertOffered(params, expected)
            local options = {}
            for option = 1, 31 do
                if not utils.mask.getBit(params[5], option) then
                    table.insert(options, option)
                end
            end

            local offered = table.concat(options, ' ')
            assert(offered == expected, string.format('offered %s', offered))
        end

        for _, dealer in ipairs(
            {
                { name = 'Ambleon', zone = xi.zone.PORT_SAN_DORIA, eventId = 710   },
                { name = 'Kachada', zone = xi.zone.PORT_BASTOK,    eventId = 96    },
                { name = 'Gamimi',  zone = xi.zone.HEAVENS_TOWER,  eventId = 10000 },
            })
        do
            it(string.format('opens at %s for a player without a partner', dealer.name), function()
                local player = xi.test.world:spawnPlayer({ zone = dealer.zone })
                player.packets:clear()
                player.entities:gotoAndTrigger(dealer.name, { eventId = dealer.eventId, finishOption = 0 })

                local params = packetReader.lastEventStart(player).params
                assertState(params, 0)
                assert(params[6] == 2, string.format('main menu was %d', params[6]))
            end)
        end

        it('opens the first day items for the invitee', function()
            assertState(talk(invitee), 10)
        end)

        it('tells the invitee how many levels are left', function()
            invite.inviteeClaims = claimed(0)
            invitee:setLevel(7)

            local params = talk(invitee)
            assertState(params, 100)
            assert(params[1] == 3, string.format('%d levels left', params[1]))
        end)

        it('tells the inviter how many levels are left and how many people they invited', function()
            invite.inviteeClaims = claimed(0, 1)
            invite.inviterClaims = claimed(1)
            invites              = 2
            invitee:setLevel(48)

            local params = talk(inviter)
            assertState(params, 101)
            assert(params[1] == 2, string.format('%d levels left', params[1]))
            assert(params[2] == 2, string.format('%d people invited', params[2]))
        end)

        it('sends the inviter away until the invitee has chosen', function()
            invite.inviteeClaims = claimed(0)
            invitee:setLevel(10)

            assertState(talk(inviter), 102)
        end)

        it('sends the inviter away after fifteen invites', function()
            invite.inviteeClaims = claimed(0, 1)
            invites              = 15
            invitee:setLevel(10)

            assertState(talk(inviter), 105)
        end)

        it('says when everything was received', function()
            invite.inviteeClaims = claimed(0, 1, 3, 4)
            invite.inviterClaims = claimed(1, 3, 4)
            invitee:setLevel(65)

            assertState(talk(invitee), 104)
            assertState(talk(inviter), 103)
        end)

        it('offers only the berets on the 40th day of a first invite', function()
            invite.inviteeClaims = claimed(0)
            invitee:setLevel(10)

            local params = talk(invitee)
            assertState(params, 11)
            assertOffered(params, '2')

            invite.inviteeClaims = claimed(0, 1)
            params               = talk(inviter)
            assertState(params, 1)
            assertOffered(params, '1')
        end)

        it('offers the inviter list I on the 40th day of a later invite', function()
            invite.inviteeClaims = claimed(0, 1)
            invites              = 1
            invitee:setLevel(10)

            local params = talk(inviter)
            assertState(params, 4)
            assertOffered(params, '1 3 5 6 9 11 15 17 19 27')
        end)

        it('offers the invitee list I and the inviter both lists on the 100th day', function()
            invite.inviteeClaims = claimed(0, 1)
            invite.inviterClaims = claimed(1)
            invitee:setLevel(50)

            local params = talk(invitee)
            assertState(params, 12)
            assertOffered(params, '2 4 5 6 9 11 15 17 19 27')

            invite.inviteeClaims = claimed(0, 1, 3)
            params               = talk(inviter)
            assertState(params, 2)
            assertOffered(params, '1 3 4 5 6 7 9 10 11 12 15 16 17 18 19 20 27 28')
        end)

        it('offers both lists and the miniature airship on the 365th day', function()
            invite.inviteeClaims = claimed(0, 1, 3)
            invite.inviterClaims = claimed(1, 3)
            invitee:setLevel(65)

            local params = talk(invitee)
            assertState(params, 13)
            assertOffered(params, '2 4 5 6 7 9 10 11 12 15 16 17 18 19 20 27 28 31')

            invite.inviteeClaims = claimed(0, 1, 3, 4)
            params               = talk(inviter)
            assertState(params, 3)
            assertOffered(params, '1 3 4 5 6 7 8 9 10 11 12 15 16 17 18 19 20 27 28 31')
        end)

        it('hands over the item picked from the menu', function()
            invite.inviteeClaims = claimed(0)
            invitee:setLevel(10)
            invitee.entities:gotoAndTrigger('Ambleon', { eventId = 710, finishOption = bit.lshift(inviteeChoice + 1, 16) + 7 + 2 })

            assert(invitee:hasItem(xi.item.SPROUT_BERET), 'no sprout beret')
            assert(invite.inviteeClaims == claimed(0, 1))
        end)
    end)
end)
