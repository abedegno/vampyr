# Recovered game state meanings

These names come from the recovered routines and supplied data files. They are
inferred descriptive names, not recovered debug symbols. Save offsets below are
zero-based within the 77-byte player record. The source retains the original
behavior, including flags set before the event a player might expect.

## Mission progress

`Player.Equipment.Progress.Missions` contains five bytes. Each named field is
zero initially and is set to one by the event below.

| Save offset | Field | Observed write | How the game uses it |
| --- | --- | --- | --- |
| 46 | ParchmentFound | `SpecialDialogue(55)` takes the parchment from a cleric's desk | Completes the king's first mission, investigating the missing clerics |
| 47 | DalagashKnown | `SpecialDialogue(54)` explains Dalagash's plan | Completes the second mission, finding out who Dalagash is |
| 48 | MyronLeaderChallenged | `Attack` selects town character kind 5 at world Y=92 and dispatches dialogue 65, before calling `ResolveCombat` | Counts as completing the third mission, stopping Myron's invasion |
| 49 | TalismanFound | Combat treasure class 6 announces the talisman | Completes the fourth mission, retrieving the talisman from the dragon |
| 50 | SageFound | `SpecialDialogue(56)` speaks to the captured sage | Completes the fifth mission, finding the missing sage |

The Myron field deliberately describes the trigger. The engine does not wait
for a victory result to set it. No gameplay correction has been made.

The king's dialogue is `SpecialDialogue(50)`. It inspects completed missions and
unclaimed rewards, pays the rewards, and sets the corresponding claim bytes.
These claim bytes are distinct from the completion flags.

| Save offset | Claim field | Gold | Experience |
| --- | --- | --- | --- |
| 52 | ParchmentRewarded | 200 | 300 |
| 53 | DalagashRewarded | 400 | 500 |
| 54 | MyronRewarded | 700 | 800 |
| 55 | TalismanRewarded | 1100 | 1200 |
| 56 | SageRewarded | 1500 | 1600 |

`Claims.MissionRewards[1..5]` is the indexed view used by this loop. The loop
reads `ArmorAndMissions[1..5]`, which overlays the five completion flags; index
zero in that alternative view is the equipped armor. The six-byte
`MissionAndVictoryFlags` initialization view spans the five completion flags and
the victory byte at offset 51.

`Claims.VampyrDefeated`, offset 51, is the endgame flag. Treasure class 5 sets it
when Vampyr is defeated. The main loop exits on this flag; `Shops.ShowEnding`
clears it before saving the post-ending character. It is not an unclaimed sixth
mission reward.

Completion and reward flags also influence resurrection, advancement, merchant
access, the Myron encounter selection, and passage to Vampyr's island. They are
retained independently so a mission can be complete before its reward is claimed.

## Inventory and condition

| Save offset | Source field | Meaning |
| --- | --- | --- |
| 44 | Abilities.Weapon | Equipped weapon item number |
| 45 | Equipment.Armor | Equipped armor item number |
| 64 | Inventory.EffectTurns | Counter used to expire temporary effects |
| 65..69 | Inventory.Backpack[1..5] | Five backpack weapon item numbers; zero means an empty slot |
| 70 | Condition.Equipped | Equipped weapon condition, signed byte |
| 71..75 | Condition.Pack[1..5] | Conditions of the five backpack weapons |
| 76 | ArmorCondition | Equipped armor condition, signed byte |

`Condition.SignedValues[0..5]` and `Condition.Values[0..5]` provide signed and
unsigned views of the weapon-condition slots. Index zero is the equipped weapon;
indices one through five correspond to backpack slots. Both views are preserved
because the recovered routines use both. Swapping a weapon also swaps its
condition byte. Buying and taking loot initialize the matching condition slot.

`EffectTurns` was previously exposed as inventory slot zero. It does not hold an
item. Movement and combat advance it, and a value above 100 resets temporary
effects. Spells seed different starting values, so it is not a count of turns
remaining. `ResetStatusEffects` resets it to zero. Backpack storage is now a
normal five-element array without the earlier counter/item variant views.

## Other persistent flags

