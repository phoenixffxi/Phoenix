"""Hand-checked pairs for entity_map.bin that the alignment can't find, per client version.

entity_map.py aligns named NPCs on their name and unnamed ones on the events they carry. When an event was reworked
after the older client shipped, its unnamed actors can carry different events today and stay unmapped. The older
client still lists them as actors the event needs, waits for them, and the server can't answer (actIndexFromClient
finds no index): the same stall as the Home Point note in entity_map_suffix.py.

Each hint below was checked by hand and says why. A hint fills a slot only if today's index is unmapped and no other
index of today maps to that older index; otherwise it is skipped with a warning, so a better alignment wins and a
stale hint shows up in the build output. MOVES lists the few pairs where the alignment picked the wrong one of today's
same-named NPCs. build_maps.sh runs this right after entity_map.py.

    python entity_map_hints.py <version> <entity_map.bin in> [<entity_map.bin out>]     (no out = preview only)
    python entity_map_hints.py --suggest <version> <entity_map.bin in>

--suggest lists unmapped older event actors whose neighbours map with the same offset onto a free index of today,
for review. It never applies them: the rule also finds wrong pairs, and a wrong pair shows today's NPC to the older
client. It reads both installs, so it needs XI_OLD (and XI_OLD_HIGH_SHIFT) as entity_map.py does.
"""

import sys

from ffxidat import *
from entity_map import ent_id, ents, event_id, events_by_index, names_by_index, rec_size
from entity_map_suffix import read_map, write_map

NONE = 0xFFFF
IDLE_EVENT = 0xFFFE  # carried by many actors, not a scripted event

