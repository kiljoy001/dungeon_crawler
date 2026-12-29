# Vaultfall: a first-person party dungeon crawler for Wada

Status: **approved for implementation**.  The Python history in `src/`
stays in the repository unchanged.

Title: **Vaultfall**.

This document specifies the game, the Limbo module layout, the data
files, the UI and input contract, the test plan and the order of work.
It is written to be reviewed and cut down before implementation.

---

## 0. World facts

These are the author's, and the generators only echo them:

- The vaults are **seals**.  They hold back things that do not belong
  in the world above: the suppressed.
- The seals are **machines**, and machines fail.  Every age of the
  world above ends when a seal leaks and a dark age follows.
- History is the chain of **sealings and leaks**: each age raises a
  sealer who binds the suppressed again, usually with the last age's
  tools, and each binding is bought and later lost.
- The present age is the latest link.  Its seal holds, but poorly,
  and that is why people still go down.
- The player meets this twice: **rumors** in town, from real people,
  and **finds** below: records, marks, and the seal-tools themselves.
- There is no wide world map.  The sprawl is **down**: each deeper
  floor is wider and less known than the one above it, and the
  danger grows with depth.  Depth is also time: the deepest seals
  are the oldest, so going down is going back through the ages.
- Rooms sprawl two ways.  **Horizontal** rooms spread wide and
  branch, and are where the wandering happens.  **Vertical** rooms
  go up and down in place: shafts, pits, stacked galleries, and
  tall seal chambers, where the depth of the pit shows inside a
  single room and a fall is a faster, worse way down.
- **Ladders** connect the levels inside vertical rooms: down into
  pits, up to galleries, and along shaft walls.  A ladder is a slow,
  exposed way to move, so it is a choice and not just a stair with
  another skin.
- **Stairs up** are cut into the wall, one to a floor.  They climb to
  the surface or to some floor above, and say which before you go.
- **Portals** only go down: a deep portal drops you further down, past floors you have not
  earned, into danger you have not scouted.  Dropping is a gamble:
  it skips the walk and keeps the risk.  A portal **shows its far
  side**: looking into one frames the place it opens on, so the
  drop is a risk you can see before you take it.
- The descent changes genre as it deepens.  The top is fantasy
  stone and wood; below that, the old machines show through; and
  the deepest floors are science-fiction horror, all cold metal,
  bad light, and things grown where nothing should grow.
- The deep floors have a **wandering danger**: a leak given shape,
  drifting the halls on its own path and passing through walls as
  if they were not there.  Doors and corners do not save you from
  it, so the deep game is partly about watching for it and being
  elsewhere.  The deeper the floor, the more of them drift.

The generation method (events first, causes found after in shared
state) may be borrowed.  The world, names, and text may not.

**Frozen.**  These facts are settled; new systems wait until the
build below is walkable.  Build order: (1) the Daggerfall-style
block generator, sized by depth; (2) vertical rooms with ladders;
(3) deep portals that show their far side; (4) wandering leaks.

## 1. What this is

A small first-person party RPG crawler that runs as a Dis application
on wm9/Wada: a desktop window under emu, and a live tile on the goyave
tablets running Harvey (1024x600 landscape, 600x1024 portrait, touch
input).  The same `.dis` runs everywhere; the app contains no panel,
input-node or host-path facts.  The Python history stays on `main`;
this branch adds the Limbo design and, later, the Limbo implementation.

The one-sentence version: **a party of four
descends a three-floor vault through a stepped first-person view,
fights turn-based battles built on the five original stats and the
magic/psycho pools, and saves between floors.**

The dungeon view follows the Phantasy Star I/II tradition: one grid
cell per step, 90-degree turns, flat-shaded wall planes, a corner
automap, and animated torchlight and dust.  The outside trail follows
Sword of Vermilion: a first-person dirt road under sky and mountains,
lined by trees, with its own encounters.  The approach is short and
safe; the way back is a hard forest maze.  Loot follows Borderlands
(without guns): generated bases, prefixes, suffixes and rarity tiers.  It is deliberately not a
free-look 3D engine; movement and combat stay discrete so the rules and
the save remain deterministic.

Content is parameters and deterministic generation, not pixels and
models.  Walls, floors, doors, props and effects are emitted by code
from a small text room description and a material library; the
renderer derives shading, pattern and light from those numbers.  There
are no texture files, sprite sheets or meshes to ship.

### Decisions at a glance

- **Original game.**  Names, characters, abilities, items, floors,
  text and visual rules are written for this project.  Nothing is
  taken from an existing game and no third-party font, tileset or
  image is shipped.  The dungeon is a stepped first-person grid view;
  its walls, props, lights and effects are generated from parameters.
- **Rules and battle are headless.**  `rules`, `data`, `battle`,
  `explore`, `save`, `material` and `room` do not load `draw.m`, do not
  open `/dev`, and do not read the clock.  They run under emu with
  `limbtest`.  The wall projection and the final lighting pass live in
  `view`, which is a UI module and is tested through pure geometry and
  material functions.
- **Data is text.**  Enemies, abilities, items, effects, callings,
  floors and materials are Plan 9-style libtab-shaped tables, editable
  and diffable.  The `random:[min,max]` convention from
  `src/Items/BaseItem.py` stays, but rolls come from the run's seeded
  RNG.  A material is a few parameters (pattern, colours, scale,
  wear, seed); a room is a grid plus those parameters.  No pixel or
  model data is stored.
- **One deterministic run.**  One 32-bit RNG state per save, advanced
  in a fixed order.  The same seed and the same action script produce
  the same battle, event for event.  Facing is part of the run; turn
  and step commands are explicit.  Animation is presentation only and
  never draws from the run RNG or changes state.
- **Builds, not classes.**  Four callings set a starting spread and an
  innate ability.  Growth is stat allocation, and abilities unlock by
  stat threshold, so the party's shape comes from the five stats.
- **Portable app.**  The app draws through wm9's per-app `/dev/draw`
  and reads the wm9 line input protocol.  The UI is laid out from the
  actual window size, never from a device profile.
- **Python history stays.**  This is a port of the *design*, not a
  translation of the Python files, and the known bugs are fixed and
  regression-tested.

### Non-goals for v1

- No scripted NPC dialogue, quests, crafting or stealth.  The only
  NPC speech is the engine-backed rumor system in §13.  Shops and the
  town loop are in §2.10.
- No audio.
- No third-party art, fonts, tilesets or image files.  All visuals are
  original and generated by the renderer from text parameters
  (§4.10, §4.11); no texture or model assets are shipped.
- No free-look or smooth movement.  Movement stays cell-to-cell with
  90-degree turns.
- No mid-battle save.
- No network, no multi-player, no cloud save.
- No scripting language for data: the effect and AI vocabulary is a
  fixed, documented set.

---

## 2. The game

### 2.1 Party and callings

The player starts a run by choosing **three** (the default) or **four**
of the four callings below.  A party member is a calling plus a name, a level and
five stats.  Callings are not classes: they do not restrict equipment
or abilities, they only set the start and one innate ability.  Any
member can develop in any direction by spending level-up points.

| Calling | PHY | AGI | WIL | CHA | INT | Innate ability | Idea |
|---|---:|---:|---:|---:|---:|---|---|
| Warden | 26 | 16 | 20 | 14 | 14 | Cleave | Melee anchor, highest health, guards well |
| Wayfarer | 16 | 26 | 16 | 16 | 18 | Slipstep | Fast, accurate, evasive, good with items |
| Emberwright | 12 | 16 | 20 | 16 | 28 | Ember lance | Magic damage and wards |
| Bellringer | 14 | 18 | 20 | 28 | 14 | Dread note | Psycho damage, fear and control |

Starting spreads are data (`data/callings.tab`), not constants.  Stat
values run from 1 to 40; starting values are 12–28.  Names come from
`data/names.tab` and can be cycled by tapping the name at creation, so
the game needs no text entry (wm9 sends no character keys).

A run's party is fixed once started.  Downed members stay down after a
battle until a skill, an item or a night at an inn raises them.  The
mender is the first to raise (willpower 30); the warden, at willpower 68,
does it with 30% of their own current health (never more than half of
what the other can hold) and 24 psycho.  A party wipe is a defeat and reloads the last
save (no permadeath).

### 2.2 Stats and derived values

The five stats carry over unchanged from `src/Stats/Stats.py`:

- **physical** — health, physical damage and physical defence, guard.
- **agility** — turn order, physical accuracy and evasion, flee.
- **willpower** — magic and psycho pools, magic defence and effect
  resistance, psycho resistance.
- **charisma** — psycho pool and psycho potency, effect chance, guile.
- **intelligence** — magic pool and magic potency, knowledge (inspect).

All values are integer-only, and every stat is clamped to 1..99.
Combat values (speed, damage, accuracy, effect chance) use **effective**
stats (base + equipment + active effects).  The three pool maxima use
**permanent** stats (base + equipment only): a temporary buff must not
move a pool maximum and strand current points.  The formulas keep the
Python ratios; the `+` constants are round-half-up for positive values.
Limbo `/` truncates toward zero; nothing here is negative.

```
health  = max(1, (PHY*WIL + 5) / 10)          # Python: round((PHY/5)*(WIL/2))
        + (level - 1)*PHY/10                  # a hero's; a monster's level gives none
magic   = max(1, (WIL*INT + 6) / 12)          # Python: calculater_magic, renamed
psycho  = max(1, (WIL*CHA + 4) / 8)           # Python: calculate_psycho
speed   = 5*AGI + CHA                         # agility first, psycho a little
guile   = clamp(CHA + INT/10, 0, 100)         # 0..100 percent
knowledge(stat_max) = clamp(INT*100 / stat_max, 0, 100)
```

Notes on the port:

- `speed` is not the Python expression, which willpower ruled.  It is
  dexterous movement with a little fast thinking: agility, and a fifth as
  much of charisma, the stat psycho runs on.  The wayfarer is the fastest
  calling.
- `guile` is the Python expression scaled ×10.  The Python result
  (`CHA/10 + INT/100`, then divided by 100 and multiplied by 100) could
  never exceed 10 on a 0–100 stat range, so it was unusable as a
  percentage.  The rescale is accepted; the 10:1 charisma-to-intelligence
  weighting is kept.
- `knowledge` keeps its `stat_max` parameter.  In game the caller passes
  40, the stat cap; the implementation clamps `stat_max` to at least 1
  so a zero cannot divide.
- `calculater_magic` is gone; the function is `Rules.magicmax`.  A test
  asserts the new name exists and the old one is not referenced.
- Rounding is explicit half-up.  Python's `round()` is banker's
  rounding, so a boundary value can differ by one from the old code;
  the tests pin the port's values.

`health`, `magic` and `psycho` above are pool maxima and use permanent
stats.  `speed`, `guile` and `knowledge` use effective stats, so buffs
and debuffs show in turn order, flee and inspection.

Derived values are recomputed on demand.  They are never stored as
independent mutable values except for **current** health, magic and
psycho, which are resources.

### 2.3 Stat modifiers, the decorator port

`src/Stats/stat_decorator.py` mutated an entity's stats inside a
wrapper and restored them in a `finally`.  The port keeps the behavior
and removes the monkey-patching:

- Base stats are immutable during play.
- Equipment and active effects are modifier lists.
- `Rules.effective_stat(c, stat)` sums base + equipment + effects,
  clamps to 1..99, and returns the value.  `Rules.permanent_stat(c,
  stat)` sums base + equipment only; pool maxima use it.
- Temporary boosts have a duration in the owner's turns and expire at
  the end of that owner's turn.  The same effect id refreshes its
  duration instead of stacking.  Guard is a battle flag with the same
  start-of-next-turn lifetime, not a stat effect.
- There is no state to restore, so a boost cannot leak after an action
  or an error path.

`modify_damage_based_on_stat`'s bug (it returned `nil` when the call
had no `damage` keyword) becomes a total function:
`Rules.attackdamage(actor, target, ability, rng)` always returns an
int.  With `scale=0` it returns the ability's base power, never nothing.
A regression test covers scale 0, scale 50 and a missing optional
field.

### 2.4 Progression

- XP is awarded per enemy; every living party member gets the full
  amount, downed members get half (rounded up).
- XP resets on level-up.  The threshold for the current level is
  `xp_to_next(level) = 20 * level * level` (level 1→20, 2→80,
  3→180, …).  Level cap 100.
- A level grants **2 stat points**.  The player allocates them on the
  level-up screen; training cannot raise a stat past 99,
  and gear and effects not past 150.
- Level-up raises max health/magic/psycho by the computed increase and
  raises current pools by the same amount (it is not a full heal).
- Abilities are not learned by level.  An ability is usable when its
  `requires=stat:value` threshold is met (or it is the calling's innate
  ability).  Locked abilities are visible on the party sheet with the
  requirement, which is how builds are planned.
