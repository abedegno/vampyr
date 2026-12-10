# Vampyr data formats

These layouts describe the supplied DOS files and the recovered Turbo Pascal 5.5
loaders. Field names are inferred. Offsets below are zero-based bytes within a
record. `Seek` addresses records, starting at zero, using the size passed to
`Reset` or `Rewrite`.

`Byte` is unsigned, `ShortInt` is signed, `Integer` is signed 16-bit, `Word` is
unsigned 16-bit, and `LongInt` is signed 32-bit. Multibyte integers are little
endian. Pascal `string[N]` occupies N+1 bytes: a length byte followed by N character
bytes, without a terminating zero. Text uses DOS character bytes. Arrays store
the rightmost index contiguously.

## Player save

`PLAYER.SAV` contains one 77-byte record. `Title.SavePlayer` writes it and
`GameIO.LoadPlayer` reads it. No initial save is included in `assets/original/`; character
creation produces one. `Globals.TPlayer` describes its storage.

| Offset | Bytes | Meaning |
| --- | --- | --- |
| 0 | 11 | Name, `string[10]` |
| 11 | 1 | Race, 0 human, 1 dwarf, 2 elf, 3 Corantir, 4 Victor, 5 Brian |
| 12 | 1 | Level |
| 13 | 2 | Maximum health, `Integer` |
| 15 | 2 | Current health, `Integer` |
| 17 | 2 | Gold, `Integer` |
| 19 | 4 | Experience, `LongInt` |
| 23 | 1 | Maximum mana |
| 24 | 1 | Current mana |
| 25 | 6 | Strength, intelligence, dexterity, constitution, charisma, luck |
| 31 | 4 | Base attack, defense, offensive magic, defensive magic |
| 35 | 9 | Current attack, defense, offensive magic, defensive magic, miscellaneous magic, lock picking, climbing, stealing, perception |
| 44 | 1 | Equipped weapon |
| 45 | 1 | Equipped armor |
| 46 | 5 | Parchment found, Dalagash known, Myron leader challenged, talisman found, sage found |
| 51 | 6 | Vampyr defeated, followed by five claimed mission reward flags |
| 57 | 4 | Blue rose, met Dalagash, bought drinks, rust armor flags |
| 61 | 1 | World X |
| 62 | 1 | World Y |
| 63 | 1 | Temporary spell effect |
| 64 | 1 | Temporary effect counter, `Inventory.EffectTurns` |
| 65 | 5 | Backpack weapon item numbers, `Inventory.Backpack[1..5]` |
| 70 | 6 | Item condition slots, signed or unsigned views |
| 76 | 1 | Armor condition, `ShortInt` |

Several ranges have overlapping views in `Globals`. `ArmorAndMissions[0]`
shares the armor byte, and indices 1..5 share the mission flags. The six-byte
`MissionAndVictoryFlags` initialization view also includes the victory byte.
[State semantics](state-semantics.md) gives each mission/reward flag's trigger,
explains the inventory and condition slots, and lists monster ability codes.

The effect byte uses the named constants `NoEffect` through `TimeDelay` (0..8).
The Victor and Brian races are selected by the special name checks in
`Title.InputName` and `Title.InputRace`.

## Monster templates

`LANDMON.DAT`, `TOWNMON.DAT`, `DUNGMON.DAT`, `RUINMON.DAT`, and `LIFEMON.DAT`
each contain 13 records of 28 bytes, 364 bytes per file. `GameIO.LoadMonsterTypes`
loads these into `EnemyTemplates[0..12]`.

| Offset | Bytes | Meaning |
| --- | --- | --- |
| 0 | 16 | Name, `string[15]` |
| 16 | 2 | Health, `Integer`, also accessed through a low-byte view |
| 18 | 2 | Experience reward, `Word` |
| 20 | 1 | Attack skill |
| 21 | 1 | Natural armor rating |
| 22 | 1 | Weapon item |
| 23 | 1 | Armor item |
| 24 | 1 | Maximum group size |
| 25 | 1 | Magic resistance |
| 26 | 1 | Treasure class, `TreasureClass` |
| 27 | 1 | Monster ability code, `Ability` |

The supplied templates have names of at most 13 characters and group sizes of at
most eight. Health must retain both its integer and byte views because different
routines read it differently.

## Map characters and wandering groups

`ENCONTER.SET` contains 298 records of 147 bytes, 43,806 bytes in total. The
filename's spelling is intentional. `GameIO.LoadEncounters` loads a selected
range and allocates 148 bytes for each `TMapCharacter`.