# version -> [(zone, today's index, older index, why)]
HINTS = {
    "20100904_2": [
        # Lower Delkfutt's Tower, CoP: The Rites of Life intro: the cast sits 23 (0x17) NPC list entries later today,
        # and these two unnamed actors pair on their events, which changed when event 22 was split into 22 and 36-39.
        (184, 0x12F, 0x118, "CoP: The Rites of Life intro actor; event 22 in 2010, events 36/38/39 today"),
        (184, 0x136, 0x11F, "CoP: The Rites of Life intro actor; event 22 in 2010, event 39 today"),
        # South Gustaberg: the 2010 "???" carries the idle event, so the 2010 client waits for it before every event in
        # the zone. Today it moved to the end of the list with events 0, 1 and 906; both carry the same work table.
        (107, 0x2EB, 0x262, "??? that every 2010 event waits for; idle event in 2010, events 0/1/906 today"),
        (32, 0x098, 0x03A, "Sealions Den cutscene actor, Zilartian"),
        (32, 0x099, 0x03B, "Sealions Den cutscene actor, Zilartian"),
        (32, 0x09A, 0x03C, "Sealions Den cutscene actor, Zilartian"),
        (32, 0x09D, 0x03F, "Sealions Den cutscene actor, Zilartian"),
        (32, 0x09E, 0x040, "Sealions Den cutscene actor, Zilartian"),
        (36, 0x074, 0x043, "unnamed actor; events 1/32001 in 2010, 1/7 today"),
        # Empyreal Paradox: Altana and "???" carry the idle event, so without them the client waits before every event in
        # the zone. All of their work values are in today's blocks. 20110427_0 split event 32001 into 32001, 6 and 7.
        (36, 0x07A, 0x01F, "Altana; idle event before and after the split"),
        (36, 0x07B, 0x020, "???; idle event before and after the split"),
        (36, 0x07C, 0x021, "unnamed actor; events 1/2/3/4/32001 before the split, 1/2/3/4/6/7 after"),
        (36, 0x078, 0x02E, "unnamed actor; events 2/3/4/5 before the split, 2/3/6 here and 4/5/7 on 0x079 after"),
        (51, 0x29C, 0x278, "unnamed actor; events 22 in 2010, 22 today"),
        (51, 0x2A1, 0x27D, "unnamed actor; events 21 in 2010, 21 today"),
        (51, 0x2A3, 0x27F, "unnamed actor; events 21 in 2010, 21 today"),
        (51, 0x2C0, 0x29C, "unnamed actor; events 16/17/18/19 in 2010, 16/17/18/19 today"),
        (51, 0x2C1, 0x29D, "unnamed actor; events 16/17/18/19 in 2010, 16/17/18/19 today"),
        (51, 0x2C2, 0x29E, "Ratihb; events 16/17/18/19 in 2010, 16/17/18/19 today"),
        (51, 0x2C3, 0x29F, "Najelith; events 18 in 2010, 18 today"),
        (51, 0x2C4, 0x2A0, "Gadalar; events 16 in 2010, 16 today"),
        (51, 0x2C5, 0x2A1, "Wajran; events 16/17 in 2010, 16/17 today"),
        (51, 0x2C6, 0x2A2, "PAKU02; events 16/17 in 2010, 16/17 today"),
        (51, 0x2C7, 0x2A3, "PAKU03; events 16/17 in 2010, 16/17 today"),
        (51, 0x2C8, 0x2A4, "FAN3; events 16/17 in 2010, 16/17 today"),
        (51, 0x2C9, 0x2A5, "FAN4; events 16/17 in 2010, 16/17 today"),
        (51, 0x2CA, 0x2A6, "FAN7; events 16/17 in 2010, 16/17 today"),
        (51, 0x2CB, 0x2A7, "FAN8; events 16/17 in 2010, 16/17 today"),
        (51, 0x2CC, 0x2A8, "unnamed actor; events 16/17/18 in 2010, 16/17/18 today"),
        (51, 0x2CD, 0x2A9, "Shayadar; events 16/17/18/19 in 2010, 16/17/18/19 today"),
        (51, 0x2CE, 0x2AA, "Habadahl; events 18 in 2010, 18 today"),
        (51, 0x2CF, 0x2AB, "Malzaab; events 18 in 2010, 18 today"),
        (51, 0x2D0, 0x2AC, "HEI1; events 18 in 2010, 18 today"),
        (51, 0x2D1, 0x2AD, "HEI3; events 18 in 2010, 18 today"),
        (51, 0x2D2, 0x2AE, "HEI5; events 18 in 2010, 18 today"),
        (51, 0x2D3, 0x2AF, "HEI7; events 18 in 2010, 18 today"),
        (51, 0x2D4, 0x2B0, "Wajran"),
        (65, 0x23C, 0x224, "unnamed actor; events 227 in 2010, 227 today"),
        (65, 0x244, 0x22C, "unnamed actor; events 223/227 in 2010, 223/227 today"),
        (80, 0x2C8, 0x2B9, "unnamed actor; events 71/73 in 2010, 177/179/181 today"),
        (80, 0x2C9, 0x2BA, "unnamed actor; events 71/73 in 2010, 177/179/181 today"),
        (80, 0x2CA, 0x2BB, "unnamed actor; events 71/73 in 2010, 177/179/181 today"),
        (80, 0x2CB, 0x2BC, "unnamed actor; events 73 in 2010, 181 today"),
        (85, 0x2F7, 0x2EF, "unnamed actor; events 1/2/32000/32001 in 2010, 1/2/5/6/32000 today"),
        (85, 0x329, 0x321, "unnamed actor; events 32001 in 2010, 6 today"),
        (85, 0x32A, 0x322, "unnamed actor; events 32001 in 2010, 6 today"),
        (85, 0x32B, 0x323, "unnamed actor; events 32001 in 2010, 6 today"),
        (85, 0x32C, 0x324, "unnamed actor; events 32001 in 2010, 6 today"),
        (85, 0x32D, 0x325, "unnamed actor; events 32001 in 2010, 6 today"),
        (85, 0x32E, 0x326, "unnamed actor; events 32001 in 2010, 6 today"),
        (85, 0x32F, 0x327, "unnamed actor; events 32001 in 2010, 6 today"),
        (85, 0x330, 0x328, "unnamed actor; events 32001 in 2010, 6 today"),
        (87, 0x261, 0x254, "unnamed actor; events 60/62/78/347 in 2010, 60/62/347 today"),
        (87, 0x262, 0x255, "unnamed actor; events 60/62/78/347 in 2010, 60/62/347 today"),
        (87, 0x26E, 0x261, "unnamed actor; events 60/62/63/77/78/347 in 2010, 60/62/63/77/347 today"),
        (105, 0x215, 0x1E1, "unnamed actor; events 504/505/506/507/508 in 2010, 3/20/21/504/505/506/507/508 today"),
        (169, 0x04C, 0x071, "Magic Sludge, The Root of the Problem's NM; the mob list was reordered later"),
        (204, 0x024, 0x049, "Altedour I Tavnazia, the Pieuje's Decision NM; moved to the front of the mob list later"),
        (241, 0x0F3, 0x0E5, "Same NPC, renamed later"),
        (244, 0x09B, 0x091, "unnamed actor; events 10062 in 2010, 10206 today"),
        (244, 0x0C4, 0x0BA, "unnamed actor; events 10136/10151 in 2010, 10136/10208 today"),
        (244, 0x0C7, 0x0BD, "unnamed actor; events 10139 in 2010, 10214 today"),
        (244, 0x0C8, 0x0BE, "unnamed actor; events 10139 in 2010, 10214 today"),
        (244, 0x0C9, 0x0BF, "unnamed actor; events 10139 in 2010, 10214 today"),
        (244, 0x0CA, 0x0C0, "unnamed actor; events 10139 in 2010, 10214 today"),
# Kept only in the saved entity_map.bin: the hints pass skips occupied slots, so these can't be HINTS lines.
#       (244, 0x09C, 0x092, "unnamed actor; events 10061/10062 in 2010, 10061/10206 today"),   # unmapped; older index held by another NPC in the loaded map
#       (244, 0x09D, 0x093, "unnamed actor; events 10061/10062 in 2010, 10061/10062 today"),   # was 0x092; slot already mapped
#       (244, 0x09E, 0x094, "unnamed actor; events 10061/10062 in 2010, 10061/10062 today"),   # was 0x093; slot already mapped
#       (244, 0x0CB, 0x0C1, "unnamed actor; events 10139/10151 in 2010, 10151/10209/10210/10211/10214 today"),   # unmapped; older index held by another NPC in the loaded map
#       (244, 0x0D5, 0x0CB, "unnamed actor; events 10139/10151 in 2010, 10139/10151/10209/10211/10215 today"),   # was 0x0C1; slot already mapped

    ],
}


