# crystal

Project Crystal's own module.

## Help desk

`cpp/help_desk.cpp` turns off in-game GM calls and points players at the Crystal FFXI Discord. It replaces
Phoenix's `phoenix/cpp/help_desk_redirect.cpp`, so `init.txt` lists the Phoenix C++ files one by one without that
file and adds `crystal/cpp`. A new file in `phoenix/cpp` has to be added to that list too.

## Legacy client events

`lua/cop_rites_of_life.lua`: Changes how The Rites of Life begins and ends. `20110706_0` split its cutscenes into
several events. Before the split, the CoP intro (Lower Delkfutt's Tower event 22) always ends with option 0, which the
core script reads as "skipped the rest" and never begins the mission. With the override, option 1 still plays the rest
of the intro (events 36-39), and any other option begins the mission as event 39 does. This applies to every player:
after the split, skipping the intro begins the mission too.
Monberaux's scene (Upper Jeuno) is only event 10 before the split, and events 10, 206 and 207 after it. The core
completes the mission on 207, so players on clients before the split never got the Mysterious Amulet and the scene
repeated. With the override, event 10 completes the mission for clients before `20110706_0`.

`lua/cop_one_to_be_feared.lua` & `lua/cop_the_warriors_path.lua`: One to be Feared and The Warrior's Path (Sealion's
Den), for clients before `20151103_0`. Before the split, the scenes at the airship door play when the player enters the
battlefield (event 32000), and the scenes after the fight play when they win (event 32001). After it, they are their own
events: 31 and 33 for One to be Feared, 32 and 34 for The Warrior's Path. Clients before the split don't have those
four, so the server released them unplayed and both missions stopped at the airship door. With the overrides, the door
opens the battlefield menu straight away, and winning does what the core does when 33 or 34 ends. A player who already
won and got stuck touches the airship door to move on.

`lua/cop_dawn.lua`: Dawn's scene after the fight (Empyreal Paradox event 6), for clients before `20110427_0`. Before the
split, it plays inside the win event 32001. Clients before the split don't have event 6, so the server released it on
every zone-in and the mission stopped there. With the override, the zone-in after the win goes straight to event 3.
The zone's cutscenes also needed four actors that the entity map lacked (see `tools/compat/entity_map_hints.py`).

`lua/rotz_the_temple_of_uggalepih.lua` & `lua/rotz_return_to_delkfutts_tower.lua`: The Temple of Uggalepih (Sacrificial
Chamber), for clients before `20110914_0`, and Return to Delkfutt's Tower (Stellar Fulcrum), for clients before
`20151103_0`. Before the split, the scenes after the fight play inside the win event 32001. After it, they are zone-in
events: 7 and 8 for the first, 17 for the second. Clients before the split don't have those, so the server released them
on every zone-in and neither mission completed. With the overrides, winning completes the mission. A player who already
won and got stuck gets it a few seconds after zoning in.

`lua/nation_5_2_the_shadow_lord.lua`: rank mission 5-2 of all three nations (Throne Room). The scene at the door (event 6)
plays inside the battlefield entry event 32000 on clients before `20110914_0`, and the scene after the fight (event 7)
inside the win event 32001 on clients before `20151103_0`. Those clients don't have the separate events, so the server
released them: the door never opened the battlefield menu, and the Shadow Fragment was never given. With the override,
zoning in does what event 6 does when it ends, and a player who has won gets the Shadow Fragment a few seconds after the
zone reloads. Both also free players who were already stuck.

`lua/sandoria_9_2_the_heir_to_the_light.lua`: San d'Oria 9-2 (Qu'Bia Arena), for clients up to `20160203_0`. Players who
have seen Trion arrive get a skippable repeat of the scene (event 32005), which those clients don't have. The second wave
and Trion only appear when the scene ends, so a party of repeat viewers couldn't win. They get the full scene (32004).

`lua/shami_legacy_seals.lua`: Shami's seal trade (Port Jeuno event 321), for clients before `20110510_0`.
The 2010 event takes one seal type (0 Beastmen's, 1 Kindred's) and the new balance, so a legacy trade must
hold one of those two seals only. Crests and mixed trades are handed back.

