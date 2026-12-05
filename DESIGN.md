# Vaultfall: a first-person party dungeon crawler for Wada

Status: **approved for implementation**.  The Python history in `src/`
stays in the repository unchanged.

Title: **Vaultfall**.

This document specifies the game, the Limbo module layout, the data
files, the UI and input contract, the test plan and the order of work.
It is written to be reviewed and cut down before implementation.

---

## 1. What this is

A small first-person party RPG crawler that runs as a Dis application
on wm9/Wada: a desktop window under emu, and a live tile on the goyave
tablets running Harvey (1024x600 landscape, 600x1024 portrait, touch
input).  The same `.dis` runs everywhere; the app contains no panel,
input-node or host-path facts.  The Python history stays on `main`;
this branch adds the Limbo design and, later, the Limbo implementation.

The one-sentence version: **a party of three (or optionally four)
descends a three-floor vault through a stepped first-person view,
fights turn-based battles built on the five original stats and the
magic/psycho pools, and saves between floors.**

The dungeon view follows the Phantasy Star I/II tradition: one grid
cell per step, 90-degree turns, flat-shaded wall planes, a corner
automap, and animated sprite creatures and props.  It is deliberately
not a free-look 3D engine; movement and combat stay discrete so the
rules and the save remain deterministic.

### Decisions at a glance

- **Original game.**  Names, characters, abilities, items, floors,
  text and art are written for this project.  Nothing is taken from
  an existing game and no third-party font, tileset or image is
  shipped.  The dungeon is a stepped first-person grid view; the
  creatures, portraits and props are original pixel sprites stored as
  text tables and animated by the app.
- **Rules and battle are headless.**  `rules`, `data`, `battle`,
  `explore`, `save` and `sprite` do not load `draw.m`, do not open
  `/dev`, and do not read the clock.  They run under emu with
  `limbtest`.  The wall projection lives in `view`, which is a UI
  module and is tested through pure geometry functions.
- **Data is text.**  Enemies, abilities, items, effects, callings,
  floors and sprites are Plan 9-style libtab-shaped tables, editable
  and diffable.  The `random:[min,max]` convention from
  `src/Items/BaseItem.py` stays, but rolls come from the run's seeded
  RNG.  Sprite pixels are palette characters, not a binary asset.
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

- No scripted NPC dialogue, shops, quests, crafting, stealth or
  overworld.  The only NPC speech is the engine-backed rumor system in
  §13.
- No audio.
- No third-party sprites, fonts, tilesets or image files.  All art is
  original, stored as text palette tables (§4.11), and drawn by the
  app.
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

