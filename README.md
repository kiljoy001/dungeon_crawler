# dungeon_crawler

A Python class skeleton for a YAML-driven dungeon crawler, covering entities, items, enemies, attacks, and character stats.

## What it does

The `src` tree contains data and calculation classes only. There is no game loop, dungeon generation, save system, or entry point.

- `src/NPC_Entites/Entity.py` defines `Entity`. It reads arbitrary attributes from a properties dictionary, expands string values that begin with `random:` (for example `"random: [1, 5]"`) into a random integer, and loads dialogue from a YAML file. A dialogue entry beginning with `!dynamic ` names a method on the entity to call.
- `src/Items/BaseItem.py` defines `BaseItem`, including stackability and the same `random:` string handling. `load_item_from_yaml()` reads a YAML list of item property dictionaries.
- `src/Monsters/BaseEnemy.py` defines `BaseEnemy`, which extends `Entity` with `health`, `attack`, and `abilities` defaults.
- `src/Attacks/BaseAttack.py` defines `BaseAttack`, which extends `BaseItem` with `attack_type` and `attack_stats`.
- `src/Stats/Stats.py` defines `Stats` with `physical`, `agility`, `willpower`, `charisma`, and `intelligence`, and methods for derived health, magic, psycho, speed, guile, and knowledge values.
- `src/Stats/stat_decorator.py` defines `StatDecorator`, with decorator factories for temporarily boosting a stat and for adding stat-based damage to a keyword argument. No tests exercise these helpers.

## Layout

```text
src/
  Attacks/BaseAttack.py
  Items/BaseItem.py
  Monsters/BaseEnemy.py
  NPC_Entites/Entity.py
  Stats/Stats.py
  Stats/stat_decorator.py
```

## Requirements

- Python 3
- PyYAML, imported as `yaml` in `BaseItem.py` and `Entity.py`

There is no `requirements.txt`, `Pipfile`, `setup.py`, or other dependency manifest in the repository.

## Build / Run

There is no build step and no runnable program. The modules use absolute imports such as `from src.Items.BaseItem import BaseItem`, so they are intended to be imported from the repository root.

Basic import usage:

```python
from src.Items.BaseItem import BaseItem
from src.NPC_Entites.Entity import Entity

items = BaseItem.load_item_from_yaml("items.yaml")
entities = Entity.load_item_from_yaml("entities.yaml")
```

`Entity.load_dialogue(key, context)` reads the YAML path stored in the entity's `dialogue` property. The property key used to enable dialogue is spelled `can_Talk` in `Entity.__init__`.

## Tests

There are no tests in the repository.

## Status / Notes

This is an incomplete skeleton. Nothing wires the classes into a playable crawler, and no packaging metadata or license file is present.