`lua/zones/southern_san_doria/npcs/fame_check.lua` & `lua/zones/lower_jeuno/npcs/fame_check.lua`: Namonutice
(Southern San d'Oria event 31) and Mendi (Lower Jeuno event 82), for clients up to `20100904_2`. For some
reason these specific NPCs take the player's fame value directly and deduce the fame rank, with the levels
being hardcoded in the client. If the client is after this change then it falls back to the Phoenix default.
The thresholds changed in the February 18, 2014 version update ([wiki.ffo.jp](https://wiki.ffo.jp/html/2683.html)).

`lua/guild_master_revoke.lua`: What the nine crafting guild masters send for revoking craftsman status. The
legacy events play the revoke dialog whenever param 8 is not 0 and list every guild whose bit is set (bit 0 Carpenters'
... bit 7 Culinarians'). The core sends today's param 8, a mask of the crafts that can *not* be renounced, which is
never 0. So every guild member got the revoke dialog on every second talk, listing guilds they aren't a craftsman at.
With the override, a guild master sends the list only to a player at the `CRAFT_COMMON_CAP` rank in their guild and
at least one other, still on every second talk, because the revoke dialog ends the event. Confirming (option 999)
lowers each of those other crafts one rank and caps its skill at `CRAFT_COMMON_CAP`, with the legacy "has been
revoked" message (today's line id for each zone is in the override's table). At 600, the 75-era value, that is the
legacy rule: craftsman down to journeyman. This applies to every player: today's client reads these params differently,
so its renounce menu doesn't work with this override.

`lua/blu_lb_the_beast_within.lua`: The Beast Within, the Blue Mage limit break (Jade Sepulcher), for clients before
`20151103_0`. Before the split, the scene after the fight plays inside the win event 32001. After it, it is event 6,
which gives the reward, so players on clients before the split won without the level cap going up. With the override,
winning gives it. A player who won before the override has to win again.

`lua/dnc_af3_comeback_queen.lua`: Comeback Queen's ending (Upper Jeuno), for clients up to `20100904_2`. The 2010 event
10151 plays the whole ending. Today it stops early and events 10208 to 10211 follow, one per zone-in, and the last gives
the Dancer's Casaque. With the override, finishing 10151 gives it. A player who already got stuck zones into Upper Jeuno
and talks to Laila.

`lua/sch_a_little_knowledge.lua`: Erlene after A Little Knowledge (The Eldieme Necropolis [S]), for clients up to
`20100904_2`. They don't have event 47, which teaches Embrava and Kaustra. With the override, Erlene plays the usual
event 15 instead, and the spells aren't taught.

`lua/apocalypse_nigh.lua`: Apocalypse Nigh's scene after the fight (Empyreal Paradox event 7), for clients before
`20110427_0`. Before the split, it plays inside the win event 32001, and the server released 7 unplayed on every
zone-in. With the override, winning gives what comes with 7: the title and the warp to Al'Taieu.

`lua/zones/meriphataud_mountains/npcs/the_holy_crest.lua`: The Holy Crest's Wyvern Egg trade at the Meriphataud
Mountains ??? (qm1), for clients up to `20100904_2`. Their ??? has no event 56, which the core plays before event 33
and advances the quest on, so the trade did nothing. The override goes straight to event 33 and advances the quest
when it ends. Examining the ??? gives "The air here is warmer than the surrounding area..." instead of "You find
nothing."

`lua/zones/port_jeuno/npcs/sagheera.lua`: Sagheera's menu (Port Jeuno event 310), for clients up to `20100904_2`.
The legacy event sells Cosmo-Cleanse itself and works out the restock time on its own: out of stock while p4 + 72
hours is later than p5, and it shows p4 + 72 hours as the next shipment, in seconds since the Vana'diel epoch. The
core sends a later client's values (p5 = 1, p4 = a ready flag or the ready time), so the shipment time showed 74 hours
late. The override sends p5 = now and p4 = the core's ready time less 72 hours; the other params are the core's.

`lua/rotz_the_new_frontier.lua`: ZM1 The New Frontier (Norg event 1), for clients up to `20100904_2`. Today's event
opens with a notice that asks whether to watch now (option 1) or later (option 0, then the Tales' Beginning plays it
as event 293). The 2010 event is the full cutscene: it reads no params and never writes the option, so it always
ends with 0 and the core postponed the storyline. The 2010 client has neither event 293 nor the Tales' Beginning, so
ZM1 could never be finished. With the override, event 1 completes the mission, and a player who was already
postponed gets event 1 again on zoning into Norg.

`lua/you_call_that_a_knife.lua`: You Call That a Knife (Kazham event 127, the Sandfish trade), for clients up to
`20100904_2`. Today's event asks "Give her the Sandfish?" and the core takes it only on option 511. The 2010 event
has no question and never writes the option, so the trade was never taken and the quest never started. With the
override, event 127 takes the Sandfish and moves the quest on.

`lua/dnc_af2_the_road_to_divadom.lua`: The Road to Divadom's last scene (Upper Jeuno), for clients up to
`20100904_2`. Today event 10139 stops early when p1 = 0, and events 10214 and 10215 tell Laila's story before the
reward event 10170. The 2010 event 10139 reads no params and plays the story itself, and the client has neither 10214
nor 10215, so the server released them unplayed. With the override, Laila plays 10139 and then 10170.

`lua/asa_a_shantotto_ascension.lua`: A Shantotto Ascension's intro (Windurst Walls event 510), for clients up to
`20100904_2`. Today the intro is two events: the core plays 514 when 510 ends and completes the mission when 514
ends. The 2010 event 510 plays the whole intro and the client has no event 514, so the server released it without its
finish handler, and 510 played again on every zone-in from Windurst Waters or Woods. With the override, event 510
completes the mission. The 2010 event reads no params, so they stay the core's.

`lua/a_pose_by_any_other_name.lua`: Angelica's request (Windurst Waters event 92), for clients up to `20100904_2`.
The event takes p0 as the player's main job to choose which body piece to ask for, then says "Go equip yourself with"
that item from p1-p6. The core sends p0 = 0, which matches no job, so she never said which body to wear and the
player had to guess before the hour ran out. The override sends the main job as p0, with GEO sent as WHM and RUN as
WAR because the 2010 event has no case for them (both pairs ask for the same body). The other params are the core's.

`lua/the_truth_beckons.lua`: Joachim in The Truth Beckons (Port Jeuno events 326 and 327), for clients up to
`20100904_2`. Event 326 names a group of maws for each of p4 and p5 that is 1, then says "These [zero/three/six/nine]
areas" picked by p7. The core sent no params, so players heard "These zero areas". Event 327 picks the player's
reaction from p0 as the race, which the core sent as 0. The override sends p4 = p5 = 1 and p7 = 2 ("six") to 326,
and the race as p0 to 327. Today's 327 also reads p0 > 0 as a 60-minute stone, so later clients keep the core's params.

`lua/zones/aht_urhgan_whitegate/npcs/runic_portal.lua`: The Whitegate Runic Portal menu (event 101), for clients up
to `20100904_2`. The 2010 event takes one flag per staging point in p1-p6 (1 shows it) and returns the destination as
option 1-6, with no payment step. The core sent today's bitmask and payment params, so destinations showed by the
wrong flags, and it read options 1-6 as the Captain's free trip, so no one else could travel. With the override, a
player with a Runic Portal Use Permit or the Captain Wildcat Badge gets the 2010 flags, and the permit is used up on
travel (the captain travels free). Anyone else is turned away with "You cannot use the runic portal without the
Empire's authorization", since the 2010 event can't confirm a charge of 200 Imperial Standing. Assault orders
(events 120-125) are unchanged. Text in this part of zone 50 is still off because of the dialog map.

`lua/limit_break_8_to_10_guard.lua`: Limit Break 8 to 10 at the Nomad Moogle (Ru'Lude Gardens), for clients up to
`20100904_2`. That client has Limit Break 6 and 7 only: its event 10045 falls through to the merit-points talk for any
later quest and ends with option 0, and the events LB8-LB10 play next aren't in its zone data. Some core handlers act
on option 0 (LB09_2 completes the quest), so a 2010 player who got that far on another client could finish it just by
talking. With the override, in Ru'Lude Gardens those quests' Nomad Moogle trigger plays the merit-points talk, their
trades take nothing, and their update and finish handlers do nothing. 2010 players stop at level 85.

`lua/wotg_19_betrayal_at_beaucedine.lua`: Betrayal at Beaucedine's last scene (Beaucedine Glacier [S] event 16), for
clients up to `20100904_2`. Today event 16 stops early when p0 = 0 and zone-in event 30 plays the rest; the core
completes the mission when 30 ends. The 2010 event 16 plays the whole scene and the client has no event 30, so the
server released it on every zone-in and the mission never completed. Both clients read p0 as the player's race for
their reactions. With the override, event 16 gets the race and completes the mission, and a player already waiting
for event 30 plays event 16 again at the Regal Pawprints.

## Turning off what the 2010 PS2 client lacks

Turns off the NPCs, mobs and items the 2010 PS2 client (patch `20100904_2`) has no entry for, so a server
that serves it doesn't run content its players can't see.

It uses the same compat maps the map server uses to translate packets for that client,
`res/compatibility/20100904_2/entity_map.bin` and `items.bin`. Anything the translator would hide from a 2010
session is turned off here:

- NPCs (`data/zones/*/npcs.yaml`): `status: disappear` and `widescan: false`, the same as the core does for an
  NPC whose content is off. Scripts can still find them.
- Mobs (`data/zones/*/mobs.yaml`): the spawn loses its template, so it never spawns. The index stays reserved.
- Mob loot (same files): rolls, steal and despoil entries for missing items are dropped. In a `one_of`, a
  missing item becomes `nothing`, so the other items keep their rates.
- `sql/crystal_instance_entities.sql`: instance NPCs and mobs, which are still in SQL.
- `sql/crystal_items.sql`: synth recipes, fishing, gardening and the scripted drop lists. `item_basic` and
  the other item tables are left alone, so characters that already hold a missing item still load.

This turns the content off for every player on the server, PC clients included.

## Using it

Add `crystal` as the **last** line of `modules/init.txt`. Loot lists are replaced whole by a data patch, so
these files were built on top of the patches listed before them. Then run `dbtool` to apply the SQL and restart
`xi_map`.

## Regenerating

The files above are generated and say so in their first lines. Don't edit them by hand; rerun the generator
after changing the zone data, `init.txt` or the compat maps:

```
python tools/client_2010_module.py <server root>
```

It replaces only the files it generated, so anything else added to this module is kept. The generator lives in
the PS2 project (rubymatrix/ffxi-ps2-main).
