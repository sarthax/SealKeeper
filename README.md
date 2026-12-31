# SealKeeper

Tracks the Valhalla Exchange NPC turn-ins (Empyrean +1 and +2, relic armor +2, relic and mythic
weapons, Tier IV ZNM trophies) and trades them from Mog Garden after you confirm. Load with `/addon load sealkeeper`; `/sk` opens the window.

## Install

Copy the `addons/sealkeeper` folder into your Ashita v4 `addons` folder, then in game type
`/addon load sealkeeper` and `/sk`.

**Rule risk:** Valhalla's public rules (section 2) prohibit tools that perform automated actions and
sending modified packets. The trade button builds and sends a trade packet. Using it is at your account's risk.

## Window

| Tab | What it does |
|---|---|
| Overview | Every job and slot for a tier: done, READY, stored (you have all the materials, but not all in your inventory), partial. Click a cell for details. An Armor section (the unupgraded Empyrean pieces, and each tier) and a Weapons section (relic or mythic, weapon by level); a cell opens that piece or weapon. NQ, +1 and +2 armor are tracked separately: each page shows only that piece, held or on a slip. The Empyrean grids name each job's set, such as THF Raid. |
| Piece | Base piece, materials, where they are, which monsters. "Track this piece" adds it to the hunt list. Trade button. |
| Weapons | Relic Lv80/85/90 and mythic Lv75/80/85/90: weapon to trade, materials, gil, track and trade. |
| Counts | +2 Stones, Coins, Jewels and Cards, +1 seals, relic items, weapon currencies and gil, across every bag. Hover for the bags. |
| Hunt | What the tracked pieces still need, by zone and monster. Sort by zone, by seal or item (one group per needed item), or by job (each job counted on its own). The choice is remembered. Click a monster. |
| Monster | Conflux and map position, the `???` with distance and direction, pop items and key items, whether the monster is visible, and family, senses, weaknesses and TP moves. BG-Wiki, FFXIclopedia and Valhalla DB buttons. |
| Log | NPC distance and recent messages. |

Beside the Exchange NPC, a small panel offers each turn-in you can make, even with the window closed.
Every trade shows its item list first and is sent once, only when you press **Confirm trade**.

## Commands

`/sk` · `/sk status` · `/sk track|untrack|trade <job> <head|body|hands|legs|feet> <+1|+2|af2>` ·
`/sk track|untrack|trade <weapon> <level>` (e.g. `/sk trade spharai 80`) ·
`/sk confirm` · `/sk cancel` · `/sk npc` (set the Exchange NPC from your target) · `/sk announce on|off`

## Where the data comes from

- Turn-in quantities: Valhalla wiki, `exchange_vendor`.
- Seal and material monsters, ranks and positions: taterz's forum guide (2016). It says Gaizkin does not exist,
  and gives two positions for Nonno.
- Feet seal synth ingredients: db.valhalla.group.
- `mobs.lua` (pop requirements, `???` positions, family, moves, resistances): the local DSP server source.
  Valhalla runs modified code, so these can differ. 49 of 118 monsters have no `???` pop recorded there.

## Weapons

**The gil amount picks which weapon you get.** A weapon trade sends that gil along with the items;
check the list before you confirm. Gil amounts and materials are from the Valhalla wiki. Weapon item
IDs are from the local server source. That source has two Lv75 versions of each mythic: the one with
the weapon skill is treated as the NPC's Lv75, and the one without as the "blank" used for Lv90. That
is an inference.

Not covered: the Lv75 relic purchase and the Mog Kupon W-EMI trade (other NPCs), and the empyrean
weapon and high-tier augment exchanges on their own wiki pages.

## Tests

`py -3.11 addons/sealkeeper/tests/run.py` (needs `lupa`). They use a fake game. In the live game,
Empyrean +1 trades have worked; weapon trades have not been confirmed.

## License

GPL v3.

## Valhalla DB monster links

`dbids.lua` holds the number used in `db.valhalla.group/mob_display.php?id=`. The numbers are spawn IDs
from the local server source. If a button opens the wrong monster, replace its number in that file.

## Removing tracked items

The Hunt tab lists everything tracked, each with a Remove button (and Remove all). The Monster tab
lists the tracked pieces that need that monster, with the same button.

## Storage slips

Armor stored with a Porter Moogle is read from the storage slips in your bags, so nothing is sent to
the server. It counts as owned and shows its slip number (on the Overview cell and the Piece tab), but must be retrieved before you can trade
it. Weapons are on no slip.

The server source sends the slip's new data only when you zone, so zone after storing something.
`/sk slips` lists what the client currently sees on each slip. The slip lists (`slips.lua`) are from the local server source.

## Icons

Item icons are read from the game's own item files, as in ValSynth. `/sk icons <item id>` says why
one is not showing.