A run's party is fixed once started.  Downed members are revived at
1 HP after a won battle; a party wipe is a defeat and reloads the last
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
magic   = max(1, (WIL*INT + 6) / 12)          # Python: calculater_magic, renamed
psycho  = max(1, (WIL*CHA + 4) / 8)           # Python: calculate_psycho
speed   = max(1, ((5*AGI+PHY) * (10*WIL+3*INT) + 150) / 300)
guile   = clamp(CHA + INT/10, 0, 100)         # 0..100 percent
knowledge(stat_max) = clamp(INT*100 / stat_max, 0, 100)
```

Notes on the port:

- `speed` is algebraically the Python expression
  `round((AGI/2 + PHY/10) * (WIL/3 + INT/10))`, multiplied through to
  avoid rounding twice.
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
  3→180, …).  Level cap 10.
- A level grants **2 stat points**.  The player allocates them on the
  level-up screen; a stat cannot exceed 40.
- Level-up raises max health/magic/psycho by the computed increase and
  raises current pools by the same amount (it is not a full heal).
- Abilities are not learned by level.  An ability is usable when its
  `requires=stat:value` threshold is met (or it is the calling's innate
  ability).  Locked abilities are visible on the party sheet with the
  requirement, which is how builds are planned.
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

- `slot` — `weapon`, `armor`, `charm` or empty for consumables/key items.
- Weapons carry `power`, `scale` and `stat` for the basic attack.
- Armour carries `defense`, added to physical defence.
- Any item may carry `physical=`, `agility=`, `willpower=`,
  `charisma=` or `intelligence=` bonuses; they add to effective stats.
- `stackable=1` items share one inventory entry with a count (max 99).
- `use=heal:N`, `restore-magic:N`, `restore-psycho:N`, `revive`,
  `cleanse`, or `bomb:N`.  Heals cap at the maximum and can target a
  living ally; `revive` raises a downed ally at `max(1, maxhp/4)`;
  `cleanse` removes negative effects.  A bomb deals N fixed damage to
  one enemy after magic defence, with no accuracy roll or scaling.
- Any numeric field may be `random:[min,max]` on a non-stackable item,
  rolled once when the instance is created, using the run RNG.
  Stackables keep fixed values so a stack can share one record.

The shared party bag holds all items; equipment is per member.  A
member may equip one weapon, one armour and one charm.  Equipping
swaps the old item back into the bag.  An unarmed basic attack uses
`power=1, scale=40, stat=physical`.  Because equipment changes pool
maxima, equipping or unequipping clamps current health, magic and
psycho to the new maximum; loading a save applies the same clamp.

### 2.6 Battle

#### Turn order

At the start of each round:

```
initiative = effective_speed + rng.range(10)      # jitter 0..9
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
```

Heals and self/ally buffs do not roll to hit.

```
power   = ability.power + effective(stat) * ability.scale / 100
defence = target.PHY/4                  (physical)
        | target.WIL/4                  (magic)
        | (target.WIL + target.CHA)/8   (psycho)
        + target.PHY/3 if guarding
raw     = max(1, power - defence)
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
  `turns`.

Application chance is `clamp(effect.chance + caster_stat/2 -
target.WIL/2, 5, 95)`, where `caster_stat` is the ability's scaling
stat.  The effect is rolled only after a damaging ability hits; a miss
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
  rolls; revive downed party members at 1 HP; return to the map at the
  same position.  Level-ups are resolved before play resumes.
- All party members down: defeat.  The run offers Continue (last save)
  or Quit.  The failed battle is not saved.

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
| `+` | door: walkable, drawn differently |
| `>` | stairs down (next floor) |
| `E` | entrance / start cell |
| `T` | chest: walk on to open once |
| `!` | fixed battle: walk on to fight once |
| `B` | boss: battle starts on entry; floor boss |
| `~` | blocked water (visual variety, not walkable) |

Rules:

- Moving into a wall, water or out of bounds does nothing.  A blocked
  step is a no-op: it does not advance `steps`, does not roll an
  encounter and does not redraw the RNG.
- Forward and back increment `steps`; after `calm` steps since the
  last encounter, a step rolls `rate` percent (0..100) for a random
  encounter.  This avoids encounter chains and is deterministic from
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
- Fog: `seen` cells are remembered and drawn dim; cells within radius 3
  of the party are drawn bright.  v1 uses radius, not line of sight.
  The first-person view draws only the corridor ahead (view distance
  6); the automap is the player's memory of `seen`, not a live x-ray.
- Descending auto-saves.

First-person view:

- A grid raycaster draws one vertical wall strip per two screen
  columns from the party's eye at cell centre, eye height 0.5, with a
  66-degree horizontal field of view.  Walls and water are flat-shaded;
  distance darkens the colour toward the floor colour (depth fog).
  Floor and ceiling are flat bands split at the horizon.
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
  profile.  In landscape the view takes the left 2/3 and the panel the
  right 1/3; in portrait the view takes the top 2/3 and the panel the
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
  sprite.m              text sprite frames, animation clock, scaling
  save.m                run <-> libtab snapshot
  draw9.m               draw batch encoder, font, image upload/blit
  input.m               wm9 line protocol -> logical input events
  view.m                first-person raycast, billboards, automap
  ui.m                  screens, layout and drawing (draw9 only)

