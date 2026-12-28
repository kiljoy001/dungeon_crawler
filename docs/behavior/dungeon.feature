Feature: The dungeon shows what the map allows
  What a player sees in a passage must match what the game
  lets them do in it, and the view must never freeze while
  the game walks on.

  Scenario: A shrine is not a shop front
    Given a shrine cell in a generated dungeon floor
    When the floor is built for the screen
    Then the shrine stands as a stone altar under an arch
    And it has no door, window, signboard, or awning
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: the dungeon shrine is a shrine, not a shop front

  Scenario: Built arches match declared openings
    Given any of the 48 modular dungeon blocks
    When its openings are measured in the built mesh
    Then every declared socket is open in the geometry
    And every undeclared side is walled
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: dungeon-blocks: built arches match declared sockets on every block

  Scenario: A wandering leak cannot freeze the view
    Given a floor scene that reports a wandering leak
    When the scene mesh is built
    Then the leak column is drawn without throwing
    And a failed build clears the map key so the next scene retries
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: wandering leaks build without an out-of-scope seed
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: a failed floor build does not strand the battle layout

  Scenario: A door opens to a party that walks at it
    Given a shut door on the mouth of a room
    When the party faces it and walks forward
    Then the door swings open and stays open
    And backing into a shut door only bumps it
    # proves: dungeon_crawler/t/explore_test.b :: walking at a door opens it
    # proves: dungeon_crawler/t/explore_test.b :: backing into a door does not open it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: a door swings, a gate lifts and a wheel turns, each when it is opened

  Scenario: A ladder's gallery is worth the climb
    Given a floor with a ladder up to a gallery
    When the party climbs it
    Then its chests are behind a door with a keeper, or behind an iron gate
    And the gate's wheel is on the floor below, in reach on foot
    # proves: dungeon_crawler/t/dungeon_test.b :: every door, wheel and keeper is well placed
    # proves: dungeon_crawler/t/dungeon_test.b :: each gate has a wheel in reach

  Scenario: A maze never shuts a party in
    Given a floor that is a maze
    When every one-way door in it is counted as a wall
    Then every passage is still reached on foot
    And the hoard at its heart is reached only past its keeper
    # proves: dungeon_crawler/t/dungeon_test.b :: every maze is whole, and nobody can be shut in one

  Scenario: A maze misleads those who walk it
    Given a party in a maze
    When it goes through a one-way door, onto a spinner or into the dark
    Then the door has no handle on its far side
    And the spinner sets the party down facing elsewhere
    And nothing is mapped from the dark
    And the small map shows nothing at all, only the way the party faces
    # proves: dungeon_crawler/t/ui_test.b :: a maze has no map
    # proves: dungeon_crawler/t/explore_test.b :: it has no handle on the far side
    # proves: dungeon_crawler/t/explore_test.b :: a spinner turns the party each time
    # proves: dungeon_crawler/t/explore_test.b :: and maps nothing from it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: a maze's one-way door has its handle on the near side, and its dark stretch no torch