# version -> [(zone, today's index the alignment picked, today's right index, older index, why)]
MOVES = {
    "20100904_2": [
        # Today Harmodios is two NPCs: the shopkeeper (events 430, 491) and a copy shown only in cutscenes (event 490).
        # The older client's one NPC carries all three events and is the shopkeeper.
        (235, 0x021, 0x020, 0x01F, "Harmodios; the shopkeeper, not his cutscene copy"),
    ],
}


def apply_moves(zones, moves):
    """Give the right index of today the older index that the alignment gave its twin. Returns the pairs moved."""
    by_zone = dict(zones)
    moved = 0
    for zone, wrong, right, old, why in moves:
        m = by_zone.get(zone)
        if m is None or max(wrong, right) >= len(m) or m[wrong] != old or m[right] != NONE:
            print(
                "zone %3d: move %#05x -> %#05x skipped, already moved or the map changed"
                % (zone, wrong, right)
            )
            continue
        m[wrong], m[right] = NONE, old
        moved += 1
        print("zone %3d: older %#05x moved from today %#05x to %#05x (%s)" % (zone, old, wrong, right, why))
    return moved


def apply_hints(zones, hints):
    """Fill the hinted slots that both sides left free. Returns the number of pairs added."""
    by_zone = dict(zones)
    added = 0
    for zone, today, old, why in hints:
        m = by_zone.get(zone)
        if m is None:
            print(
                "zone %3d: hint %#05x -> %#05x skipped, the map has no such zone"
                % (zone, today, old)
            )
            continue
        if today >= len(m):
            print(
                "zone %3d: hint %#05x -> %#05x skipped, today's list has %#05x entries"
                % (zone, today, old, len(m))
            )
            continue
        if m[today] != NONE:
            print(
                "zone %3d: hint %#05x -> %#05x skipped, already mapped to %#05x"
                % (zone, today, old, m[today])
            )
            continue
        if old in m:
            print(
                "zone %3d: hint %#05x -> %#05x skipped, %#05x is already mapped from %#05x"
                % (zone, today, old, old, m.index(old))
            )
            continue
        m[today] = old
        added += 1
        print("zone %3d: today %#05x -> older %#05x (%s)" % (zone, today, old, why))
    return added


def label(names, index):
    name = names[index] if index < len(names) else b""
    return name.decode("latin1") or "(no name)"


def suggest(zones, hints):
    """Print positional candidates for unmapped older event actors."""
    pc, older = Install(PC), Install(PS2)
    hinted = {(z, o) for z, _, o, _ in hints}
    found = 0
    for zone, m in zones:
        rb = pc.read(ent_id(zone))
        ra = older.read(old_id(ent_id(zone), zone))
        if not rb or not ra:
            continue
        today_names = names_by_index(ents(rb, 32, 28))
        old_names = names_by_index(ents(ra, *rec_size(ra)))
        today_events = events_by_index(pc.read(event_id(zone)))
        old_events = events_by_index(older.read(old_id(event_id(zone), zone)))
        reverse = {}
        for i, j in enumerate(m):
            if j != NONE:
                reverse.setdefault(j, i)
        for j, evs in sorted(old_events.items()):
            evs = tuple(e for e in evs if e != IDLE_EVENT)
            if not evs or j >= 0x400 or j in reverse:
                continue
            before, after = reverse.get(j - 1), reverse.get(j + 1)
            if before is None or after is None or after - before != 2:
                continue
            i = before + 1
            if i >= len(m) or m[i] != NONE:
                continue
            found += 1
            print(
                "zone %3d: older %#05x %-24s events %-24s -> today %#05x %-24s events %s%s"
                % (
                    zone,
                    j,
                    label(old_names, j),
                    evs,
                    i,
                    label(today_names, i),
                    today_events.get(i, ()),
                    "  [hinted]" if (zone, j) in hinted else "",
                )
            )
    print("%d candidate(s); check each by hand before adding it to HINTS" % found)


def main():
    args = sys.argv[1:]
    if args and args[0] == "--suggest":
        if len(args) != 3:
            raise SystemExit(__doc__)
        version, src = args[1], args[2]
        suggest(read_map(src), HINTS.get(version, []))
        return

    if len(args) not in (2, 3):
        raise SystemExit(__doc__)
    version, src = args[0], args[1]
    dst = args[2] if len(args) == 3 else None

    zones = read_map(src)
    hints = HINTS.get(version)
    if hints is None:
        print("no hints for version %s; map unchanged" % version)
    else:
        print("%d hint(s) applied" % apply_hints(zones, hints))
    print("%d pair(s) moved" % apply_moves(zones, MOVES.get(version, [])))
    if dst:
        write_map(dst, zones)
        print("wrote", dst)


if __name__ == "__main__":
    main()