appl/lib/               implementations
  rng.b vtab.b rules.b data.b battle.b explore.b sprite.b save.b
  draw9.b input.b view.b ui.b

appl/cmd/
  vaultfall.b           main program, flags, run loop, animation ticker

data/                   game tables (checked in)
  callings.tab
  abilities.tab
  items.tab
  effects.tab
  enemies.tab
  floors.tab
  names.tab
  encounters.tab        fixed groups referenced by floors
  sprites.tab           original pixel art, text palette frames

t/                      limbtest programs
  rng_test.b vtab_test.b rules_test.b data_test.b battle_test.b
  explore_test.b sprite_test.b view_test.b save_test.b input_test.b
  ui_test.b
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
                     └─> sprite
rules ──> save
draw9 ──> view ──> ui <── input
everything ──> vaultfall (main)
```

- `rules`, `battle`, `explore` and `sprite` include neither `draw.m`
  nor `sys.m` for their value paths; they are pure functions over
  values and a `Rng` handle.  `sprite` parses a table string, computes
  animation frames and returns pixel buffers; `view` owns projection
  and billboards; only `view` and `ui` draw.
- `data` and `save` may include `sys.m` for file I/O, but the parsing
  and serializing entry points take strings and are directly testable.
- `ui` may include `draw9`, `input`, `rules`, `battle`, `explore`,
  `sprite` and `view`.  It renders state and returns an intent (move,
  turn, attack, target, save); `main` applies the intent through the
  engine.  UI state is its own screen stack and never written into the
  save by the UI module.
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
	kit=iron-shard salve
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

# end
```

`health=0` means "derive from stats".  A `random:[a,b]` field rolls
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

### 4.10 `sprites.tab`

Sprites are original pixel art stored as text.  A sprite is one or
more square frames on a transparent background; the renderer pre-scales
it by integer factors at load time and blits the needed scale.

```
schema=sprite
	col=id
	col=name
	col=w
	col=h
	col=frames
	col=delay
	col=palette
	col=frame1
	col=frame2

id=grout-rat
	name=Grout rat
	w=24
	h=24
	frames=2
	delay=350
	palette=00000000 C04030FF 803028FF E0A060FF 402020FF
	frame1="........................|.......11111111.......|..."
	frame2="........................|.......11111111.......|..."
# end
```

- `w` and `h` are 8..64; `frames` is 1..8; `delay` is the milliseconds
  each frame is shown (0 = static, max 5000).
- `palette` is a space-separated list of 8-hex-digit `RRGGBBAA`
  colours.  Entry 0 is the transparent background and is written `.`;
  entry *n* is written with character `1`-`9` then `a`-`z` (at most 35
  entries).  Rows use no other characters.
- `frame1`..`frameN` each contain exactly `h` rows separated by `|`,
  and each row is exactly `w` characters.  Trailing rows may be
  omitted only when the sprite is shorter than `h`; the loader pads
  them with the background.
- Ids are unique.  Enemy and NPC ids in the other tables must have a
  matching sprite; party portraits use `pc-<calling>`; props use
  `prop-chest`, `prop-chest-open`, `prop-stairs`, `prop-brazier`,
  `prop-door`.
- Animation is presentation.  A sprite's current frame is derived from
  the app's monotonic tick and its `delay`; it is never stored in a
  save, never advanced by a game action and never draws from the run
  RNG.  Battle hit/attack feedback is a renderer transform (lunge
  offset, white-flash palette variant), not extra frames.
- The loader rejects an unknown palette character, a row of the wrong
  width, the wrong number of rows, a duplicate id, an id that no
  enemy/NPC uses, and an enemy/NPC with no sprite.

