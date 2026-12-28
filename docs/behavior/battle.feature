Feature: Battles happen in a lit room, and the game comes back
  A fight borrows the Phantasy Star II view angle over our
  own biome floors.  Indoor stages are closed rooms, and
  leaving a fight restores the explore view whole.

  Scenario: Indoor battle stages are closed and lit
    Given a battle in the cistern, the vault, or the dungeon
    When the battle stage is built
    Then the room has a ceiling, not a void
    And lanterns hang over the enemy line within light reach
    And wall torches are drawn fixtures
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: indoor battle stages are closed rooms with light over the enemy line

  Scenario: Returning from a battle restores the explore view
    Given a fight that ends on any floor
    When the floor scene is written again
    Then the explore mesh replaces the battle stage
    And the viewport returns to explore size
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: a failed floor build does not strand the battle layout

  Scenario: What reaches several is shown on each
    Given a move that strikes a row or every monster
    When its turn is shown
    Then its effect plays on every monster it reached, each flinches, and each has its own damage over it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: battle fx: all a move reaches are struck, and the beaten dissolve

  Scenario: A beaten monster comes apart
    Given a blow that beats a monster
    When the blow has landed
    Then the monster dissolves from its feet up, with a sound of its own, and is gone
    And the next turn, or the results, wait until it is
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: then the beaten one goes, and it alone
    # proves: dungeon_crawler/appl/cmd/vaultfall.b :: the next turn does not wait for the fallen

  Scenario: What is on a fighter is told by icons
    Given effects on heroes and monsters
    When a battle is drawn
    Then each hero's are small icons beside the bars, with the turns they have left
    And a monster's are the same icons, large and named, in the upper left box, while it is the one selected
    # proves: dungeon_crawler/t/battleui_test.b :: a poisoned hero has the icon
    # proves: dungeon_crawler/t/battleui_test.b :: a monster's ills are not told until it is selected
    # proves: dungeon_crawler/t/battleui_test.b :: and then they are, by the same icon

  Scenario: Effects end with the fight
    Given heroes with effects on them
    When the battle is won, lost or fled
    Then none of them has an effect any more, though the fallen stay down
    # proves: dungeon_crawler/t/game_test.b :: an effect ends with the fight
    # proves: dungeon_crawler/t/game_test.b :: an effect ends with a lost fight

  Scenario: The heroes have their faces
    Given the classes' portraits
    When the party is drawn in battle, exploring, at its sheet or at its making
    Then each member has the face of its class, sent to the draw server once
    # proves: dungeon_crawler/t/battleui_test.b :: the mender's face in battle
    # proves: dungeon_crawler/t/battleui_test.b :: a face is sent to the draw server once
    # proves: dungeon_crawler/t/screen_test.b :: the mender's face is drawn
