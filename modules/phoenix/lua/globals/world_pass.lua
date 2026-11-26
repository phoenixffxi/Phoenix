-----------------------------------
-- Gold World Pass benefits before the March 2008 version update, opened by level
-- No 70th day items, the invitee starts with chocopasses, and the item list holds what was offered at the end of 2007
-- Phoenix has no subscription to count days of, so the 40th, 100th and 365th day items are
-- offered once any job of the invited character reaches level 10, 50 and 65
-- Items of the seasonal events Phoenix has not held yet are left out of the item list
-- Needs the 2008 dealer dialogue from Era-DATs: ROM/21/41, 45 and 51 with ROM/25/41, 45 and 51
-- Date  : 2008-03-11 (JST), Sol Cap and Lunar Cap added
-- Source: https://www.playonline.com/pcd/update/ff11us/20080311cPxl31/detail.html
-- Date  : 2008-09-09 (JST), 70th day and further items added
-- Source: https://www.playonline.com/pcd/verup/ff11us/detail/3668/detail.html
-- Date  : 2017-08-03 (JST), first day and list items replaced
-- Source: https://forum.square-enix.com/ffxi/threads/52969
-- Notes : https://web.archive.org/web/20080112053804/http://www.playonline.com/ff11us/guide/recruitment02.html
-- Notes : https://wiki.ffo.jp/html/10344.html
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('phoenix_gold_world_pass')

local dealerEvents =
{
    [xi.zone.PORT_SAN_DORIA] = 710,
    [xi.zone.PORT_BASTOK   ] = 96,
    [xi.zone.HEAVENS_TOWER ] = 10000,
}

-- the invitee level that opens the 1st, 40th, 100th and 365th day items, and their claim bits; bit 2 is the 70th day
local milestoneLevels    = { [0] = 0, 10, 50, 65 }
local milestoneClaimBits = { [0] = 0, 1, 3, 4 }

local role =
{
    INVITER = 1,
    INVITEE = 2,
}

-- event param 0 of the "Gold World Pass benefits" branch
-- the event hands over the guide beret at 1, the first day items at 10 and the sprout beret at 11
-- any other choice state opens the item list
local benefitState =
{
    NOT_PAIRED           = 0,
    GUIDE_BERET          = 1,
    LATER_INVITE         = 4,
    FIRST_DAY_ITEMS      = 10,
    INVITEE_RECEIVED     = 100,
    INVITER_RECEIVED     = 101,
    FRIEND_FIRST         = 102,
    INVITER_ALL_RECEIVED = 103,
    INVITEE_ALL_RECEIVED = 104,
    INVITE_LIMIT         = 105,
    INVITER_CHOICE       = 0,  -- + milestone
    INVITEE_CHOICE       = 10, -- + milestone
}

-- the inviter receives nothing on the first day
local roleStates =
{
    [role.INVITER] = { firstMilestone = 1, choice = benefitState.INVITER_CHOICE, received = benefitState.INVITER_RECEIVED, allReceived = benefitState.INVITER_ALL_RECEIVED },
    [role.INVITEE] = { firstMilestone = 0, choice = benefitState.INVITEE_CHOICE, received = benefitState.INVITEE_RECEIVED, allReceived = benefitState.INVITEE_ALL_RECEIVED },
}

local cityItems =
{
    [xi.zone.PORT_SAN_DORIA] = { xi.item.RABBIT_BELT,     xi.item.KINGDOM_STABLES_COLLAR   },
    [xi.zone.PORT_BASTOK   ] = { xi.item.WORM_BELT,       xi.item.REPUBLIC_STABLES_MEDAL   },
    [xi.zone.HEAVENS_TOWER ] = { xi.item.MANDRAGORA_BELT, xi.item.FEDERATION_STABLES_SCARF },
}

-- the first milestone each role can pick the items of list I and list II from
local listOneMilestone = { [role.INVITER] = 1, [role.INVITEE] = 2 }
local listTwoMilestone = { [role.INVITER] = 2, [role.INVITEE] = 3 }