- `arm=` names the kind of weapon a skill is struck with.  It can be used
  only with one in hand and reaches only as far as the front row; the
  weapon's power is added to its own, and `scale` is taken from physical
  as well as from `stat`.  Each caster has two such lines, opened by
  physical: the arcwright's with a blade, the cantor's with a bell-mace,
  whose swing may frighten, and the mender's with a censer.  Each
  censer found or bought rolls what is in its smoke: a burn, a poison and
  magic back, each on an even chance, so one in eight has none.  An act
  that hits with one that gives magic gives back 6% of the mender's whole.
- Skills come in lines.  `prior=` names the skill one is a stronger form
  of; menus and the party sheet show only the best form known, and the
  sheet and level-up screen name the next.  On the stage each form keeps
  the effect of the one before, larger, and adds to it; every skill has an
  effect of its own (Online_Resume `spell-vfx.js`, shapes sculpted by
  `scripts/build_effects.py`).  Each calling has a first path to 97-99
  of its own stat and a second, on another stat, that is a different part
  to play: warden willpower and wayfarer charisma mend and raise,
  arcwright willpower wards, cantor willpower sings mending hymns, mender
  intelligence burns.
- A physical skill of `target=all-enemies` strikes everyone its weapon
  can reach: the front row, or all with a bow.
- Skills meet.  When a hero uses a skill that fits one another hero has used
  since a foe last acted, the two (or three) become one more blow on top of
  their own: `data/combos.tab`, by line, so any rank of a skill will do and a
  higher one makes the whole stronger.  A foe's turn between them parts them;
  a stunned foe has no turn.  The order bar shows when it can be done, and
  the skill list names in gold what a skill would set off.  A combination
  uses up the skills that made it.  After Phantasy Star IV's, but decided
  turn by turn; the names are this world's.