| Offset | Bytes | Meaning |
| --- | --- | --- |
| 0 | 1 | Monster/character kind, an index into the active templates |
| 1 | 1 | State |
| 2 | 1 | Group member count |
| 3 | 1 | X |
| 4 | 1 | Y |
| 5 | 71 | First conversation, `string[70]` |
| 76 | 71 | Second conversation, `string[70]` |
| 147 | 1 | `OldTile`, added in memory, absent from the disk record |

Loading saves the underlying map tile in `OldTile` and places tile 28 at the
character's location. The two conversations are selected by `Vampyr.Talk`.
A first conversation beginning with the four bytes `SPL ` dispatches to
`SpecialDialogue` using the raw character code of the following byte. It does
not parse a decimal number. Eleven supplied records use this marker.

`TWanderingMonster` is a six-byte in-memory group containing kind, state, member
count, X, Y, and old tile. Its member count is distinct from each combatant's
health in `Combat.TCombatant`.

## Maps

`WORLD.MAP` contains 11,000 bytes, viewed as `array[1..110,1..100] of Byte`.
Local maps use 2,500-byte records, each an `array[1..50,1..50] of Byte`.
The first index is X and the second is Y. Thus a tile's offset is
`(X-1)*Height + (Y-1)` within its map record. Tile meanings depend on the active
region and its image and collision tables.

| File | Bytes | Map records |
| --- | --- | --- |
| WORLD.MAP | 11000 | One 110 by 100 world |
| TOWN.MAP | 15000 | Six 50 by 50 maps |
| DUNGEON.MAP | 15000 | Six 50 by 50 maps |
| CASTLE.MAP | 7500 | Three 50 by 50 maps |
| VCASTLE.MAP | 7500 | Three 50 by 50 maps |
| RUIN.MAP | 5000 | Two 50 by 50 maps |
| AFTER.MAP | 2500 | One 50 by 50 map |
| THEEND.MAP | 2500 | One 50 by 50 map |

`GameIO.LoadRegion` and `LoadFloor` select the records. `Globals.BlocksMovement`
and `BlocksSight` describe the active tiles. `World` renders a seven by seven
viewport. These tables and the visibility margin retain their original extended
indexing and overlapping storage.

## Tile and character images

The `.CON` files use 324-byte records of 18 by 18 palette-index bytes. The loaders
render each source pixel twice horizontally, producing a 36 by 18 image, and
capture it in a Borland BGI buffer. Palette index zero is skipped while drawing.
The source array is indexed as `[horizontal,vertical]`, so vertical bytes are
contiguous.

| Files | Records per file | Bytes per file |
| --- | --- | --- |
| LAND.CON, TOWN.CON, DUNGEON.CON, AFTER.CON, THEEND.CON | 20 | 6480 |
| LANDMON.CON, TOWNMON.CON, DUNGMON.CON, RUINMON.CON, LIFEMON.CON, ENDMON.CON | 26 | 8424 |
| UNIV.CON, PLAYER.CON | 15 | 4860 |

`GameIO.LoadTerrainImages`, `LoadMonsterImages`, `LoadPlayerImage`, and `InitWorld`
perform these conversions. BGI image buffers contain driver-specific image data;
they are different from the disk pixel records. The title and menu `.PIC` and
numbered image files use other dimensions; see their local array declarations in
`Title` and `GameIO.DrawFrame`.

## Signs and boat courses

`SIGN.DAT` contains 45 records of 144 bytes, 6,480 bytes in total. Each record has
X and Y bytes followed by two `string[70]` values. `Vampyr.ReadSign` checks three
records starting at `SignAreaIndex*3` and displays the matching sign.

`BOAT.DAT` contains twenty 25-byte courses, 500 bytes in total. Each byte is
0 for the end, 1 north, 2 east, 3 west, or 4 south. `Shops.Sail` follows the
selected course; a nonzero final byte continues in the next record. Combat
projectile directions have a different encoding: 1 north, 2 south, 3 west,
4 east.

## Combat encodings

`Combat.ResolveCombat` returns 0 for victory, 1 for defeat, 2 when the player
retreats, or 3 when enemies retreat. The internal value 10 means combat continues.
`NoTarget` (255) is the command handler's sentinel before a fight is selected.

The monster state normally uses 1 for approach/attack and 2 for retreat.
Confusion adds an offset to the base state: 20 selects flight, 30 approach, and
40 no movement. The base state is retained so it can be restored. These are
state encodings, distinct from the result codes above.

`FireMissile` returns 0 for a hit on the player, 1..8 for a monster slot, or 9
for a missed shot. Its internal value 10 means the missile remains in flight.