-- item list options, with who can pick them and from which milestone cityItem names the list the item comes from
-- left out until Phoenix has held their event: the yukata at 13 and 14, the swimsuits at 21 to 24, the katanas at 25 and 26 and the charm wands at 29 and 30
local menuItems =
{
    [1 ] = { item = xi.item.GUIDE_BERET,            milestone = { [role.INVITER] = 1 } },
    [2 ] = { item = xi.item.SPROUT_BERET,           milestone = { [role.INVITEE] = 1 } },
    [3 ] = { item = xi.item.MANDRAGORA_BERET,       milestone = { [role.INVITER] = 1 } },
    [4 ] = { item = xi.item.TIMEPIECE,              milestone = { [role.INVITER] = 2, [role.INVITEE] = 2 } },
    [5 ] = { item = { xi.item.CHOCOBO_TICKET, 12 }, milestone = listOneMilestone },
    [6 ] = { item = xi.item.BRONZE_MOOGLE_BELT,     milestone = listOneMilestone },
    [7 ] = { item = xi.item.SILVER_MOOGLE_BELT,     milestone = listTwoMilestone },
    [8 ] = { item = xi.item.GOLD_MOOGLE_BELT,       milestone = { [role.INVITER] = 3 } },
    [9 ] = { item = xi.item.PUMPKIN_HEAD,           milestone = listOneMilestone },
    [10] = { item = xi.item.HORROR_HEAD,            milestone = listTwoMilestone },
    [11] = { item = xi.item.TRICK_STAFF,            milestone = listOneMilestone },
    [12] = { item = xi.item.TREAT_STAFF,            milestone = listTwoMilestone },
    [15] = { item = xi.item.DREAM_HAT,              milestone = listOneMilestone },
    [16] = { item = xi.item.DREAM_HAT_P1,           milestone = listTwoMilestone },
    [17] = { cityItem = 1,                          milestone = listOneMilestone },
    [18] = { cityItem = 2,                          milestone = listTwoMilestone },
    [19] = { item = xi.item.PITCHFORK,              milestone = listOneMilestone },
    [20] = { item = xi.item.PITCHFORK_P1,           milestone = listTwoMilestone },
    [27] = { item = xi.item.DREAM_ROBE,             milestone = listOneMilestone },
    [28] = { item = xi.item.DREAM_ROBE_P1,          milestone = listTwoMilestone },
    [31] = { item = xi.item.MINIATURE_AIRSHIP,      milestone = { [role.INVITER] = 3, [role.INVITEE] = 3 } },
}

-- the inviter's first item is always the guide beret
local function isMenuOptionAvailable(option, partyRole, milestone, state)
    if state == benefitState.GUIDE_BERET then
        return option == 1
    end

    local entry = menuItems[option]

    return entry ~= nil and
        entry.milestone[partyRole] ~= nil and
        milestone >= entry.milestone[partyRole]
end

-- the event hides every item list option whose bit is set, out of 31
-- the bit of option 19 also hides "Next page.", so the second page opens with a list I item that is offered
local function getMenuMask(partyRole, milestone, state)
    local mask = 0
    for option = 1, 31 do
        if not isMenuOptionAvailable(option, partyRole, milestone, state) then
            mask = utils.mask.setBit(mask, option, true)
        end
    end

    return mask
end

-- the event returns 7 + the option picked from the item list
local function getChosenItem(player, benefit, choice)
    local option = choice - 7
    if not isMenuOptionAvailable(option, benefit.pair.role, benefit.milestone, benefit.state) then
        return nil
    end

    local entry = menuItems[option]
    if entry.cityItem then
        return cityItems[player:getZoneID()][entry.cityItem]
    end

    return entry.item
end

-- the invitee and inviter must be the only two members of the party, in the same zone
local function getPair(player)
    if player:getPartySize() ~= 2 then
        return nil
    end

    for _, member in pairs(player:getParty()) do
        if
            member:getID() ~= player:getID() and
            member:isPC() and
            member:getZoneID() == player:getZoneID()
        then
            local invite = GetWorldPassInvite(player:getID(), member:getID())
            if invite then
                return { invitee = member, inviteeId = member:getID(), role = role.INVITER, invite = invite }
            end

            invite = GetWorldPassInvite(member:getID(), player:getID())
            if invite then
                return { invitee = player, inviteeId = player:getID(), role = role.INVITEE, invite = invite }
            end
        end
    end

    return nil
end