- Backlash takes, at each act of the one it is on, 10% of its whole health
  x (1 + 0.01 x (its level - the caster's)), kept between 10% and 60%.
- Boomerangs hit every foe in the target's row.  They crit often (25 in a
  hundred over the thrower's own chance) but small (x1.25, where others do
  x1.5 or x1.75), and each foe takes a share of the blow.  The light one is
  the wayfarer's, 135% where two knives together do 155%, and may be thrown
  at either row; the heavy one is the warden's, 85%, and the front row stops
  it.  Better than blades against a row, worse against a lone boss.
- Gold is kept.  It is score/treasure now and the currency for later
  shops; v1 has no shop, so gold is displayed and saved but not spent.

### 2.5 Abilities and items

An **ability** has:

- `class` — `physical`, `magic` or `psycho`.
- `stat` — the scaling stat (normally physical for physical, intelligence
  for magic, charisma for psycho; data may vary it).
- `power` and `scale` — damage is `power + effective(stat)*scale/100`.
- `cost` — magic or psycho points; physical abilities normally cost 0.
- `accuracy` — base hit chance before stat differences.
- `target` — `one`, `all-enemies`, `self`, `ally`, `all-allies`.
- `effect` — an optional effect id from `data/effects.tab`.
- `requires` — optional `stat:value` pairs.  These gate party members
  only; enemies use their listed abilities without the check.
- `text` — inspect text.

Items (`data/items.tab`) are data-driven like `BaseItem`:

- `slot` — `weapon`, `armor`, `helm`, `gloves`, `boots`, `charm`, `ring`,
  `amulet` or empty for consumables/key items.
- Weapons carry `power`, `scale` and `stat` for the basic attack.
- Armour carries `defense`, taken from physical blows, at most half of one.
- Each worn slot has three types and each calling three or four kinds
  of weapon.  A type is a ladder of three bases, plain, better and best
  (`tier=1..3`), each with its own name; types of one tier are worth the
  same.  Rarity and affixes come on top of the base.
- `requires=stat:N` — the trained stat (gear bonuses do not count) a
  member needs to equip it.  Weapons ask 40 and 60, worn gear 36 and 54,
  willpower gear other than charms 32 and 48.
- Any item may carry `physical=`, `agility=`, `willpower=`,
  `charisma=` or `intelligence=` bonuses; they add to effective stats.
- `stackable=1` items share one inventory entry with a count (max 99).
- `use=heal:N`, `restore-magic:N`, `restore-psycho:N`, `revive`,
  `cleanse`, or `bomb:N`.  Heals cap at the maximum and can target a
  living ally; `revive` raises a downed ally at `max(1, maxhp/4)`, and
  `revive:N` at N% of it (waking salt in town, dawn cordial at the camps
  from depth 3);
  `cleanse` removes negative effects.  A bomb deals N fixed damage to
  one enemy after magic defence, with no accuracy roll or scaling.
- Any numeric field may be `random:[min,max]` on a non-stackable item,
  rolled once when the instance is created, using the run RNG.
  Stackables keep fixed values so a stack can share one record.

The shared party bag holds all items; equipment is per member.  A
member may equip one item in each of the eight slots.  Equipping
swaps the old item back into the bag.  An unarmed basic attack uses
`power=1, scale=40, stat=physical`.  Because equipment changes pool
maxima, equipping or unequipping clamps current health, magic and
psycho to the new maximum; loading a save applies the same clamp.

### 2.6 Battle

#### Turn order

At the start of each round:

```
initiative = effective_speed                      # stats alone, no dice
# round one: the fastest hero moves first, unless a foe is over 1.5x as fast
# an enemy's flat MIGHT (Battle.grown) does not count towards it
sort descending; ties: party before enemy, then lower slot first
```

Only living combatants are in the order.  The order is recomputed
every round and shown in the UI.  Guard lasts from the moment it is
chosen until the start of that combatant's next turn; effects tick at
the start of the owner's turn and durations decrement at its end.

#### Actions

Every party turn offers exactly these six commands:

| Command | Effect | Uses |
|---|---|---|
| Attack | Basic weapon attack (fists if none) | PHY, AGI |
| Magic | Any known magic ability affordable from the magic pool | INT, WIL |
| Psycho | Any known psycho ability affordable from the psycho pool | CHA, WIL |
| Item | Use a consumable on an ally or enemy; consumes one | — |
| Guard | +PHY/3 defence until next turn; regain 10% (min 1) of magic and psycho | PHY |
| Flee | Party-wide escape attempt; failure costs the turn | AGI, guile |

Enemies use the same action vocabulary through their AI; they do not
have items or flee (a boss blocks flee).

#### Hit and damage

```
accuracy = ability.accuracy (default 90)
  physical: + AGI/2 - target.AGI/2
  magic:    + INT/2 - target.WIL/2
  psycho:   + CHA/2 - target.WIL/2
clamp 20..98; hit if rng.range(100) < accuracy

a foe's physical act against a hero (Battle.hitchance):
  edge     = AGI - (foe.AGI - MIGHT)        # halved if the foe has the better of it
  accuracy = ability.accuracy - edge, clamped 40..98
```

So a hero dodges by agility a point for a point, up to 60 in a hundred: a
foe's MIGHT makes it hit hard and stand long, not hit surely.

Heals and self/ally buffs do not roll to hit.

```
power   = ability.power + effective(stat) * ability.scale / 100
defence = target.PHY/4                  (physical)
        | target.WIL/4                  (magic)
        | (target.WIL + target.CHA)/8   (psycho)
        + target.PHY/3 if guarding
raw     = max(1, power - defence)
raw    -= min(worn defense, raw/2)      (physical)
damage  = max(1, raw * (90 + rng.range(21)) / 100)     # 90..110%
```

No floating point is used in resolution.  An area ability
(`target=all-enemies` or `all-allies`) rolls accuracy and damage once
per target; it does not roll once for the group.  Every stat has an
observable job: PHY in health/damage/defence, AGI in order/accuracy,
WIL in pools/defence/resistance, CHA in psycho pools/potency/effect
chance, INT in magic pools/potency/knowledge.

#### Effects

`data/effects.tab` defines a closed vocabulary:

- `kind=stat` — add `delta` to `stat` for `turns`.
- `kind=dot` — deal `magnitude` damage at the start of the owner's
  turn, ignoring defence and the damage variance roll.
- `kind=skip` — the owner loses its next turn (for `turns` turns).
- `kind=ward` — reduce incoming damage by `magnitude` percent for
  `turns` of its owner's turns, not counting the one it is cast in.

Application chance is `clamp(effect.chance + caster_stat/2 -
target.WIL/2, 5, 95)`, where `caster_stat` is the ability's scaling
stat.  An effect on one's own side always takes.  The effect is rolled only after a damaging ability hits; a miss
applies nothing.  Same-id effects refresh duration; they do not stack.  A downed
combatant's effects are cleared.  DOT damage can down its owner.  All
effects end when the battle ends; they are not saved.

#### Enemy AI

Enemy records name an AI profile and a targeting rule:

| `ai` | Behavior |
|---|---|
| `brute` | 80% basic attack, 20% affordable ability; random target |
| `caster` | 60% affordable ability, 30% attack, 10% guard; weakest target |
| `skirmisher` | 50% attack, 30% ability, 20% guard; weakest target |
| `guardian` | guard when below 50% HP (30%), else attack/ability; strongest target |

`target=weakest|strongest|random` overrides the default of the profile.
Weakest and strongest compare current HP; random picks with the RNG.
An AI that uses a heal or ally buff picks the lowest-HP living ally
instead; a self-only ability targets the caster.  The AI is
deterministic given the RNG and the state.  Enemies may have
`boss=1`, which forces the encounter's flee flag to 0.

#### Flee

```
chance = 40 + avg(living party speed) - avg(living enemy speed)
            + avg(living party guile)/2
clamp 10..90
```

One attempt per acting member's turn; success ends the battle with
`result=fled` and no loot or XP.  Boss encounters always have
`flee=0`; a fixed encounter (`!`) may set `flee=0` in its encounter
record, otherwise it can be fled.

#### Victory, defeat

- All enemies down: victory.  Grant XP, gold and each enemy's loot
  rolls; downed party members stay down; return to the map at the
  same position.  Level-ups are resolved before play resumes.
- All party members down: a game over.  It offers CONTINUE (the last
  save, if there is one) and TITLE.  The failed battle is not saved.

### 2.7 Enemies

An enemy record has the five stats, an optional health override (or
derived health), an ability list, an AI profile, a targeting rule,
loot, XP, gold, a boss flag, and inspect text.  Enemy magic and psycho
pools are derived from its stats for ability costs; enemies have no
inventory.

Encounter groups come from the floor's encounter table: 1–4 enemies,
weighted.  A fixed battle names an encounter group; the floor boss
names an enemy or an encounter group (a group of one is the normal
case).

A hero's heal restores a share of the target's maximum health:
`n = power + stat*scale% + 15% of the supporting stat`, and the share is
two thirds of `n` percent, or one third when it reaches everyone; never
less than `n` itself.  The supporting stat is charisma, psycho's own, or
willpower for a heal of charisma.  In battle it is critical, for half as
much again, `3% + 35% of the heal's stat + 15% of the supporting stat`
of the time, 8% more for a mender and never past half.

Enemies have a level: a floor `d` deep breeds levels `2(d-1)` to
`2d` (1 or 2 on the first), each monster's its own and a boss's the
middle one, whatever the party's; levels gained past a floor make it
easier, and floors are sized by their depth alone.  `Battle.grown` makes
one of its level from `enemies.tab`, hardier when it stands with fewer others.  Its constants
are set by simulated fights so that a full-health party of four in gear
of its level wins about 60% of fights by plain attacks alone, and more
at the start (90% at level 1, 74% at level 3); skills are what wins the
rest.  A floor's named holder takes the place of one of
the pack, or stands beside a lone one.

Enemies stand in two rows.  `rank=back` in `enemies.tab` puts one in
the back row; three or four enemies of equal rank split, the last of
them behind.  Physical attacks and arts reach only the front row while
anyone in it stands; magic, psycho, bombs and bows reach both.

### 2.8 Floors and exploration

A floor is a rectangular grid with walls, floor, doors, chests, fixed
battles, stairs and a boss.  The party occupies one cell and one
facing (north, east, south or west).  Movement is stepped, as in the
Phantasy Star dungeons: **forward** and **back** move one cell without
changing facing, and **turn left**/**turn right** rotate 90 degrees in
place.  There is no diagonal movement and no pathfinding; the on-screen
direction pad drives all four commands.  Strafing is not in v1.

Map characters (data, validated at load):

| Char | Meaning |
|---|---|
| `#` | wall |
| `.` | floor |
| `+` | door: shut until the party walks at it, then open for good |
| `=` | iron gate: seen through, shut until the floor's wheel is turned |
| `J` | chain wheel: walk on to raise the floor's gates, once |
| `M` | gallery keeper: walk on to fight a strong one of the floor's own, once |
| `Q` | a maze's hoard: walk on to open once, always epic |
| `h` `g` `v` | a quest's beast, lost thing, lost person: put there when the quest is taken at the board |
| `Z` | spinner (maze): looks like floor; turns the party about each time |
| `,` | darkness (maze): walkable, but nothing is mapped from it |
| `1`-`4` | one-way door (maze): lets a party facing north, east, south, west through, and shuts |
| `>` | stairs down (next floor) |
| `E` | entrance / start cell |
| `H` | town gate (trail only; stepping on it opens the town) |
| `S` | shop counter (town only; opens the shop overlay) |
| `R` | inn (town only; rest for 8 gold) |
| `G` | town gate out (town only; set out on the trail) |
| `X` | way out: stepping on it generates the return forest maze |
| `T` | chest: walk on to open once |
| `C` | loot cache: walk on to generate a rarity item once |
| `!` | fixed battle: walk on to fight once |
| `B` | boss: battle starts on entry; floor boss |
| `~` | blocked water (visual variety, not walkable) |

Rules:

- Moving into a wall, water or out of bounds does nothing.  A blocked
  step is a no-op: it does not advance `steps`, does not roll an
  encounter and does not redraw the RNG.
- Forward and back increment `steps`; after `calm` steps since the
  last encounter, a step rolls for a random encounter.  The chance
  climbs a logistic curve from near nothing to four times `rate`
  percent, so the mean wait is that of a flat `rate` percent roll
  without its very short and very long waits; a `rate` of 100 always
  meets.  This avoids encounter chains and is deterministic from
  the RNG state.  Turning is free: it advances no step counter and
  rolls no encounter, so a player can always face the room before
  deciding to move.
- The destination cell's feature fires whichever command entered it,
  forward or back.  Turning on a feature tile does not re-fire it.
- `>` asks for confirmation before changing floors.  Stairs are
  descend-only in v1; there is no up-stairs cell and no backtracking.
  The previous floor's state is still kept in the save for a later
  version.
- Chests and fixed battles are one-shot; their indices are stored in
  the floor state.  A floor has one fixed group, used by all `!` tiles.
- `B` starts the boss battle immediately.  Victory on the final floor
  ends the run; no stairs are required there.
- `X` is an exit back to town.  Stepping on it generates the hard
  return maze and saves; it is not a victory and does not set
  `complete`.
- `S`, `R` and `G` are town cells.  `S` opens the shop overlay, `R`
  rests the party for 8 gold, and `G` sets out on a fresh outbound
  trail.  The town has no monsters: an encounter there opens an NPC
  rumour dialog instead of a battle.
- Fog: `seen` cells are remembered and drawn dim; cells within radius 3
  of the party are drawn bright.  v1 uses radius, not line of sight.
  The first-person view draws only the corridor ahead (view distance
  6); the automap is the player's memory of `seen`, not a live x-ray.
- Descending auto-saves.

First-person view:

- A grid raycaster draws one vertical wall strip per three screen
  columns from the party's eye at cell centre, eye height 0.5, with a
  66-degree horizontal field of view.  Walls and water are flat-shaded;
  distance darkens the colour toward the floor colour (depth fog).
  Floor and ceiling are depth-banded tiles with perspective grid lines.
- Chests, stairs, fixed-battle guardians, the boss and the entrance NPC
  are billboards placed at the cell centre and scaled by distance.
  A door (`+`) is drawn as a lit inset on the wall plane it occupies.
  Wall faces expose their side to the light: north/south faces use one
  shade, east/west another, so corners read at a glance.
- The automap is a small overlay in the corner of the viewport (or in
  the side panel in landscape).  It shows `seen` cells, the party
  arrow and any opened chests and cleared battles.  It never shows
  unseen cells.
- The viewport is laid out from the actual window; there is no device
  profile.  In landscape the panel takes 322 on the right and the view all
  the rest; in portrait the view takes the top 2/3 and the panel the
  bottom 1/3.

The three v1 floors are *The upper stair*, *The cistern* and *The ash
vault* (a boss floor).  Floor data is in `data/floors.tab`.

### 2.9 Saving and run lifecycle

- A run is: seed, RNG state, party, bag, gold, floor states, current
  floor, position and facing, the step counter and the encounter
  cooldown, playtime.
- Auto-save on floor entry and after a battle ends in victory or
  flight.  Saving after the battle prevents rerolling its rolls.
  Defeat does not save; it reloads the last save.  Manual save from
  the menu while exploring.
- Two save slots are used as the two generations of one save.  A save
  is written to the inactive slot, closed, then `save.cur` is written
  with the slot number.  Loading reads `save.cur`; if that slot is
  missing, unparsable or fails validation, the other slot is tried.
  This avoids `rename`, which Inferno does not expose.
- Save path defaults to `/n/private/vaultfall/` and is overridable with
  `-save`.  Tests use `/tmp`.  Whether the Wada per-app run directory
  is durable across launches is an open question (§11).
- A save carries a schema version.  Unknown newer versions are refused
  with a message; older versions are migrated in code with a test per
  version.
- Quitting in battle discards the battle; the last save is reloaded.
  This is deliberate: it keeps the save format small and makes the RNG
  policy simple.

### 2.10 Town and the outside path

The expedition loop is **town -> outside trail -> vault -> outside
trail -> town**.

- **The town is a static dungeon.**  Threshold is a fixed 13x7 stone
  floor drawn by the same first-person raycaster as the vault, not a
  menu and not a separate map mode.  It has one entrance (`E`), a shop
  counter (`S`), an inn (`R`) and a gate out (`G`).  Its encounter rate
  is low and its monsters are townsfolk: stepping into a town encounter
  opens the NPC rumour dialog (the `threshold-keeper` or the generic
  road stranger) instead of starting a battle.
- **The shop** is the old-school overlay: a procedural town illustration,
  item icons, rarity colours and a priced list.  It stocks every item
  with a price.  Buy at `price`, sell at `price/2` (minimum 1).  Gold
  and bag are the run's.  Leave pops the overlay and puts the player
  back on the town floor.
- **The inn** restores HP, MP and PP for 8 gold.  It refuses when the
  party cannot pay.
- **The gate** (`G` on the town floor, or Set out in the shop overlay)
  starts an expedition: a fresh outbound trail, reset HP/MP/PP, floors,
  steps and completion, with the party, bag and gold kept.
- **Outbound** is a short, safe 9x5 bend from the town gate to the
  vault gate; it has no encounters and no chest.  **Return** is the
  hard 21x15 forest maze, with encounters and a loot chest.  The
  player reaches it through an `X` exit in the vault or by beating the
  boss.  This keeps the approach easy and the escape dangerous.
- **The trail** is a generated outdoor floor (`trail`, depth 0) drawn
  in the Sword of Vermilion travel style: a first-person dirt road under
  a blue sky, distant mountains, tree lines whose canopies leave sky
  visible, and a daylight ambient.  It is a **maze** like the vault:
  forks, dead ends and a winding route to the far gate.  It rolls its own encounters on the
  way in, plus a salve chest in a small alcove behind the gate.  `E` is
  the trail entrance and `H` is the town gate one step west of it; the
  far end is `>` on the outbound trail.
- `Trail.generate(seed, 21, 15, mode)` builds a **DFS maze** from the run
  RNG, with forks and dead ends like a dungeon, then carves the town
  gate (`H`), entrance (`E`), chest alcove (`T`) and vault gate (`>`).
  A new expedition gets a fresh seed; the same seed and action script
  produce the same maze.
- Stepping on `H` returns to town: the app saves the run and enters the
  static town floor, keeping the party, bag and gold.
- **The waystone** item (`use=recall`, stackable, price 60) returns to
  town immediately, consuming one stone.  Each new expedition carries
  one waystone; more can be bought.  It is not offered in the battle
  item list.
- **After the boss** the app generates a return trail (`trail-return`,
  no stairs), puts the party at the far end and saves.  Walking back to
  `H` enters town with the loot; recall works too.  The town marks the
  expedition complete until Set out resets it.
- The **Bellringer-only recall chant** is the character route: a
  psycho ability (`scope=explore`, `owner=Bellringer`) costing 15 PP.
  The Explore panel has a RECALL button; a bellringer with enough
  psycho returns the party to town.  The waystone remains the route
  for any character.

---

## 3. Module layout

```
module/                 interfaces (public types only)
  rng.m                 deterministic RNG
  vtab.m                libtab-shaped table reader/writer
  rules.m               stats, derived values, effects, items, damage, XP
  data.m                parse and validate the game tables
  battle.m              encounters, turn order, actions, AI, events
  explore.m             floor model, facing, movement, encounters, chests
  material.m            procedural patterns, height field, derived normal
  room.m                room decor: torches, beams, dust, room seed
  trail.m               generated outside path, town gate, vault end
  loot.m                rarity/affix loot generator
  creature.m            procedural battle silhouettes and idle motion
  save.m                run <-> libtab snapshot
  draw9.m               draw batch encoder, font, image upload/blit
  input.m               wm9 line protocol -> logical input events
  view.m                first-person raycast, materials, lights, automap
  ui.m                  screens, layout and drawing (draw9 only)

appl/lib/               implementations
  rng.b vtab.b rules.b data.b battle.b explore.b material.b room.b
  creature.b trail.b loot.b save.b draw9.b input.b view.b ui.b

appl/cmd/
  vaultfall.b           main program, flags, run loop, animation ticker

data/                   game tables (checked in)
  callings.tab
  abilities.tab
  items.tab
  effects.tab
  enemies.tab
  floors.tab            grid + material, light, fog and room seed
  names.tab
  encounters.tab        fixed groups referenced by floors
  materials.tab         stone, wood, metal, water, lava, tree, dirt
  affixes.tab           loot prefixes and suffixes
  rarities.tab          loot rarity weights, affix counts and colours

t/                      limbtest programs
  rng_test.b vtab_test.b rules_test.b data_test.b battle_test.b
  explore_test.b material_test.b room_test.b view_test.b creature_test.b
  trail_test.b loot_test.b
  save_test.b input_test.b ui_test.b
  golden/               golden event logs and, later, drawrec stills

build/                  gitignored: copied emu root + .dis outputs
```

Module paths are under `/dis/lib/vault/` and `/dis/vault/vaultfall.dis`
so the game does not squat on generic `/dis/lib` names.

### Dependency direction

```
vtab ─┐
rng  ─┴─> rules ──> data ──> battle
                     │          │
                     ├─> explore┘
                     ├─> material
                     └─> room
rules ──> save
draw9 ──> view ──> ui <── input
everything ──> vaultfall (main)
```

- `rules`, `battle`, `explore`, `material` and `room` include neither
  `draw.m` nor `sys.m` for their value paths; they are pure functions
  over values and a `Rng` handle.  `material` samples a height field
  and derives a normal; `room` emits torches, beams and dust from the
  grid and a seed; `view` owns projection, lighting and drawing.
- `data` and `save` may include `sys.m` for file I/O, but the parsing
  and serializing entry points take strings and are directly testable.
- `ui` may include `draw9`, `input`, `rules`, `battle`, `explore`,
  `data`, `material`, `room` and `view`.  It renders state and returns
  an intent (move, turn, attack, target, save); `main` applies the
  intent through the engine.  UI state is its own screen stack and
  never written into the save by the UI module.
- `draw9` and `input` are the only modules that know the device
  contract.

### Interface sketches

`rng.m`:

```
Rng: module {
    State: adt { s: big };
    new:     fn(seed: big): ref State;
    nextu:   fn(r: ref State): int;        # 0 .. 2^31-1
    range:   fn(r: ref State, n: int): int; # 0 .. n-1, n > 0
    roll:    fn(r: ref State, lo, hi: int): int;
    save:    fn(r: ref State): string;      # decimal, fits big
    restore: fn(s: string): ref State;
};
```

`rules.m` exposes `Stats`, `Derived`, `Modifier`, `Effect`, `Item`,
`Ability`, `Character`, `Inventory` and the functions `effective`,
`derived`, `attackdamage`, `attackaccuracy`, `applyeffect`,
`tickeffects`, `xptonext`, `levelup`.  `battle.m` exposes `Combatant`,
`Action`, `Event` and `State`, with `start`, `current`, `act`,
`enemyact`, `result`.

`ui.m` is a state machine over screens (`Title`, `Create`, `Explore`,
`Party`, `Bag`, `Battle`, `LevelUp`, `Menu`, `GameOver`, `Victory`) and
returns "engine command" values to main.  Layout is a separate
function from drawing so it can be checked headlessly.

---

## 4. Data files

### 4.1 Format

The tables use the libtab shape used by the Wada registry and the
caldev files:

- `schema=<name>`, then indented `col=<column>` lines, then a blank
  line.
- A record starts at an unindented line; its remaining fields are
  tab-indented.  Blank lines between records are optional and ignored.
- `key=value`; the low-level reader keeps the first duplicate key, and
  the game loader rejects a record with duplicate keys instead of
  guessing.
- Comments start with `#` at column 0; `# end` terminates the file.
- A quoted value (`key="..."`) is unescaped with the standard libtab
  entities (`&amp; &quot; &lt; &gt; &#10; &#13; &#9;`).  The `text`
  field is always treated as quoted text.  The writer quotes any value
  that contains one of those characters (or a leading/trailing space)
  and always quotes `text`; otherwise `map=` and `seen=` values would
  lose their escaped newlines on a load-save round trip.
- Files end with a newline.  Plan 9 cares.
- Numeric fields are decimal integers; `random:[min,max]` is accepted
  wherever a number is accepted and rolled once with the run RNG.
- Lists are space-separated ids (`abilities=claw bite`,
  `loot=salve:20 ash-tonic:5`).  A `stat:value` pair list is
  comma-separated (`requires=physical:16,intelligence:10`).

Our `vtab` module implements this subset; it is not a dependency on
the paused hellatablet tree.  The examples below are excerpts, not the
whole shipped set; every reference in the shipped `data/` tree must
resolve, and §4.10 is the gate.

### 4.2 `callings.tab`

```
schema=calling
	col=id
	col=name
	col=physical
	col=agility
	col=willpower
	col=charisma
	col=intelligence
	col=ability
	col=kit
	col=text

id=warden
	name=Warden
	physical=26
	agility=16
	willpower=20
	charisma=14
	intelligence=14
	ability=cleave
	kit=iron-sword scale-coat pot-helm riveted-mitts hobnail-boots salve
	text="Holds the line.  The highest health and the best guard."

id=bellringer
	name=Bellringer
	physical=14
	agility=18
	willpower=20
	charisma=28
	intelligence=14
	ability=dread-note
	kit=cracked-bell salve
	text="Fights with presence and dread; the deepest psycho pool."

# end
```

### 4.3 `abilities.tab`

```
schema=ability
	col=id
	col=name
	col=class
	col=stat
	col=power
	col=scale
	col=cost
	col=accuracy
	col=target
	col=effect
	col=requires
	col=owner
	col=scope
	col=text

id=ash-ward
	name=Ash ward
	class=magic
	stat=willpower
	power=0
	scale=0
	cost=4
	accuracy=100
	target=ally
	effect=warded
	requires=willpower:16
	text="A dull film of ash turns aside a blow."

id=ember-lance
	name=Ember lance
	class=magic
	stat=intelligence
	power=8
	scale=80
	cost=6
	accuracy=92
	target=one
	effect=sear
	requires=intelligence:18
	text="A line of heat.  May leave the target searing."

id=dread-note
	name=Dread note
	class=psycho
	stat=charisma
	power=6
	scale=70
	cost=7
	accuracy=90
	target=one
	effect=fear
	requires=charisma:18
	text="A note below hearing.  May break the target's nerve."

id=bite
	name=Bite
	class=physical
	stat=physical
	power=3
	scale=40
	cost=0
	accuracy=90
	target=one
	effect=
	requires=
	text="Teeth, quickly."

id=cleave
	name=Cleave
	class=physical
	stat=physical
	power=7
	scale=60
	cost=0
	accuracy=88
	target=one
	effect=
	requires=physical:20
	text="A heavy, committed cut."

# end
```

`cleave` is the Warden's innate ability and `dread-note` the
Bellringer's.  Guard is a battle flag, not an ability; `warded` is a
separate ward effect used by `ash-ward`.

### 4.4 `items.tab`

```
schema=item
	col=id
	col=name
	col=slot
	col=power
	col=scale
	col=stat
	col=defense
	col=use
	col=stackable
	col=price
	col=text

id=iron-shard
	name=Iron shard
	slot=weapon
	power=5
	scale=50
	stat=physical
	stackable=0
	price=12
	text="A chipped blade, still straight enough."

id=ash-tonic
	name=Ash tonic
	slot=
	use=restore-psycho:12
	stackable=1
	price=18
	text="Bitter.  Restores the psycho pool."

id=salve
	name=Salve
	slot=
	use=heal:18
	stackable=1
	price=10
	text="A sharp-smelling paste.  Closes a wound."

id=cracked-bell
	name=Cracked bell
	slot=charm
	charisma=3
	stackable=0
	price=35
	text="It still rings, just not at the right pitch."

id=ward-plate
	name=Ward plate
	slot=armor
	defense=3
	willpower=2
	stackable=0
	price=40
	text="Layered plate with a warding mark."

# end
```

`waystone` adds `use=recall`: the bag path consumes one and returns the
special `recall` result, which opens the town.  It is stackable and
priced for the shop; the battle item list filters it out.

### 4.5 `effects.tab`

```
schema=effect
	col=id
	col=name
	col=kind
	col=stat
	col=delta
	col=magnitude
	col=turns
	col=chance
	col=text

id=sear
	name=Searing
	kind=dot
	stat=
	delta=0
	magnitude=3
	turns=3
	chance=35
	text="Takes damage at the start of each turn."

id=fear
	name=Fear
	kind=stat
	stat=physical
	delta=-4
	magnitude=0
	turns=3
	chance=40
	text="Physical power is reduced."

id=warded
	name=Warded
	kind=ward
	stat=
	delta=0
	magnitude=35
	turns=2
	chance=100
	text="Incoming damage is reduced by a third."

# end
```

### 4.6 `enemies.tab`

```
schema=enemy
	col=id
	col=name
	col=physical
	col=agility
	col=willpower
	col=charisma
	col=intelligence
	col=health
	col=abilities
	col=ai
	col=target
	col=loot
	col=xp
	col=gold
	col=boss
	col=text
	col=shape

id=grout-rat
	name=Grout rat
	physical=12
	agility=16
	willpower=8
	charisma=6
	intelligence=6
	health=random:[18,24]
	abilities=bite
	ai=skirmisher
	target=weakest
	loot=salve:20
	xp=8
	gold=random:[2,6]
	boss=0
	text="Small, wet and persistent."
	shape=beast

id=glowmoth
	name=Glowmoth
	physical=8
	agility=22
	willpower=12
	charisma=15
	intelligence=10
	health=random:[14,20]
	abilities=bite
	ai=skirmisher
	target=random
	loot=
	xp=10
	gold=random:[1,4]
	boss=0
	text="Its wings throw a pale light that makes the dark worse."
	shape=flyer

id=ash-warden
	name=The ash warden
	physical=30
	agility=18
	willpower=24
	charisma=20
	intelligence=16
	health=random:[160,190]
	abilities=cleave ember-lance dread-note
	ai=guardian
	target=strongest
	loot=ash-tonic:100 ward-plate:25
	xp=120
	gold=random:[40,60]
	boss=1
	text="It keeps the last door and counts the keys."
	shape=warden

# end
```

`owner` restricts an ability to one calling (matched by id or display
name); empty means any.  `scope` is `battle`, `explore` or `both`;
empty means battle.  The explore-only `recall-chant` is the Bellringer
return skill.  `shape` chooses a procedural battle silhouette: `beast`, `flyer`, `eel`, `pilgrim`, `sentinel` or `warden`.  The outdoor trail uses `briar-hound` (`beast`) and `carrion-crow` (`flyer`) as its own encounter set.  It is a few parameters, not a model; the battle renderer derives the shape and its idle motion from it.  `health=0` means "derive from stats".  A `random:[a,b]` field rolls
when a non-stackable instance is created: enemy health at encounter
start, an item at drop or grant, gold at victory.  Stackable items must
have fixed numbers; the loader rejects a random stackable.  `loot=`
chances are percentages and are rolled once per enemy at victory.

### 4.7 `floors.tab`

```
schema=floor
	col=id
	col=name
	col=depth
	col=width
	col=height
	col=rate
	col=calm
	col=encounters
	col=fixed
	col=chests
	col=boss
	col=map

id=upper-stair
	name=The upper stair
	depth=1
	width=11
	height=7
	rate=8
	calm=6
	encounters=grout-rat:60 glowmoth:40
	fixed=stair-ambush
	chests=50:salve
	boss=
	map="###########&#10;#E...#....#&#10;#.##.#.##.#&#10;#.#..#!.#.#&#10;#.#.##T.#.#&#10;#......>..#&#10;###########"

id=ash-vault
	name=The ash vault
	depth=3
	width=11
	height=7
	rate=0
	calm=99
	encounters=
	fixed=
	chests=
	boss=ash-warden
	map="###########&#10;#E..#.....#&#10;#.#.#.###.#&#10;#.#...#B#.#&#10;#.#####.#.#&#10;#.......#.#&#10;###########"

# end
```

`chests=` maps a cell index (`row*width+col`) to an item id; every `T`
has exactly one entry.  Validation rejects a map whose rows do not
match `width`, whose row count does not match `height`, or which lacks
`E`, or a non-final floor without `>`, or a final floor without `B`.

### 4.8 `encounters.tab` (fixed groups)

```
schema=encounter
	col=id
	col=name
	col=enemies
	col=flee
	col=text

id=stair-ambush
	name=Stair ambush
	enemies=grout-rat grout-rat glowmoth
	flee=1
	text="Three shapes come up the stair at once."

# end
```

A floor's fixed battle (`!`) uses the group id in its `fixed=` field
(the upper-stair example above uses `stair-ambush`).  `flee=1` means
the group can be fled; bosses are always `flee=0` regardless of any
field.

### 4.9 `names.tab`

```
schema=name
	col=id
	col=name
id=bram
	name=Bram
id=sennet
	name=Sennet
id=ily
	name=Ily
id=garrick
	name=Garrick
id=maud
	name=Maud
id=tov
	name=Tov
id=elsbeth
	name=Elsbeth
id=rook
	name=Rook
# end
```

### 4.10 `materials.tab`

A material is a pattern rule, not a texture.  The renderer samples a
height field from the pattern and derives a normal from its gradient;
the same numbers drive albedo, roughness, specular and wear.  No image
or mesh is stored.

```
schema=material
	col=id
	col=name
	col=pattern
	col=base
	col=light
	col=dark
	col=scale
	col=wear
	col=rough
	col=spec
	col=seed
	col=text

id=stone
	name=Cut stone
	pattern=brick
	base=6A6054FF
	light=9A8C78FF
	dark=2A2622FF
	scale=6
	wear=30
	rough=210
	spec=18
	seed=17
# end
```

- `pattern` is one of `brick`, `stone`, `plank`, `rivet`, `wave`,
  `lava`.  The pattern function is code; the row only chooses it and
  its parameters.
- `base`, `light` and `dark` are `RRGGBBAA`.  Mortar, seams and cracks
  use `dark`; raised faces use `light`; the body is `base`.
- `scale` is the number of pattern repetitions over one wall height,
  2..16.  `wear` is 0..100 and adds deterministic chips and stains.
  `rough` and `spec` are 0..255 and only affect the derived light
  response.
- `seed` makes the same material look the same on every run and lets
  two rooms use different stone.  It is presentation only; it is not
  the run RNG.
- `tree` and `dirt` are the trail materials: tree lines are the
  blocked outdoor wall material, and the road is sampled from `dirt`.
  The outdoor renderer draws sky, mountains, tree canopies and road
  bands rather than a ceiling.
- A missing `materials.tab` is an error once a floor references a
  material.  An unknown pattern, a bad colour, a duplicate id or a
  value out of range is refused at load.
- The height field is sampled in wall coordinates `u` (along the
  wall) and `v` (height), both 0..1023.  A normal is
  `(-dh/du, -dh/dv, 1)` normalised; the renderer uses it for the
  point-light response.  There is no authored normal map.

### 4.11 Room description

A room is the floor grid plus its material, light and effect
parameters.  The existing `floors.tab` record carries them at the end:

```
id=upper-stair
	name=The upper stair
	depth=1
	width=11
	height=7
	rate=8
	calm=6
	encounters=grout-rat:60 glowmoth:40
	fixed=stair-ambush
	chests=50:salve
	boss=
	material=stone
	lightcolor=FFB46AFF
	lightpower=170
	lightrange=5
	ambient=36
	fog=64
	roomseed=101
	map="..."
```

- `material` names a row in `materials.tab`.
- `lightcolor`, `lightpower` (0..255), `lightrange` (1..12 cells),
  `ambient` (0..255) and `fog` (0..255) set the room's lighting.  The
  room generator places torches on wall faces; they all use this
  colour and power.  `roomseed` varies torch placement, beam spacing
  and dust without touching the run RNG.
- Props are derived from the grid: chests (`T`), fixed battles (`!`),
  the boss (`B`), stairs (`>`), doors (`+`) and the entrance (`E`).
  The generator adds torches on wall faces, ceiling beams at
  deterministic intervals and dust motes.  There is no separate
  asset list to author.
- The three floors use different parameters to prove variation without
  assets: the upper stair is cut stone with a warm torch; the cistern
  is planks and water with a cold blue light; the ash vault is riveted
  metal and lava with a red light.

### 4.12 Loot tables

Three small tables drive procedural gear:

- `items.tab` rows with `tier=1..9` are loot bases: rust blade,
  iron sword, war axe, ash blade, leather jerkin, chain hauberk, ember
  charm, ward charm, dread charm.  Fixed consumables and the waystone
  have `tier=0`.
- `affixes.tab` rows are prefixes or suffixes with a stat, a base delta,
  a per-level scale and a weight (Vicious, Keen, Warding, Ember, Dread,
  "of the Warden", "of the Cistern", "of the Vault", ...).
- `rarities.tab` rows set weight, affix count, stat multiplier and the
  item-name colour: common, uncommon, rare, epic, legendary.

`Loot.gen` picks a rarity by weight, a base at or below the level, then
prefixes and suffixes.  The item's name is `prefix base suffix`, its
power/defence are scaled by rarity, and its price grows with level and
affix count.  Generated items are `Rules.Item` values appended to the
catalog and to `Save.Run.loot`; the bag stores their ids.  A save reload
re-adds them to the catalog.  Loot is not town stock; the shop skips
`generated` items.  Chest loot cells (`C`) and enemy victories produce
generated items; bosses force at least an epic.

### 4.13 `town.tab`

One record describes Threshold: `id`, `name`, the fixed `map`, the
encounter `rate` and `calm`, its `material`, light colour/power/range,
ambient, fog and `roomseed`.  The map must be rectangular, contain
exactly one `E`, `S`, `R` and `G`, and every one of those special cells
must be reachable from `E` through walkable cells.  The loader rejects a
missing or unreachable shop, inn or gate.

### 4.14 Loading and validation

`vaultfall -check -data <dir>` loads every table, validates it and
exits 0 or 1 with one error per line.  It checks:

- required columns exist; required fields are present and numeric;
  numbers are in range; ids are unique and non-empty.
- every ability, item, enemy, effect, encounter and floor cross
  reference resolves.
- every floor map is rectangular and legal (above), has exactly one
  `E`, has exactly one `>` on a non-final floor, has exactly one `B` on
  the final floor, every `T` has exactly one `chests=` entry and every
  entry points at a `T`, and every walkable special cell (`E`, `T`,
  `!`, `>`, `B`) is reachable from the entrance through walkable cells.
- the town map has exactly one `E`, `S`, `R` and `G`, and all four are
  connected.
- the final floor has a boss; non-final floors have stairs down.  `<`
  is not a legal v1 map character (stairs are descend-only).
- every calling's innate ability and kit resolve.
- every `random:[a,b]` has `0 <= a <= b`, and no stackable item uses
  one.
- every material pattern, colour, scale, wear, roughness and seed is
  legal; every floor material resolves; every floor light range,
  power, ambient and fog is in range.
- save data loads and round-trips (via `save_test`).

The player-facing app performs the same validation and refuses to
start with a short diagnostic rather than crashing mid-battle.

---

## 5. UI and input

### 5.1 The wm9 contract

The app is a live, own-engine app (`live=yes engine=own pause=auto`).
It uses only the per-app `/dev` served by wm9:

- `draw/new` — read `<id> image chan repl minx miny maxx maxy`; this
  gives the draw id and the window rectangle.
- `draw/<id>/data` — receive draw9 batches.
- `draw/<id>/ctl` — the rectangle after a resize.
- `mouse` — input.  The platform contract is the wm9 line protocol:
  `down x y`, `move x y`, `up x y`, `hold x y` and
  `key menu|home|back`.  A 250 ms press becomes `hold`.
- `label`, `winname`, `wctl` — title and visibility as the kit uses
  them.

The `input` module parses those lines into `Tap`, `Drag`, `Hold`,
`Key(menu|back|home)` events.  A tap is emitted on `up` only if no
`hold` and no `move` was seen for that press; a hold suppresses the
tap, and a move is reported as a drag and also suppresses the tap.
The parser is tolerant of the fixed 49-byte `m`/`r` record used by the
older appkit client; the `m` record is down/drag/up, and an `r` record
is reported as a screen-refresh request (width/height 0, so the caller
re-reads the draw ctl).  Which wm9dev encoding this stack sends is
still confirmed by a small probe at the start of the live UI step.

Coordinates are window-local.  `screen W H` and the resize record
trigger a re-layout; nothing is cached across a size change.

### 5.2 Drawing

The app writes draw9 batches through a small encoder in `draw9.b`
(no dependency on a C host library).  It supports rectangle fill,
line, text, image upload and image blit.  Text uses an **original
built-in 5x7 bitmap font** (ASCII core set, with a `?` fallback for
unsupported characters) at integer scales 1–3, uploaded as an atlas
and drawn with the `l`/`s` glyph operations.  This keeps the app
legible without the font service and identical on every device.  If
Wada's subfonts are available, a later loader can substitute them
without changing the screens.

The first-person view is filled by a grid raycaster in `view.b`:
one vertical strip per three output pixels, a DDA through the map from
the party's cell, wall height from the floor to the ceiling.  For each
strip the renderer has the wall cell and the hit coordinate `u`; it
splits the visible wall height into up to four bands (capped for the
frame budget), asks `material` for a height and a derived normal at each
band, and draws one shaded rectangle per band.  Adjacent strips with
the same colour and band are merged into one fill.  Mortar, plank seams
and rivets are darker bands; raised faces catch the light.  Near walls
use the full band count; walls under a few pixels high collapse to one
fill so the far distance stays cheap.  The strips are plain rectangles in a
far-to-near order, so the viewport is one batch of fills and needs no
polygons and no image uploads.

Lighting is a pure function over the room parameters.  Ambient light
comes from the floor record; each generated torch contributes a point
light with range and inverse falloff; the derived wall normal changes
the response by side and by pattern.  Distance fog mixes toward the
room's fog colour.  The same pass draws a procedural flame at each
visible torch (stacked rectangles with a fixed-seed flicker) and a
field of dust motes.  There are no textures, sprites, meshes or image
assets in the viewport.

Colours come from a built-in palette.  When `/n/tab/theme.colors`
exists it is read once and used for background, foreground and accent,
with a contrast check and the built-in palette as fallback.  No image
files are loaded.

Batches are damage-driven: input, a battle event, a tick with a pending
animation and resize mark the screen dirty; a dirty screen is drawn
once and flushed.  A ticker thread advances the animation clock at
about 10 frames per second while the app is running.  In Explore the
torch flicker and dust always animate, so a tick redraws the viewport;
other screens redraw only on input.  The ticker posts an event on a
channel and the main loop draws, so a batch is never interleaved.  If
the ticker cannot be started, the game runs with a static room rather
than failing.

Measured with the in-app benchmark (`vaultfall -bench`, host emu,
composition only, no device write): 30 frames at 1024x600 take about
209 ms (7.0 ms per frame, about 121 KB of draw9 batch per frame); at
600x1024 about 205 ms (6.8 ms per frame, about 128 KB).  The batch is
one screen of fills with merged material runs; there is one ray per
three output pixels and the material band count is capped at four.
These are desktop numbers; the goyave tablet remains the real frame
budget check.

### 5.3 Screens

| Screen | Contents | Controls |
|---|---|---|
| Title | New run, Continue, About | tap rows |
| Create | Four calling cards; party size 3 (default) or 4; name cycling | tap card to toggle, tap name to cycle, Begin |
| Explore | First-person viewport (dungeon or outdoor road), floor name, corner automap, party HUD (HP/MP/PP), D-pad, Party/Bag/Log/Recall/Menu buttons | tap D-pad (forward/back/turn); hold the viewport to inspect ahead or talk at the entrance; tap the automap's own cell to talk |
| Party | Level, XP, five stats, derived values, equipment, abilities (locked shown with requirement) | tap member tabs; back closes |
| Bag | Item list with counts, descriptions and rarity colours; equip/use | tap row; back closes |
| Level up | Two points to allocate across the five stats | tap +; Done |
| Battle | Procedural enemy silhouettes with HP, party row, order strip, command bar, log line | tap command → tap target; back cancels; hold enemy inspects |
| Menu | Save, Load, New run, Quit | tap row; confirm destructive choices |
| Town floor | Threshold: first-person stone streets, shop, inn and gate cells; townfolk rumour encounters | D-pad; walk onto S/R/G |
| Shop | Procedural town art, item icons, rarity colours, priced stock, buy/sell/rest, Set out, Leave | tap row, BUY/SELL/REST, Set out, Leave |
| Victory | Run summary; tap returns to the title | tap |
| Game over | Where the party fell and who was in it, to its own song | CONTINUE (the last save, if any); TITLE |

Layout responds to the window: landscape puts the first-person
viewport left and the panel right (automap, party strip, D-pad,
buttons); portrait puts the viewport above a bottom sheet, with the
automap as a small overlay in the viewport's top corner.  The battle
command bar is 6×1 in landscape and 2×3 in portrait.  All metrics derive
from `w`, `h` and the font scale; no 1024 or 600 is hard-coded.

### 5.4 Input mapping

| Context | Touch | Keys |
|---|---|---|
| Global | tap a control | `menu` = menu/pause, `back` = cancel or close |
| Explore | D-pad (forward/back/turn), hold viewport to inspect or talk, tap buttons | `menu` opens menu, `back` opens menu |
| Battle | tap command, then target; tap log to advance | `back` cancels target/command, `menu` shows the battle log |
| Party/Bag | tap rows, drag to scroll | `back` closes |
| Menus | tap rows | `back` closes, `menu` confirms nothing implicitly |
| Inspection | hold a map cell or enemy | none |

`home` is left to the shell; the app does not rely on receiving it.
There is no text entry, so names cycle from the names table.

### 5.5 UI verification

- Layout functions are pure and tested headlessly: every rectangle is
  inside the window, controls do not overlap, and every interactive
  control has a non-empty hit box at 1024x600, 600x1024 and a small
  desktop window.
- `input_test` feeds protocol lines and checks the logical events
  (tap vs hold, coordinates, back/menu).
- `view_test` calls the pure raycaster for known floors: the centre ray
  into an adjacent wall returns 0.5; an open corridor returns the far
  wall; the four facings are rotations of one another; side shading
  differs between north/south and east/west faces; the projected strip
  columns cover the viewport exactly once; a turn changes no step or
  encounter state; a back step reverses a forward step when nothing
  else changes.
- `material_test` parses the shipped table and inline fixtures: each
  pattern's height field is deterministic for a seed, mortar/seam/rivet
  positions are where the rules say, height and normal stay in range,
  derived normals flip with the slope, wear changes with the seed, and
  bad patterns/colours/ranges are rejected.
- `room_test` generates decor for known floors: torches land only on
  wall faces adjacent to floor, the same seed gives the same torches
  and dust, a different seed changes them, counts stay bounded, and
  every floor's room parameters resolve.
- `explore_test` adds facing: turn left/right cycles 0..3; forward and
  back use the facing delta; a blocked step leaves facing, position and
  step count unchanged; entering a feature by backing up still fires
  it; a turn onto a feature does not.
- `save_test` round-trips facing and decodes a version-1 save with
  facing defaulted to north.
- Once the app runs under wm9, **drawrec stills** capture the title,
  create, explore (four facings), battle-command, battle-resolve,
  party, bag and victory screens at both tablet sizes.  The stills are
  reviewed by eye and kept under `t/golden/` (or `build/stills/` until
  the layout settles).  Pixel-golden tests are not promised; the
  headless invariant tests are the regression gate, the stills are the
  design review.
- A device pass on the goyave tablet checks touch targets, hold
  behavior, portrait/landscape rotation and resume after pause.

### 5.6 WebGPU host

The browser demo runs the same 64-bit `.dis` modules in DisVM (WASM)
and presents their draw9 batches through the WebGPU compositor.  The
Limbo program is unchanged: it opens `/dev/draw/new`, writes batches to
`/dev/draw/<id>/data`, and blocks on `/dev/mouse`, all served as 9P
mounts.  The host has two rules that matter to the game:

- The 9P device server dispatches `Tread` requests concurrently.  A
  blocking `/dev/mouse` read must not starve draw-batch writes; the
  writes are serialised only at the reply stream.
- The draw9 `L` line wire format is `p0, p1, end0, end1, radius, src,
  sp`.  The encoder previously wrote `p0, p1, p0, p1`, which the host
  codec rejected once the explore view actually drew lines.
- The first-person view can be driven by the game.  In `-3d` mode the
  app writes `kind`, the floor map rows, the camera (grid position,
  eye height, yaw) and the light to `/dev/draw/<id>/scene`.  The host
  builds a WebGPU mesh from that grid and renders it behind the draw9
  overlay.  The draw9 batch clears the viewport with the `O`/Clear op
  and draws the header, panel and HUD on top; the title, create, shop
  and battle screens remain full-screen draw9 screens.

The WebGPU target keeps a CPU draw9 surface authoritative and replays
supported rectangles as textures; text, lines and unsupported ops fall
back to the CPU-composed frame.  A headless browser without a GPU
adapter uses the same path on the 2D canvas.

---

## 6. Determinism and the RNG

- One `Rng` per run.  State is a 32-bit unsigned value held in Limbo
  `big`, because a 32-bit `int` cannot hold the top half of the range.
  The intermediate product fits in `big`.
- Algorithm: the Numerical Recipes 32-bit LCG
  `s = (1664525*s + 1013904223) & 16rFFFFFFFF`, and `nextu` returns
  `int (s >> 1)` (0..2^31-1).  Constants and test vectors are in
  `rng_test.b`.  It is not cryptographic; it is stable and portable.
  The earlier 64-bit LCG was a design defect: a 64-bit state can
  exceed signed `big`, and the multiply overflows it.
- `range(n)` uses rejection sampling against the 31-bit output so the
  distribution is flat and the sequence is defined.  `roll(lo,hi)` is
  `lo + range(hi-lo+1)`.
- Draw order is fixed and documented at each call site: turn jitter,
  hit roll, damage variance, effect roll, loot, encounter roll.  Tests
  assert the sequence, not just the distribution.
- The seed is `-seed N` for tests and new runs started from the
  command line; otherwise it is taken once from the wall clock when a
  new run is created and then stored in the save.  Nothing else in the
  rules reads the clock.
- The RNG state is saved after every state-changing event (save,
  floor transition).  Loading resumes the exact sequence.
- No `Sys->millisec`, no global `rand`, no map iteration order, no
  floating point in game logic.

---

## 7. Save format

One libtab document per slot, with a `kind=` discriminator:

```
schema=vaultfall-save
	col=kind
	col=id

kind=meta
	version=3
	seed=7351
	rng=1234567890
	depth=2
	floor=cistern
	x=4
	y=6
	facing=1
	trailseed=0
	trailmode=0
	gold=37
	steps=112
	calmsteps=2
	playtime=1830
	complete=0

kind=pc
	id=0
	name=Sennet
	calling=wayfarer
	level=3
	xp=64
	physical=18
	agility=32
	willpower=17
	charisma=18
	intelligence=20
	hp=31
	magic=26
	psycho=34
	weapon=iron-shard
	armor=
	charm=

kind=inv
	id=salve
	count=2

kind=inv
	id=ash-tonic
	count=1

kind=floor
	id=upper-stair
	seen="#####&#10;#....&#10;....."
	opened=7 12
	cleared=3
	boss=0

# end
```

- `id` is the party slot (0..3), the item id, or the floor id.
- `facing` is 0 north, 1 east, 2 south, 3 west.  Version 2 adds it;
  a version-1 save has no key and decodes with facing 0 (north).
- `trailseed` and `trailmode` (0 outbound, 1 return) let a save on the
  generated outside path regenerate the same map.  Version 3 adds
  them; versions 1 and 2 default both to 0.
- `seen` is the remembered map, one character per cell, rows separated
  by `&#10;` (the example above is abbreviated).  It is stored per
  floor and allowed to be missing (then everything on that floor is
  unseen); it is not regenerated from the current floor.
- `steps` is the total step count; `calmsteps` is the steps since the
  last encounter and is restored with the RNG.
- `opened` and `cleared` are cell indices (row*width+col), sorted.
- Numbers that may exceed 31 bits (`seed`, `rng`, `playtime` in ms) are
  parsed and stored as decimal strings and handled with `big`.
- Loading validates the schema, version, every id, every party slot,
  every stat range and every floor reference.  A save that fails
  validation is never partially applied.

Two generations live in `save.0` and `save.1`; `save.cur` holds `0` or
`1` and is written last.  If `save.cur` is missing, both slots are
tried; if the named newest fails, the other is tried with a visible
warning.

---

## 8. Test plan

### 8.1 How tests run

Tests are Limbo programs using `module/testing.m`, run by `limbtest`
under emu.  The emu root is a **copy** made in-repo under `build/`;
no host root is bound into emu.  This is the recipe in
`limbo-caldav/docs/DESIGN.md` §13.8, adapted:

```
mkdir -p build
cp -a /home/scott/Repo/limbo-caldav/.ref/infernode-bin build/root
chmod -R u+w build/root
cp -a module/. build/root/module/
mkdir -p build/root/dis/lib/vault build/root/dis/vault
# compile modules with the reference compiler:
EMUROOT=/home/scott/Repo/limbo-caldav/.ref/infernode-bin
$EMUROOT/limbo -I "$EMUROOT/module" -I module \
  -o build/root/dis/lib/vault/rules.dis appl/lib/rules.b
# ... every module and the app ...
mkdir -p build/root/t build/root/data
cp -a t/. build/root/t/
cp -a data/. build/root/data/
build/root/emu -r "$PWD/build/root" /dis/sh.dis -c \
  'cd /t; /dis/limbtest.dis -c -v .'
```

`limbtest` compiles `/t/*_test.b` with `-I /module`.  The compiler's
default output is the current directory, so the test directory must be
the working directory; compiling `/t/*.b` from `/` leaves the `.dis`
in `/` and `limbtest` reports "not created".  `limbtest` raises
`fail:` on a failed test, but the emu `sh` wrapper can still exit 0,
so the `Makefile` requires the final `PASS:` summary line.  The
harmless `fs: fsqid: top-bit dev` line is expected.
Tests read the shipped tables from `/data` in the copied root.  The
exact commands go into a `Makefile` (`root`, `libs`, `app`, `check`,
`data-check`, `clean`) so every step runs the same way.  `.ref` is
read-only; only `build/` is written.  No network.

Tests are written first in each step: the failing test is committed
with the step's implementation, and the check output is recorded in
the step's report.

### 8.2 Test matrix

| Area | Cases |
|---|---|
| `rng` | Known first values for seeds 0, 1, 12345, 4294967295; `range` bounds over 10k draws; `roll(a,a)=a`; state save/restore resumes exactly; `range(0)` is rejected; sequence unaffected by caller formatting |
| `vtab` | schema/col parse; record fields; quoted and `text` values with all entities; duplicate key rejected; `# end`; CRLF; missing schema; extra indentation; serialise→parse idempotence including `map`/`seen` newlines; numbers left as strings |
| `rules` derived | Known values for all four callings; health/magic/psycho/speed minima; half-up rounding boundaries; stat clamp 1..99; knowledge at 0, 50, 100% and `stat_max=0`; guile clamp and weighting |
| `rules` modifiers | Equipment adds; effect adds and expires; refresh does not stack; expiry on the owner's turn end; derived speed changes with haste; `effective` never below 1; equipment change clamps current pools |
| `rules` damage | Scale 0 returns base power (**bug regression**); scale 50; defence floor at 1; guard mitigation; variance bounds 90–110%; physical/magic/psycho use the right defence; accuracy clamps 20–98 |
| `rules` progression | XP thresholds 1→10; partial XP; level cap; two points per level; stat cap 40; pool increase on level-up |
| `data` | Each inline fixture parses; missing column; missing required field; bad number; duplicate id; unresolved ability/item/effect/enemy/floor; bad map width/height; no entrance; unreachable chest/stairs/boss; no stairs; final floor without boss; `random:[5,2]`; town missing gate or unreachable cell refused; real `data/*.tab` loads and `-check` exits 0 |
| `battle` order | Speed order with a fixed seed; jitter changes order only within 0..9; tie by side then slot; dead actors skipped; order recomputed each round |
| `battle` actions | Attack, magic, psycho, item, guard, flee each resolve; resource cost exact-boundary and one-over; item stack decrement and zero; guard defense and pool regain; flee chance bounds and boss refusal |
| `battle` effects | Each kind applies, ticks, expires; refresh; resistance bounds; DOT can down; skip loses a turn; ward reduces; downed clears effects; effect rolls only after a hit; area rolls per target |
| `battle` flow | 3 and 4 member parties; 1–4 enemies; victory XP/loot/revive; defeat; fled; target validation; no negative HP/pools; AI heal/buff targeting; scripted battle produces the expected HP/order log |
| `battle` determinism | Same seed + same script twice → identical event log and final state; different seed → at least one different outcome; resumed RNG mid-battle matches |
| `battle` stats | One test per stat showing an observable effect: PHY damage/HP, AGI order/accuracy, WIL pools/magic defence, CHA psycho/effect chance, INT magic/knowledge |
| `explore` | Move on floor, wall/water/out-of-bounds blocked; doors; chest once; fixed battle once; descend changes floor and keeps state; encounter cooldown; deterministic encounter group; fog radius; boss start; final-floor win; facing turn cycle; forward/back deltas; turns advance no step; backing into a feature fires it; town shop/inn/gate cells fire |
| `view` | Centre ray at an adjacent wall; open corridor depth; four-facing rotation; side shading; strip coverage; billboard projection order and floor anchor; no strip outside the viewport; blocked cell leaves the view unchanged |
| `material` | Each pattern's height field is deterministic per seed; mortar/seam/rivet placement; height and normal bounds; derived normal sign; wear/seed variation; bad pattern, colour and range rejection; shipped table loads |
| `room` | Torches only on wall faces next to floor; same seed same decor; different seed differs; torch/beam/dust counts bounded; every floor material and light parameter resolves; dust and flicker stay on screen and in range |
| `loot` | Forced and weighted rarities; base tier <= level; generated names/ids/stats/prices; same seed same item; no tables refuses; generated items survive save/load; town stock skips generated items |
| `creature` | Every shape draws; same shape/seed/time is deterministic; time changes the silhouette; different shapes differ; a tiny box is inert |
| `trail` | Generated trail dimensions, E/H/> placement, E-to-end connectivity, same-seed identity, different-seed variation, return mode without stairs |
| `town` | Static town floor loads and reloads; entrance, shop, inn and gate cells; townfolk encounter is a rumour, not a battle; rest costs 8 gold and restores pools; rest refuses without gold; buy/sell price and bag/gold changes, insufficient gold, unknown/uncarried item refusal, expedition resets floors/HP while keeping party/bag/gold, waystone recall consumes one, return trail keeps completion |
| `save` | Full run round-trip equality including `facing`, `calmsteps` and `seen`; two-slot fallback when the newest is truncated or `save.cur` is missing; version refusal; migration fixture per old version (v1 defaults facing north); invalid id/stat/floor rejected; RNG state resumes the same sequence; save after battle cannot reroll |
| `input` | `down/up` = tap; `hold` suppresses tap; `down/move/up` = drag; `key menu/back`; out-of-order records ignored; 49-byte record adapter; coordinates preserved |
| `ui` layout | All rects inside window at 1024x600, 600x1024 and 800x500; no overlapping hit boxes; every action reachable; text elides; no draw op outside the clip |
| UI stills (later) | drawrec captures of title, create, explore, battle command, battle resolve, party, bag, victory at both tablet sizes; reviewed, filed |

### 8.3 Golden data

- Battle logs are asserted structurally (turn, actor, action, target,
  amount) plus a few exact HP values.  A full golden log is kept for
  one seeded battle and compared as text under `t/golden/`.
- The data fixture is the real `data/` tree, copied into the test root;
  the validator test is the gate that keeps shipped data legal.
- UI stills are not pixel-golden at first.  The headless layout
  invariants are the automated gate; stills document the look.

---

## 9. Order of work

Each step is tests first, then implementation, then a plain commit.
The design is approved; steps 3 and 4 may interleave.

1. **Scaffold and foundations.**  Module tree, `Makefile`, copied test
   root, `vtab`, `rng`, and their tests.  Prove the exact limbtest
   recipe works in this repository.
2. **Rules core.**  Stats, derived values, effective stats, effects,
   damage/accuracy, XP and level-up; the two Python bug regressions.
3. **Data layer, the subset battle needs.**  Schemas, parser/validator,
   inline test fixtures and the initial tables.  The full shipped content
   set is completed in step 7.
4. **Battle engine.**  Turn order, six actions, effects, enemy AI,
   victory/defeat/flee, scripted deterministic battles.  It may land
   before the whole data set, using the step 3 fixtures.
5. **Explore and save.**  Floor model, facing, stepped movement,
   encounters, chests, stairs, fog, first-person projection,
   two-slot save, resume tests.
6. **UI and app.**  draw9 encoder, image upload/blit and font, input
   parser, first-person screens, layout tests, wm9 run, drawrec
   stills, tablet pass.
7. **Procedural rooms and materials.**  `materials.tab`, room
   parameters on each floor, the room generator (torches, beams, dust),
   material patterns and derived normals in the view, lighting and fog,
   procedural flame and dust, the procedural battle silhouettes and
   the animation ticker.  No image or model assets.
8. **Town and the outside path.**  Static town floor with shop, inn
   and gate cells; townfolk rumour encounters; the shop overlay with
   procedural art; short outbound trail, hard return forest maze, `X`
   dungeon exit, the `H` town gate, waystone/recall chant, expedition
   reset and the boss return trail.
9. **Loot.**  Rarity/affix tables, generated melee/armour/charm bases,
   enemy and cache drops, rarity colours, save/load of generated items.
10. **Content and balance.**  Three floors, enemy and item set, XP and
   drop tuning, full playthrough, packaging as a Wada registry entry
   with its `.dis` and data tree.

Audio and multi-floor backtracking are later, if ever.

---

## 10. What carries over from the Python, and what is fixed

| Python (`src/`) | Port |
|---|---|
| `Stats` five fields | `Rules.Stats`, 1..40, effective values |
| `calculate_speed` | Replaced by `5*AGI + CHA` (§2.2) |
| `calculate_health`, `calculate_psycho` | Same ratios in integer form (§2.2) |
| `calculater_magic` (typo) | `Rules.magicmax`, correct name, same ratio; regression test |
| `calculate_guile` | Rescaled ×10 to a real 0–100 percentage; 10:1 CHA:INT weights kept |
| `calculate_knowledge(stat_max)` | Same formula, clamp, `stat_max` parameter |
| `StatDecorator.boost_stat` | Effect/equipment modifier lists; no mutation, no restore path |
| `modify_damage_based_on_stat` | `Rules.attackdamage` always returns an int; scale 0 → base power; regression test |
| `BaseItem` properties + `random:[min,max]` | Typed item records, rolls from the run RNG |
| `BaseItem.stackable` / `stack_count` | Inventory stacks, count up to 99 |
| `BaseAttack` (`attack_type`, `base_stats`) | Ability `class`, `stat`, `power`, `scale`, `cost` |
| `BaseEnemy` (health, attack, abilities) | Enemy record with stats, health override, abilities, AI |
| `Entity` YAML dialogue | Out of scope v1; enemies and items have inspect `text` |
| `load_item_from_yaml` | `data.load*` from libtab tables |

Deliberate differences, for review:

- **No YAML.**  Data is libtab-shaped text.
- **No `random` module.**  All rolls use the run RNG in a documented
  order.
- **No floating point or `round`.**  Integer formulas with explicit
  half-up constants.
- **No decorators or runtime mutation.**  Modifiers are values.
- **Health/magic/psycho are resources with maxima,** not plain
  attributes; the Python names become `maxhp`, `maxmagic`, `maxpsycho`
  and current values are stored in battle state.

---

## 11. Resolved defaults and remaining risks

Resolved:

- Title: **Vaultfall**.
- Party size: **3 by default**; 4 is an explicit choice.
- Guile: the ×10 rescale is accepted.
- Stairs: **descend-only in v1**; no up-stairs and no backtracking.
- Gold: kept as a displayed, saved score/treasure field; no shop in v1.
- Exploration: **stepped first-person** with forward/back and 90-degree
  turns, a corner automap and procedural props, following Phantasy
  Star I/II.
- Content: **parameters plus deterministic generation**.  Materials are
  pattern rules in `data/materials.tab`; rooms are the floor grid plus
  material, light, fog and seed parameters; the renderer derives the
  look.  No pixels, textures or models are shipped.
- Facing is saved in version 2; version-1 saves default to north.

Remaining risks, not blocking the current headless work:

- **Save durability.**  Does the Wada per-app run directory survive a
  shell restart on the tablet?  If not, the default save path must move
  before step 5.
- **Encounter cadence.**  `rate=8`, `calm=6` is a starting guess and
  needs playtesting, not a proof.
- **Raycaster cost on the tablet.**  One strip per three columns, a DDA
  to depth 6 and up to `scale` material bands per strip is more work
  than the flat prototype.  A live 10 fps pass on the goyave and a
  measured batch size are still required before calling the frame
  budget settled.
- **Material tuning.**  The pattern formulas are starting points; the
  parameter space must be narrow enough to read as stone/wood/metal
  and wide enough that the three floors do not look the same.  This is
  iterative, like art direction, but it is all numbers and code.

- **Trail variety.**  The outdoor trail is a 21x15 DFS maze; it rolls
  the two outdoor enemies (`briar-hound`, `carrion-crow`) on the way in
  and is safe on the way back.  More maze sizes and outdoor landmarks
  are content work.
- **Shop balance.**  Stock is every priced item, prices are static and
  sell value is half price; playtesting will tune the waystone and
  consumable prices.
- **Silhouette variety.**  Six families cover the current eight enemies;
  adding a family is a `shapeok` case and a `Creature.draw` branch.
  The entrance NPC uses the view's cloak silhouette, not a battle
  family.

---

## 12. Implementation notes and deviations

The headless implementation is ahead of the UI wiring.  Known
deviations from the sections above, for review:

- **`Data.load` is `Data.loaddir`.**  `load` is a Limbo keyword.  The
  four-table entry point is still `loadtext`; floors and encounter
  groups use `loadtextfull`.
- **Random encounters carry a count.**  `Explore.Step` reports an
  enemy id and a count of 1–4; the app must spawn that many enemy
  instances.  Fixed groups are returned by id and expanded by the
  battle/app layer.
- **Descending is wired.**  Stepping on `>` asks for confirmation;
  Yes calls `Game.descend` (next floor by depth), keeps the old floor
  state in the run, syncs position/facing, and auto-saves.  The final
  floor has no stairs.
- **`Save.Run` stores equipment bonuses directly** (`bphysical`, …).
  It does not resolve equipment ids through the item catalog on load.
  Version 2 adds `facing`; a version-1 save decodes with facing north.
  Newer versions are refused.
- **Input drags suppress taps.**  The parser emits `Drag` on every
  `move` while held, a `Hold` on `hold`, and a `Tap` only for a press
  that neither moved nor held.  The old 49-byte `r` record becomes a
  `Screen(0,0)` refresh event, not a known window size.
- **No draw9/font or screens yet.**  `draw9`, `ui`, the wm9 run loop,
  layout checks and drawrec stills remain in step 6.  The input parser
  is device-free and tested headlessly.
- **Battle tests are pinned.**  The first attack at seed 5 and the
  seed-21/22 scripts assert exact HP, result and log length; a balance
  change updates those deliberately.
- **draw9 text is per-pixel rectangles, not atlas glyphs.**  The
  built-in 5x7 table is used to emit `d`/rectangle commands, and the
  font covers a practical ASCII subset with `?` fallback.  The `l`/`s`
  atlas optimisation and the actual wm9 pixel check remain for the live
  UI step.  `line` uses the draw9 `L` command with the protocol fields
  `p0, p1, end0, end1, radius, src, sp`; the WebGPU host renders it, and
  the earlier duplicated-point encoding has been removed.
- **Layout covers the live screens.**  Title, Explore, Create, Party,
  Bag, Log, Level up, Battle, Menu and Confirm have layouts and hit
  tests; the 1024x600, 600x1024 and 800x500 invariants are tested
  headlessly.  The result screens remain text-only.
- **Explore taps are wired, the app loop is not.**  `Ui.exploreTap`
  turns a map or D-pad tap into `Explore.move` and a MOVE action;
  Party, Bag and Menu return actions without state changes, and a
  hold on the player's cell returns INSPECT.  The wm9 loop, screen
  stack, other screens and drawrec stills remain.
- **Party screen is in; Battle is next.**  `Screen.partyLayout`/`drawParty`
  cover member tabs, five stats, equipment and the HP/MP/PP bars at
  1024x600, 600x1024 and 800x500.  The Battle screen, screen stack and
  live wm9 loop remain.
- **Battle screen is in.**  `Screen.battleLayout`/`drawBattle` cover enemy
  HP, party HP/MP/PP pool bars, the log strip and the six command
  buttons in landscape (one row) and portrait (two columns).  Command
  selection is visual only; the screen is not wired to the app loop or
  battle action flow yet.
- **Save/load is wired in `Game`, not the UI.**  `Game.loadrun` restores the
  saved RNG, current floor, floor state and position; `Game.move` calls
  `Explore.move` and syncs the run; `Game.save` writes the updated run
  through the two-slot `Save` module.  The Menu screen and automatic
  save-on-descent are still app-layer work.  `loadrun` is named that way
  because `load` is a Limbo keyword.
- **Battle action flow is headless.**  `Flow` turns Attack, Magic,
  Psycho, Item, Guard and Flee into validated `Battle` actions, filters
  magic/psycho abilities by class, pool cost and stat requirement, lists
  living targets, runs enemy turns after the party action, and supports
  cancel.  The Battle screen's command buttons are still visual-only;
  connecting screen taps to `Flow` is app-layer work.
- **Menu save/load is wired.**  `Ui.menuLayout`/`drawMenu`/`menuAction`
  expose Save, Load, New run and Quit; `Game.menu` maps `save` and
  `load` to the two-slot save path and returns the restored run for
  Load.  New run and Quit are recognized but not implemented, and the
  screen stack/live app loop still decide when the Menu is shown.
- **Flow/load review fixes.**  `Game.menu("load")` returns the existing
  state plus the error when a load fails, so the caller never loses the
  current run.  Enemy turns in `Flow` are bounded by `len(units)+2` so a
  broken battle module cannot hang the UI.  Item targeting opens downed
  allies only for `use=revive` items; heal and restore items require a
  living ally.
- **The run ends on the boss.**  A boss victory sets `Save.Run.complete`, autosaves, and opens the run-end screen; tapping it returns to Title.  A defeat reloads the last save instead.
- **Battle silhouettes are procedural.**  `enemies.tab` carries a
  `shape` family; `Creature.draw` builds the silhouette from integer
  rectangles and lines, with a time-driven bob or wing flap.  The
  battle screen reserves the right side of the enemy area for the
  silhouettes; nothing is loaded from an image.
- **Abilities unlock by stats.**  The battle menu lists the member's
  starting abilities first, then every catalog ability whose
  `requires` is met; an ability with no requirement and no innate link
  is treated as enemy-only (`bite`).  The Party screen lists the same
  set and marks the locked ones with their requirement.
- **Level-up is live.**  After a victory, every member with unspent
  points gets `Screen.levelLayout`; `+` calls `Game.level` →
  `Rules.spendpoint`, Done advances to the next member, and the run is
  autosaved after the last one.  There is no refund button; a point
  cannot be un-spent.
- **Battle screen taps drive `Flow`.**  Command buttons select Attack,
  Magic, Psycho, Item, Guard or Flee; the ability/item overlay lists
  select entries; unit rows select targets.  `BattleUI` owns that in the
  live app, while `Screen.drawFlow` keeps the earlier shared variant.
  The app drives it through its screen stack, with Back cancelling
  targeting or leaving the battle.
- **Bag/equipment and log screens are in.**  `Screen.bagLayout`/`drawBag`
  show the shared bag, selected item detail and weapon/armor/charm
  slots; `Screen.logLayout`/`drawLog` show a selectable message log.
  Equip/use actions and the dialog runner are wired in the live app.
- **The 5x7 atlas fonts are uploaded once per scale per batch.**  Each
  scale uses `w`/`i`/`l`/`s`; the per-pixel text path is gone.  The
  atlas covers the supported ASCII subset with `?` fallback.
  `draw9_test` decodes the uploaded atlas for scales 1 and 2 and checks
  every cell pixel against `Draw9.glyphmask`, including the `?`
  fallback; drawrec stills under wm9 are still pending.
- **Step 7 content expanded.**  The libtab tables now carry nine
  abilities, four effects, eight enemies, three floors and two fixed
  encounter groups.  `content_test` checks class/target/cost/effect
  coherence, positive enemy XP/health, floor encounter references,
  group sizes and the final boss, on top of the geometry validator.
- **The thin wm9 entry is now self-contained.**  `appl/cmd/vaultfall.b`
  opens `/dev/draw/new` and `/dev/mouse`, starts or loads a `Game`, and
  draws its own explore/bag/log layouts through `Draw9`.  Explore taps
  move the party, bag taps select/equip/use through
  `Game.bagAction`, log taps select a row, Back returns to the map and
  Menu saves.  It has a `-check` data-only mode used by `app_test`.
  `Game.newrun` supplies the initial three-member party and bag.
  Battle transitions, the screen stack and drawrec stills are still
  outside the live loop.
- **Inventory actions are wired.**  `Game.equip` moves an item into the
  weapon/armor/charm slot, returns the old item to the bag, and
  recomputes equipment bonuses; `Game.use` applies heal, magic/psycho
  restore, cleanse and revive consumables.  `app_test` now exercises
  the app's bag dispatcher for equip and use.
- **Scaled atlases are generated per batch.**  Scales 1–3 each get
  their own 5x7 atlas image/font pair and use `s`; the per-pixel text
  path is gone.  The tests still exercise bytes, not pixels.
- **The dialog runner is data-driven.**  `Dialog` parses a libtab
  `schema=dialog` table (`id`, `text`, `next`, `choices`) and follows
  linear or labelled branches, validating all references and tracking
  history.  `data/dialog.tab` is the shipped stair scene; `dialog_test`
  covers branching, terminal nodes, bad references and the real table.
  The live app opens the stair scene when the player steps on stairs,
  draws the current text with wrapped lines, renders choices as
  buttons, advances on tap, and closes at the end.  `app_test` loads a
  scene and checks the app's tap dispatch advances it.
- **Game owns a battle.**  `Explore` no longer includes `Data`/`Rng`;
  `Explore.move` takes a caller-supplied roll.  `Game.startbattle`
  builds Battle/Flow state from an encounter step, and `Game.endbattle`
  copies loot/gold back and marks fixed/boss encounters.  The live app
  has a minimal battle mode and a push/pop screen stack (Explore, Party,
  Bag, Log, Dialog, Battle) with Back unwinding it.
- **The battle screen is its own module.**  `BattleUI` computes a
  layout, draws bars/commands and resolves taps for command, ability or
  item lists, and unit targets.  `battleui_test` drives attack, magic
  and item flows; `app_test` checks the app's tap dispatch uses it.
- **The app uses the shared Ui/Screen layouts.**  Explore comes from
  `Ui.exploreLayout`/`drawExplore`/`exploreTap`; bag, log and party come
  from `Screen`.  `exploreTap` now reports intent (direction, panel
  button) instead of mutating, so `Game.move` remains the only writer.
  `Screen.tapBag`/`tapLog`/`tapParty` own their hotspots, and
  `drawBag` takes a member for the equipment panel.  The app keeps no
  private explore/bag/log layout types.
- **Character creation is data-driven.**  `data/callings.tab` holds each
  calling's starting spread, `ability` and `kit`; `data/names.tab` holds
  an id and a display name per row.  `Game.newrunwith` builds the party
  from calling and name lists (three or four members) and merges the
  calling kits into the shared bag; `Game.newrunwith` also auto-equips
  the first kit item for each empty weapon/armour/helm/gloves/boots/charm
  slot, a full set for every calling, and fills their pools, leaving
  duplicates and non-equipment in the bag.  `Game.newrun` defaults to
  a warden, a wayfarer, an arcwright and a mender.  The title screen's
  New run action opens `CREATE`: four places, already filled, and a card
  for each of the five callings.  A tapped calling fills the lit place
  and lights the next; any calling can fill any place, more than once.
  Tapping a name takes the next one free.  Name ids are unique and shown
  on the creation card via `Data.nameidat`; name selection still cycles
  by list position, since the app has no text entry.  The card shows
  the calling kit (`Screen.callingkit`), and each new run seeds from
  `sys->millisec()` plus a run serial so two runs differ.
- **Title and menu are live.**  The app starts on `Ui.titleLayout`:
  New run opens `CREATE`, Continue enters the loaded run, and About
  opens a dialog.  In play, the MENU button and the `menu` key open
  `Ui.menuLayout`; Save writes the run, Load replaces the state, New
  run reopens `CREATE`, and Quit leaves the input loop.  `menu` no
  longer saves directly, and Back closes the menu.  Save and Load first
  show a Yes/No confirmation (`Screen.confirmLayout`); No returns to the
  menu.  Quit and New run autosave the current run first; a failed save
  leaves the menu open.
- **Rumor NPCs are engine-first.**  `Rumor.choose` consumes the run RNG
  in a fixed order (kind, selection, truth), and `Rumor.world` /
  `Rumor.request` are pure text.  `data/rumors.tab` phrases the same
  topic/truth offline.  The app talks to `bitnet9p` over one per-session
  9P mount (`Rumor9P`), and `Save.Run` carries the verbatim words.  The
  NPC waits at the floor entrance; holding the viewport, or tapping the
  party's own cell on the automap, talks.
- **First-person and procedural content are now in scope.**  This
  revision replaces the top-down map viewport with the stepped
  Phantasy Star-style view in §2.8 and adds `material`/`room`/`view`
  modules, the `materials.tab` format, room parameters on each floor,
  facing in the save and an animation ticker.  The rules, battle and
  save determinism are unchanged; the view and animation are
  presentation layers over the same `Explore.Walk` state.  No pixel
  art or model data is stored or shipped.
- **Loot is procedural.**  `items.tab` rows with `tier>0` are bases;
  `affixes.tab` and `rarities.tab` drive generated names, stats, prices
  and colours.  Enemy victories roll drops, loot caches (`C`) generate
  one item, bosses force epic, and generated items are stored in
  `Save.Run.loot` and re-added to the catalog on load.
- **The recall chant is wired.**  `recall-chant` is a psycho ability
  with `scope=explore` and `owner=Bellringer`; the battle menu filters
  it out, the Party screen marks it owner-locked, and the Explore panel
  spends 15 PP to open town.  The waystone is the general item route.
- **Town, trail and recall are wired.**  A new run opens on the static
  Threshold floor; its shop counter opens the priced overlay, its inn
  rests the party for 8 gold, and its gate sets out on a fresh outdoor
  `trail` (resetting the expedition while keeping party, bag and gold).
  Townfolk encounters open a rumour instead of a battle.  `H` on the
  trail returns to the town floor, and `waystone` uses the normal bag
  path with the special `recall` result.  The boss generates a return
  trail instead of ending at a menu.  Shop stock is every priced item;
  sell value is `price/2`.  Generated loot is never shop stock.
- **The view is wired into the live app.**  Explore draws the
  first-person viewport and automap, the D-pad sends forward/back/turn
  intents to `Game`, and the ticker posts to the main loop so torch
  flicker and dust animate at about 10 fps.  `-still=<path>` dumps one
  draw9 batch for inspection (`-floor=town` renders Threshold);
  `-bench` reports composition time and
  bytes for 1024x600 and 600x1024.  Text labels are drawn by the app;
  the headless still rasteriser used during review skips them.
- **Colour parsing is per nibble.**  A colour is eight hex digits; the
  parser shifts by four bits per digit.  An earlier port shifted by
  eight and lost the first half of every colour.

### 12.1 Still open

- **Live 9P verification.**  No reachable `bitnet9p` was configured, so
  the fallback path is verified headlessly.  A live narrator check and
  a server-side transcript remain.
- **Rumor surface.**  One resident NPC per floor, at most two rumors
  per NPC with no topic repeated, and no rumor log/history screen.
- **9P timeout.**  `Rumor9P` has no explicit connect/read timeout beyond
  the dial/transport; a black-holed address can stall the app.
- **Creation confirmation.**  Begin starts the run immediately; there
  is no final review/confirm step.
- **Validation depth.**  Required columns, duplicate ids, calling stat
  ranges, ability cost/accuracy, item stackable/random, enemy
  health/gold ranges and material/room parameters are checked.  Floor
  numeric fields and full required-field presence are the remaining
  gaps.
- **Material tuning.**  The stone, wood and metal formulas need a
  review pass at both tablet sizes; the first playtest decides whether
  the band count and pattern scale read at 1x.
- **Wall-face renderer.**  The raycaster draws merged per-band fills.
  A projected wall-quad pass (one fill plus perspective-correct course
  lines per face) would cut the batch further and make the brick courses
  read more clearly; the current renderer is the cheaper first cut.
- **Floor/ceiling tiles** now use depth bands and perspective grid
  lines; the tile *pattern* is still sampled per band rather than per
  pixel, so very close floor texture is coarse.
- **Live wm9 still.**  The view was reviewed by dumping a draw9 batch
  with `-still` and rasterising that batch on the host.  A drawrec
  capture from the real wm9 window remains.
- **Automap gestures.**  The automap is display-only except for the
  party's own cell (talk at the entrance).  Walking by tapping the
  automap is deliberately absent; it can be added later if the D-pad
  proves too slow.
- **Drawrec stills and live wm9.**  Atlas cell pixels are now checked by
  `draw9_test`, and the raycaster, materials and room generator are
  checked headlessly, but the title, create, explore (four facings),
  battle command/resolve, party, bag and victory screens still have no
  drawrec captures under wm9.
- **Balance.**  Encounter rate/calm, calling spreads and kit contents
  remain starting guesses pending playtesting.
- **Old saves.**  Existing saves keep their stored party and bag; there
  is no re-kit or migration path to the new calling kits.  Rumor
  entries are optional and old saves decode with an empty rumor list.

## 13. Rumor NPCs over 9P

The v1 non-goal "no NPC dialogue" is lifted for one case only: a rumor
NPC whose words are phrased by a small LLM.  The engine remains the sole
authority on what is true.  The model describes; it never decides.

### 13.1 Truth first

When the player talks to an NPC, the engine draws two values from the
run RNG in a fixed order, before any network work:

1. a topic from real run state -- the current floor, a visible floor
   feature (chest, fixed encounter, stairs, boss), an item from the
   catalog, an enemy from the catalog, or the vault's gold;
2. whether the rumor is true (60%).

For a true rumor the topic is a real object and the wording points at
it; nothing is planted later.  For a false rumor nothing is planted, and
nothing may later be changed to make the lie true.  Truth is stored as
engine state, never parsed from generated text.

The RNG order is fixed: kind roll, selection roll when the topic kind
has a list, truth roll.  The same seed and action script therefore pick
the same topic and truth.  The generated wording is the one explicitly
non-deterministic input; it is saved verbatim.

### 13.2 Model boundary

The client pins a compact world snapshot (floor, position, party, topic,
truth directive) and a persona chosen from `data/npcs.tab` into
`/world`, sets `/ctl sys` to the persona, writes the talk request to
`/prompt`, polls `/info` until `Status: IDLE`, and then reads
`/stream`.  The prompt and world text are pure headless functions in
`Rumor`; only the app layer opens the 9P connection.

Generated text is display text only.  It is never parsed, classified or
used to mutate state.  The rumor record stores the exact words, so a
reload shows the same line and does not call the model again for that
NPC.

### 13.3 Placement

The smallest option that fits the current explore model is a stranger
at the floor entrance.  The entrance is the one guaranteed safe cell;
the player starts there facing the first open direction (east, south,
west, north), and the NPC is drawn as a
billboard on that cell.  Holding the viewport inspects the cell ahead;
when the party is on the entrance, the same hold talks to the NPC.
Tapping the party's own cell on the automap does the same, so the
gesture survives the loss of the old map tap.  No new map tile, no new
panel button and no new movement rule are needed.  `data/npcs.tab`
maps an NPC to a floor id or `any`.

Every talk path -- the entrance hold, the town inspect and the townfolk
encounter -- starts a rumor whether or not a 9P address is set or
reachable.  The address only chooses how the wording is produced; it
never gates the talk.

The entrance cell stays safe: the stranger does not block movement, no
encounter fires on the entrance.  Each resident NPC tells at most two
rumors, never the same topic twice; after that they have nothing more
to say.  Only an NPC who actually lives on the current floor or in the
current town zone may speak -- no passing stranger is invented for a
floor with no resident.  Long rumor text is paged in the dialog box
until it has all been shown.

### 13.4 Offline fallback

The server address comes from the app's environment
(`/env/VAULT_RUMOR9P`) or a `-rumor=` app argument.  If it is empty or
the connection/mount/prompt fails, the same topic and truth are phrased
from `data/rumors.tab`, a libtab table of templates keyed by topic kind
and truth.  The fallback uses the same engine roll, so the game is fully
playable with the server down.  The fallback never changes truth.

Every talk path takes this fallback: the entrance hold, the town inspect
and the townfolk encounter.  A configured address that cannot be
dialled, mounted or prompted falls back the same way, as does a server
whose `/info` never reaches `IDLE` or whose `/stream` is empty.

### 13.5 Saves

`Save.Run` gains an optional `rumors` list of records
(`npcid`, `topic`, `text`, `truth`, `kind`).  Each record is encoded as
an additional `kind=rumor` entry.  Old saves have no such entries and
decode with an empty list, so the existing party/bag/floors contract is
unchanged.  Rumors an NPC has told are kept in the save, so the
two-per-NPC limit and the no-repeat rule survive a reload.  The
transport only changes how a new rumor's wording is produced.

## The town board's work

The board stands free in the square beside the street, its notices turned to
the stair, a lantern on each post; it is solid, and read by walking up to it.
It has three pieces of work a trip (`game->offers`), at depths about right for
the party's level: a named beast to hunt, a lost thing, a missing person.
Taking one puts it in the run (`Save->Quest`); `questcells` puts it on its
floor whenever that floor is made, at a place its seed picks.  A quest done in
this dungeon keeps its place, so a save's floor is made again the same.  The
board pays gold and a piece of gear, rare for a hunt, and has other work after
the next trip.

## Icons, faces, and how a monster ends

`icons.b` draws the classes' faces (`data/portraits.bin`, written by
Online_Resume's `scripts/build_portraits.py`) and a mark for each effect.  A
hero's marks are small, beside the bars; the selected monster's are the same
ones, large, in the upper left box.  A turn's scene line carries which monsters
it struck, which it beat, and what each lost, so the view plays the effect on
every one.  A beaten one dissolves from the feet up; the next turn waits.