### 4.11 Loading and validation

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
- the final floor has a boss; non-final floors have stairs down.  `<`
  is not a legal v1 map character (stairs are descend-only).
- every calling's innate ability and kit resolve.
- every `random:[a,b]` has `0 <= a <= b`, and no stackable item uses
  one.
- every sprite row, frame count, palette character and id is legal;
  every enemy and NPC has a sprite; every sprite id is referenced.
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

Sprites are uploaded once per app run as RGBA images and blitted with
the draw9 `d` command.  The draw9 `d` command copies at 1:1, so each
sprite frame is pre-scaled at load time into the integer sizes the
view needs (1x–4x for billboards, a fixed fit for battle and portrait
rows).  A blit never reads back the screen.  Image ids are allocated
above the font and solid-fill ids and are stable for the app run; a
save or a screen change never re-uploads an unchanged sprite.

The first-person view is filled by a grid raycaster in `view.b`:
one vertical strip per two output pixels, a DDA through the map from
the party's cell, wall height from the floor to the ceiling, shade
selected by distance and wall side.  The strips are plain rectangles
in a far-to-near order, so the viewport is one batch of fills and needs
no polygons.  Billboards are blitted after the walls, sorted far to
near, with the lower edge on the projected floor point.

Colours come from a built-in palette.  When `/n/tab/theme.colors`
exists it is read once and used for background, foreground and accent,
with a contrast check and the built-in palette as fallback.  No image
files are loaded.

Batches are damage-driven: input, a battle event, a tick with a pending
animation and resize mark the screen dirty; a dirty screen is drawn
once and flushed.  A ticker thread advances the animation clock at
about 10 frames per second while the app is running; it marks the
screen dirty only when the current screen has an animating sprite.  It
takes the same draw lock as the input path, so a batch is never
interleaved.  If the ticker cannot be started, the game runs with static
sprites rather than failing.

### 5.3 Screens

| Screen | Contents | Controls |
|---|---|---|
| Title | New run, Continue, About | tap rows |
| Create | Four calling cards; party size 3 (default) or 4; name cycling | tap card to toggle, tap name to cycle, Begin |
| Explore | First-person viewport, floor name, corner automap, party strip (HP/MP/PP), D-pad, Party/Bag/Log/Menu buttons | tap D-pad (forward/back/turn); hold the viewport to inspect ahead or talk at the entrance; tap the automap's own cell to talk |
| Party | Level, XP, five stats, derived values, equipment, abilities (locked shown with requirement) | tap member tabs; back closes |
| Bag | Item list with counts and descriptions; equip/use | tap row; back closes |
| Level up | Two points to allocate across the five stats | tap +/−; confirm |
| Battle | Enemy row with HP, party row, order strip, command bar, log line | tap command → tap target; back cancels; hold enemy inspects |
| Menu | Save, Load, New run, Quit | tap row; confirm destructive choices |
| Victory / defeat | Run summary; continue or quit | tap |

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
- `sprite_test` parses the shipped table and inline fixtures: frame
  dimensions, palette index mapping, transparent pixels, duplicate and
  missing ids, unknown characters, wrong row width, frame count, idle
  frame advance and wrap at the declared delay, and that pre-scaled
  frames have the expected dimensions and nearest-neighbour pixels.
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
	version=2
	seed=7351
	rng=1234567890
	depth=2
	floor=cistern
	x=4
	y=6
	facing=1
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
  a version-1 save has no key and decodes with facing 0 (north).  The
  current writer always emits it.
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
| `data` | Each inline fixture parses; missing column; missing required field; bad number; duplicate id; unresolved ability/item/effect/enemy/floor; bad map width/height; no entrance; unreachable chest/stairs/boss; no stairs; final floor without boss; `random:[5,2]`; real `data/*.tab` loads and `-check` exits 0 |
| `battle` order | Speed order with a fixed seed; jitter changes order only within 0..9; tie by side then slot; dead actors skipped; order recomputed each round |
| `battle` actions | Attack, magic, psycho, item, guard, flee each resolve; resource cost exact-boundary and one-over; item stack decrement and zero; guard defense and pool regain; flee chance bounds and boss refusal |
| `battle` effects | Each kind applies, ticks, expires; refresh; resistance bounds; DOT can down; skip loses a turn; ward reduces; downed clears effects; effect rolls only after a hit; area rolls per target |
| `battle` flow | 3 and 4 member parties; 1–4 enemies; victory XP/loot/revive; defeat; fled; target validation; no negative HP/pools; AI heal/buff targeting; scripted battle produces the expected HP/order log |
| `battle` determinism | Same seed + same script twice → identical event log and final state; different seed → at least one different outcome; resumed RNG mid-battle matches |
| `battle` stats | One test per stat showing an observable effect: PHY damage/HP, AGI order/accuracy, WIL pools/magic defence, CHA psycho/effect chance, INT magic/knowledge |
| `explore` | Move on floor, wall/water/out-of-bounds blocked; doors; chest once; fixed battle once; descend changes floor and keeps state; encounter cooldown; deterministic encounter group; fog radius; boss start; final-floor win; facing turn cycle; forward/back deltas; turns advance no step; backing into a feature fires it |
| `view` | Centre ray at an adjacent wall; open corridor depth; four-facing rotation; side shading; strip coverage; billboard projection order and floor anchor; no strip outside the viewport; blocked cell leaves the view unchanged |
| `sprite` | Frame dimensions and palette mapping; transparent pixels; duplicate/missing/unknown ids; bad row width and frame count; frame advance and wrap; pre-scaled frame dimensions and nearest-neighbour pixels; all shipped sprites load |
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
7. **Sprites and animation.**  Text sprite tables and loader,
   pre-scaled upload, billboards, enemy/NPC/portrait art, animation
   ticker, battle feedback.  (This step is now in scope; it was
   previously deferred.)