-- nothing to pick right now: say when to come back, or that everything was received
-- the inviter is told how many people it accompanied, the invitee only about this pairing
local function getWaitingBenefit(player, partyRole, claims, level)
    local states  = roleStates[partyRole]
    local invites = nil
    if partyRole == role.INVITER then
        invites = CountWorldPassInvites(player:getID())
    end

    -- at 0 the event tells the inviter only when to come back
    local lastClaimed = 0
    for milestone = 0, #milestoneLevels do
        if utils.mask.getBit(claims, milestoneClaimBits[milestone]) then
            lastClaimed = milestone
        end
    end

    for milestone = 0, #milestoneLevels do
        if milestoneLevels[milestone] > level then
            local levelsLeft = milestoneLevels[milestone] - level

            return { state = states.received, milestone = lastClaimed, levelsLeft = levelsLeft, invites = invites }
        end
    end

    return { state = states.allReceived, milestone = #milestoneLevels, invites = invites }
end

local function getBenefit(player)
    local pair = getPair(player)
    if not pair then
        return { state = benefitState.NOT_PAIRED }
    end

    local level = 0
    for jobId = xi.job.WAR, xi.job.RUN do
        level = math.max(level, pair.invitee:getJobLevel(jobId))
    end

    local states        = roleStates[pair.role]
    local inviteeClaims = pair.invite.inviteeClaims
    local claims        = inviteeClaims
    if pair.role == role.INVITER then
        claims = pair.invite.inviterClaims
    end

    for milestone = states.firstMilestone, #milestoneLevels do
        local claimBit = milestoneClaimBits[milestone]
        if
            milestoneLevels[milestone] <= level and
            not utils.mask.getBit(claims, claimBit)
        then
            if milestone == 0 then
                return { state = benefitState.FIRST_DAY_ITEMS, milestone = 0, pair = pair }
            end

            local state = states.choice + milestone
            if pair.role == role.INVITER then
                if not utils.mask.getBit(inviteeClaims, claimBit) then
                    return { state = benefitState.FRIEND_FIRST }
                end

                local invites = CountWorldPassInvites(player:getID())
                if
                    claims == 0 and
                    invites >= 15
                then
                    return { state = benefitState.INVITE_LIMIT, milestone = milestone, invites = invites }
                end

                -- a later invite chooses from the item list
                if
                    state == benefitState.GUIDE_BERET and
                    invites > 0
                then
                    state = benefitState.LATER_INVITE
                end
            end

            return
            {
                state     = state,
                milestone = milestone,
                menuMask  = getMenuMask(pair.role, milestone, state),
                pair      = pair,
            }
        end
    end

    return getWaitingBenefit(player, pair.role, claims, level)
end

-- states the event finishes with when an item was picked
local pickStates =
{
    [benefitState.LATER_INVITE      ] = true,
    [benefitState.INVITER_CHOICE + 1] = true,
    [benefitState.INVITER_CHOICE + 2] = true,
    [benefitState.INVITER_CHOICE + 3] = true,
    [benefitState.FIRST_DAY_ITEMS   ] = true,
    [benefitState.INVITEE_CHOICE + 1] = true,
    [benefitState.INVITEE_CHOICE + 2] = true,
    [benefitState.INVITEE_CHOICE + 3] = true,
}

m:addOverride('xi.worldPass.onTrigger', function(player, npc)
    local benefit = getBenefit(player)

    player:startEvent(dealerEvents[player:getZoneID()],
        benefit.state,
        benefit.levelsLeft or 0,
        benefit.invites or 0,
        0,
        benefit.milestone or 0,
        benefit.menuMask or -1,
        2, -- gold pass only
        0)
end)

-- the option carries the benefit state in the upper 16 bits and the picked item in the lower 16
m:addOverride('xi.worldPass.onEventFinish', function(player, csid, option, npc)
    if csid ~= dealerEvents[player:getZoneID()] then
        return
    end

    local requestedState = bit.rshift(option, 16)
    if not pickStates[requestedState] then
        return
    end

    local benefit = getBenefit(player)
    if benefit.state ~= requestedState then
        player:messageSpecial(zones[player:getZoneID()].text.WORLD_PASS_PARTY_CHANGED)
        return
    end

    local items = nil
    if benefit.state == benefitState.FIRST_DAY_ITEMS then
        items = { { xi.item.FREE_CHOCOPASS, 12 } }
    else
        local item = getChosenItem(player, benefit, bit.band(option, 0xFFFF))
        if not item then
            return
        end

        items = { item }
    end

    if not npcUtil.giveItem(player, items) then
        return
    end

    local invite   = benefit.pair.invite
    local claimBit = milestoneClaimBits[benefit.milestone]
    if benefit.pair.role == role.INVITEE then
        invite.inviteeClaims = utils.mask.setBit(invite.inviteeClaims, claimBit, true)
    else
        invite.inviterClaims = utils.mask.setBit(invite.inviterClaims, claimBit, true)
    end

    SetWorldPassClaims(benefit.pair.inviteeId, invite.inviteeClaims, invite.inviterClaims)
end)
