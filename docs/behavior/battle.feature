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
