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