8. **Content and balance.**  Three floors, enemy and item set, XP and
   drop tuning, full playthrough, packaging as a Wada registry entry
   with its `.dis` and data tree.

Audio, shops and multi-floor backtracking are later, if ever.

---

## 10. What carries over from the Python, and what is fixed

| Python (`src/`) | Port |
|---|---|
| `Stats` five fields | `Rules.Stats`, 1..40, effective values |
| `calculate_health`, `calculate_psycho`, `calculate_speed` | Same ratios in integer form (§2.2) |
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
  turns, a corner automap and billboards, following Phantasy Star I/II.
- Sprites: **original text pixel art** in `data/sprites.tab`, integer
  pre-scaling, at most 8 frames per sprite, animation presentation-only.
- Facing is saved in version 2; version-1 saves default to north.

Remaining risks, not blocking the current headless work:

- **Save durability.**  Does the Wada per-app run directory survive a
  shell restart on the tablet?  If not, the default save path must move
  before step 5.
- **Encounter cadence.**  `rate=8`, `calm=6` is a starting guess and
  needs playtesting, not a proof.
- **Raycaster cost on the tablet.**  One strip per two columns and a
  DDA to depth 6 is cheap in Limbo relative to the draw batch, but a
  live 10 fps pass on the goyave is still required before calling the
  frame budget settled.
- **Sprite legibility.**  Text pixel art at 1x on a 600-wide portrait
  window is small; the first playtest decides whether the minimum
  billboard scale needs a bump.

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
- **`Explore.descend` is a library call.**  Descending and auto-save
  are not wired into the app yet; the stair step and save calls exist.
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
  UI step.  `line` uses the draw9 `L` command; its bytes are tested but
  have not yet been rendered by draw9d/drawrec.
