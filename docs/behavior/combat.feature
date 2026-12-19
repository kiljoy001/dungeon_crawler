Feature: Fights are turn-based and end with a results screen
  Heroes and foes take turns in a set order until one side
  is down, the party runs, or the fight is won. The player
  picks a command and a target for each hero in turn.

  Scenario: Heroes and foes take turns in order
    Given a fight has just started in round one
    When the turn order is set
    Then the party hero acts first in the golden test fight
    And the fight is still going, with nobody down yet
    # proves: dungeon_crawler/t/battle_test.b :: party acts first
    # proves: dungeon_crawler/t/battle_test.b :: battle ongoing
    # proves: dungeon_crawler/t/battle_test.b :: round one

  Scenario: Picking a command, then a target, makes it happen
    Given it is a hero's turn
    When the player picks Attack and then taps a foe
    Then the attack lands or misses and the foe can lose health
    And control passes on to the next turn
    And backing out of target picking returns to the command list
    # proves: dungeon_crawler/t/flow_test.b :: attack target mode
    # proves: dungeon_crawler/t/flow_test.b :: attack resolved
    # proves: dungeon_crawler/t/flow_test.b :: attack returns control
    # proves: dungeon_crawler/t/flow_test.b :: cancel target
    # proves: dungeon_crawler/t/battleui_test.b :: attack command

  Scenario: A choice the hero cannot pay for does not use up the turn
    Given a hero tries a spell with an empty magic pool
    When the spell is chosen
    Then the game says no and the same hero is still to act
    And a plain healing item likewise cannot be aimed at a downed ally
    # proves: dungeon_crawler/t/battle_test.b :: insufficient magic invalid
    # proves: dungeon_crawler/t/battle_test.b :: invalid action keeps turn
    # proves: dungeon_crawler/t/flow_test.b :: heal excludes downed ally
    # proves: dungeon_crawler/t/flow_test.b :: heal cannot target downed ally

  Scenario: Blades, blunt hits and axes leave lasting wounds
    Given a foe faces the party in battle
    When it is hit by the right kind of weapon
    Then a blade can open a bleed that hurts at the start of later turns
    And a blunt hit can daze a foe so it loses its next turn
    And an axe can maim a foe so its most health is cut while the wound lasts
    # proves: dungeon_crawler/t/battle_test.b :: blade bleeds
    # proves: dungeon_crawler/t/battle_test.b :: blunt stuns
    # proves: dungeon_crawler/t/battle_test.b :: axe maims
    # proves: dungeon_crawler/t/battle_test.b :: blade opens a bleed
    # proves: dungeon_crawler/t/battle_test.b :: maim cuts the hp cap
    # proves: dungeon_crawler/t/battle_test.b :: skip consumes the action
    # proves: dungeon_crawler/t/rules_test.b :: sear dot damage

  Scenario: Guarding rests the pools, and care gets allies back up
    Given a hero in a fight with low magic and mind
    When the hero guards instead of attacking
    Then the hero takes less hurt while guarding and some magic and mind come back
    And a healing spell or a salve puts health back on a standing ally and is used up
    And a revive can be aimed at a downed ally and gets that ally back up
    # proves: dungeon_crawler/t/battle_test.b :: guard flag set
    # proves: dungeon_crawler/t/battle_test.b :: guard restores magic
    # proves: dungeon_crawler/t/battle_test.b :: guard restores psycho
    # proves: dungeon_crawler/t/rules_test.b :: guard defence
    # proves: dungeon_crawler/t/battle_test.b :: mend heals
    # proves: dungeon_crawler/t/battle_test.b :: mend restores health
    # proves: dungeon_crawler/t/battle_test.b :: salve healed
    # proves: dungeon_crawler/t/battle_test.b :: salve consumed
    # proves: dungeon_crawler/t/flow_test.b :: revive includes downed ally
    # proves: dungeon_crawler/t/flow_test.b :: revive raises ally

  Scenario: An empty mind pool knocks a hero out cold, it does not kill
    Given a hero spends the last of the mind pool on a mind art
    When the pool hits empty
    Then the hero is knocked out and misses turns until the mind comes back
    And the knockout is announced in the fight
    # proves: dungeon_crawler/t/battle_test.b :: pool drained
    # proves: dungeon_crawler/t/battle_test.b :: empty pool knocks you out
    # proves: dungeon_crawler/t/battle_test.b :: knockout is announced

  Scenario: Down in a fight is not dead yet, but left down is
    Given an ally is down with no health left during a fight
    When a raise reaches that ally in time
    Then the ally stands again
    And an ally still down when the fight ends does not march on
    And if the whole party is down, the fight is lost
    # proves: dungeon_crawler/t/battle_test.b :: threshold-grace raises the fallen
    # proves: dungeon_crawler/t/game_test.b :: no one is left at zero health
    # proves: dungeon_crawler/t/battle_test.b :: battle defeat

  Scenario: The party can run from a plain fight, but not from a boss
    Given a fast party faces a plain foe
    When the party tries to flee
    Then it can get away clean
    And against a boss the way is shut and the fight goes on
    # proves: dungeon_crawler/t/battle_test.b :: flee succeeds for a fast party
    # proves: dungeon_crawler/t/battle_test.b :: boss blocks flee

  Scenario: Winning pays out, and the last blow plays before the results
    Given a fight down to its last foe
    When the last foe falls to a hero's blow
    Then the blow and its effects play out on the fight screen first
    And only then do the results show the win, the gold and the experience
    And closing the results takes the party back to walking the floor
    # proves: dungeon_crawler/t/battle_test.b :: battle victory
    # proves: dungeon_crawler/t/battle_test.b :: victory gold
    # proves: dungeon_crawler/t/battle_test.b :: victory xp
    # proves: dungeon_crawler/t/app_test.b :: kill plays, results show, dismiss returns

  Scenario: Losing shows its own results, and closing them lands somewhere clean
    Given the whole party is down and the fight is lost
    When the defeat results are shown and then closed
    Then the game reloads the last save or falls back to the title, never a dead screen
    # proves: dungeon_crawler/t/app_test.b :: defeat results dismiss to a clean mode

  Scenario: Winning can earn a level, and closing the results offers the spend
    Given a hero near a level in a fight the party is winning
    When the win pays out enough experience to go up a level
    Then the results name the level gained and the hero holds points to spend
    And closing the results opens the level-up screen before walking on
    # proves: dungeon_crawler/t/rules_test.b :: level up
    # proves: dungeon_crawler/t/rules_test.b :: two points gained
    # proves: dungeon_crawler/t/app_test.b :: results with level-up spend and return

  Scenario: Each foe picks its mark by its own habit
    Given a foe that hunts the weakest, the strongest, or strikes at random
    When that foe takes its turn against a party of two or more
    Then it aims at the hero its habit says, not always the first in line
    # proves: NONE - no test drives a foe's weakest, strongest or random mark choice against a multi-hero party