| Save offset | Field | Observed meaning |
| --- | --- | --- |
| 57 | Special.BlueRose | Purchased protection against Vampyr's bite; also affects resurrection scoring |
| 58 | Special.MetDalagash | Dialogue 57 has occurred; map/floor loaders use it to open or restore castle passages |
| 59 | Special.BoughtDrinks | Remembers buying drinks for the drunk, selecting the alternate conversation; cleared when loading the world region |
| 60 | Special.RustArmor | The king's wizard has taught the Rust Armor spell, enabling combat spell L |

These are flags outside the five backpack weapon slots. In particular, the blue
rose and talisman are not ordinary backpack weapon entries.

## Monster abilities

`TEnemyTemplate.Ability` is byte 27 of each 28-byte monster record. All supplied
records use values 0 through 4. The shared constants name these codes.

| Code | Constant | Behavior | Examples in supplied templates |
| --- | --- | --- | --- |
| 0 | AbilityNone | No ability selected by the generic ability branches | Ordinary monsters and characters |
| 1 | AbilityMagicMissiles | Fires magic missiles in the approach/attack branch | Evil Cleric; Good Cleric |
| 2 | AbilityFireball | Fires a fireball in that branch | Dragon; Dalagash |
| 3 | AbilityRustArmor | A successful hit can destroy metal armor | Green Slime; Rust Monster |
| 4 | AbilityRegeneration | Eligible living combatants can regain health | Troll; Conquer Worm; The Vampyr |

Evidence is in `Combat.MonsterAttack` and `Combat.ResolveCombat`, corroborated by
the supplied `*MON.DAT` records. Spell abilities subtract one from the code to
select the corresponding `ApplySpellDamage` mode. Rusting checks metal armor
item ranges and has a 30 percent roll after a hit. Regeneration is gated by the
first combatant's ability, then checks each eligible combatant; health increases
by one or two and is not explicitly clamped after that addition.

Vampyr also has separate behaviors. A name check for `The Vampyr` can introduce
additional combatants, and a kind/location check in `MonsterAttack` selects the
bite attempt. The blue rose blocks that attempt. These behaviors do not introduce
additional values in the ability byte.

## Treasure classes

`TEnemyTemplate.TreasureClass` is byte 26. The supplied files use 0, 1, 2, 3, 5,
and 6; code 4 is absent and has no named behavior in the recovered treasure case.

| Code | Constant | Combat treasure behavior |
| --- | --- | --- |
| 0 | TreasureNoGold | No gold awarded by the class switch |
| 1 | TreasureSmall | 5..39 gold |
| 2 | TreasureMedium | 20..84 gold |
| 3 | TreasureLarge | 50..179 gold |
| 5 | TreasureVampyr | Announces Vampyr's defeat and sets `Claims.VampyrDefeated` |
| 6 | TreasureTalisman | Announces the talisman, sets `Missions.TalismanFound`, and awards 50..179 gold |

Weapon and armor loot is handled separately, so code zero does not mean that
all possible loot is suppressed. The overworld chest/pickpocket helper also uses
classes 1..3, with its own item chances and stolen-gold calculation.

The exact template values and source references are recorded in
`original/re/state-semantics.json`. The original record sizes, data offsets, and executable
bytes are preserved by the compiler gate.

## Other resolved globals and remaining uncertainty

`AreaTreasureClass` at DGROUP offset `$0804` was previously called `InRegion`.
Its only value read is the argument to the chest treasure helper in `GetChest`.
Region loading chooses small, medium, or large treasure by area. It is separate
from the active region code in `Screen.Keys.AreaMode`.

`SignAreaIndex` at `$0805` was previously called `EncounterMode`. Its only value
read selects a three-record group in `SIGN.DAT`. Loaders assign the town or floor
index used by `ReadSign`.

`Screen.Keys.HearMonsters` at `$028C` was previously called `Track`. The perception
toggle changes it and prints the perception on/off messages. It is passed as the
`HearMonsters` argument to `CheckPerception`; that flag gates the overworld noise
report. The local secret-door check does not test it, so the name does not imply
that the toggle disables every perception check.

The reserved control byte at `$028D` has no identified independent purpose and
retains its neutral name. It has no observed reads; the overlapping visibility
margin can write it during the ending. Unused monster ability values and absent treasure class 4 remain
unnamed. Names for those would require evidence beyond the supplied routines and
data, rather than an assumption based on neighboring values.