- **Layout currently covers Title and Explore.**  The other screen
  layouts in §5.3 (Create, Party, Bag, Level up, Battle, Menu, result)
  and the screen stack are not implemented yet.  Layout metrics are
  proportional to the window; the 1024x600, 600x1024 and 800x500
  invariants are tested headlessly.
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
  abilities, four effects, six enemies, three floors and two fixed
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
  the first kit item for each empty weapon/armour/charm slot, leaving
  duplicates and non-equipment in the bag.  `Game.newrun` defaults to
  the first three.  The title screen's New run action opens `CREATE`:
  `Screen.createLayout`/`drawCreate`/`tapCreate` cycle a slot's calling
  or name, toggle the party size, and Begin starts the run.  Callings
  are distinct: the cycler skips a calling another slot holds, and
  `Game.newrunwith` rejects duplicates.  Name ids are unique and shown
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
- **First-person and sprites are now in scope.**  This revision replaces
  the top-down map viewport with the stepped Phantasy Star-style view
  in §2.8 and adds `sprite`/`view` modules, the `sprites.tab` format,
  facing in the save and an animation ticker.  The rules, battle and
  save determinism are unchanged; the view and animation are
  presentation layers over the same `Explore.Walk` state.

### 12.1 Still open

- **Live 9P verification.**  No reachable `bitnet9p` was configured, so
  the fallback path is verified headlessly.  A live narrator check and
  a server-side transcript remain.
- **Rumor surface.**  One entrance NPC per floor, one reused rumor per
  NPC, and no rumor log/history screen.
- **9P timeout.**  `Rumor9P` has no explicit connect/read timeout beyond
  the dial/transport; a black-holed address can stall the app.
- **Creation confirmation.**  Begin starts the run immediately; there
  is no final review/confirm step.
- **Validation depth.**  Required columns, duplicate ids, calling stat
  ranges, ability cost/accuracy, item stackable/random, enemy
  health/gold ranges and sprite rectangles are checked.  Floor numeric
  fields and full required-field presence are the remaining gaps.
- **Sprite art review.**  The first shipped sprites are authored as
  text; they need a review pass at 1x and in the battle/portrait rows,
  and the enemy idle frames need a playtest check for readability at
  the smallest tablet scale.
- **Automap gestures.**  The automap is display-only except for the
  party's own cell (talk at the entrance).  Walking by tapping the
  automap is deliberately absent; it can be added later if the D-pad
  proves too slow.
- **Drawrec stills and live wm9.**  Atlas cell pixels are now checked by
  `draw9_test`, and the raycaster and sprite scaler are checked
  headlessly, but the title, create, explore (four facings), battle
  command/resolve, party, bag and victory screens still have no drawrec
  captures under wm9.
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
the player starts there facing north, and the NPC is drawn as a
billboard on that cell.  Holding the viewport inspects the cell ahead;
when the party is on the entrance, the same hold talks to the NPC.
Tapping the party's own cell on the automap does the same, so the
gesture survives the loss of the old map tap.  No new map tile, no new
panel button and no new movement rule are needed.  `data/npcs.tab`
maps an NPC to a floor id or `any`.

The entrance cell stays safe: the stranger does not block movement, no
encounter fires on the entrance, and walking away from and back to the
entrance never re-rolls the rumor.

### 13.4 Offline fallback

The server address comes from the app's environment
(`/env/VAULT_RUMOR9P`) or a `-rumor=` app argument.  If it is empty or
the connection/mount/prompt fails, the same topic and truth are phrased
from `data/rumors.tab`, a libtab table of templates keyed by topic kind
and truth.  The fallback uses the same engine roll, so the game is fully
playable with the server down.  The fallback never changes truth.

### 13.5 Saves

`Save.Run` gains an optional `rumors` list of records
(`npcid`, `topic`, `text`, `truth`, `kind`).  Each record is encoded as
an additional `kind=rumor` entry.  Old saves have no such entries and
decode with an empty list, so the existing party/bag/floors contract is
unchanged.  A rumor for an NPC is reused from the save; it is not
regenerated on load.
