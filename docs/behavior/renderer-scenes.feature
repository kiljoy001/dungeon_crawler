Feature: The renderer shows the right place, from the right seat
  Each screen the game sends becomes a place the player can
  read at a glance. The camera stays behind the party, and
  the figures on stage move like people walking, not sliding.

  Scenario: The title screen stays the title screen
    Given the game has just opened on its title screen
    When a scene arrives marked as the title
    Then the renderer keeps the title as the current screen
    And a first touch or click starts the title music
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: title music: first gesture starts the hymn and the module is cache-busted

  Scenario: Dungeon floors are built from their own part of the caves
    Given a floor in the upper caves, the flooded caves, or the deep vault
    When the floor plan is laid out for the screen
    Then each floor uses blocks that fit its own kind of cave
    And a battle floor keeps the same kind of cave as the floor it started on
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: dungeon-blocks: biomeFromKind, planDungeonBlocks, and pickBattleBlock cover all 3 biomes

  Scenario: A battle keeps the ground it started on
    Given a fight that starts on the trail, in the flooded caves, or in the deep vault
    When the battle stage is built
    Then trail fights stand on dirt under a line of trees
    And flooded fights stand beside the water channel
    And deep vault fights stand against the metal wall
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: battles keep our biome backdrops, not the borrowed grid void

  Scenario: The battle view puts party backs in front and foes far back
    Given a fight with the party facing a line of foes
    When the battle stage is placed
    Then the party stands in the foreground with backs to the viewer
    And the foe line stays centred and well back
    And each fighter faces the foe line
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: battle uses the Phantasy Star II framing
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: battle stands the party with backs to camera

  Scenario: A narrow window still shows the whole battle
    Given a battle on a narrow or wide window
    When the window size changes
    Then the camera pulls back and lifts so both lines fit
    And the outer party fighters stay on screen
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: battle camera frames party and enemies to the viewport

  Scenario: The camera glides behind the party until the player takes over
    Given the game is driving the view through a town, trail, or floor
    When the party steps forward, turns on the spot, or jumps to a far-off spot
    Then the camera glides smoothly to the new spot behind them
    And a far-off jump lands at once instead of sliding across the map
    And when the player drags on the scene, the player takes control and turns or tilts the view within limits
    And pressing R returns the view to its starting pose
    # proves: NONE - no automated test drives camera following, the far-jump snap, drag look, manual takeover, or the R reset pose

  Scenario: Town patrols walk their lanes at a walking pace
    Given folk walking the market avenue, the plaza, and the side streets in town
    When they walk to the end of a lane and turn around
    Then they keep a steady walking pace the whole way
    And their legs keep stepping at the turn instead of freezing mid-stride
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: walk-cycle: patrols move at walking speed, not a sprint
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: patrols walk at a constant speed and never collapse to bind pose

  Scenario: Walking feet plant, lift, and stay in their own lane
    Given a person or creature model walking on screen
    When each step lands
    Then the standing foot stays planted while the other foot swings through
    And each foot rolls from heel strike to toe-off
    And the feet stay in their own lanes instead of crossing over
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: walk-cycle: planted feet solved with two-bone IK in both builders
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: walk: every humanoid model articulates its feet (heel strike to toe-off)
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: walk: human feet stay in their lanes and arms swing fore-aft

  Scenario: Shop fronts in town look like the trade they serve
    Given the supply shop, the smithy, and the relief door in town
    When the town walls are built for the screen
    Then each doorway gets its own shop front
    And a trading stall down in the caves still reads as a stall, not a town shop front
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: specialized shop doors and the dungeon camp stall render

  Scenario: Town houses vary and the trail is edged with trees
    Given the player walks through town and then out onto the trail
    When the streets and the trail edge are built
    Then town houses show varied wall styles, roofs, and lit windows rather than one repeated box
    And the trail has no flat wall planes, only trees, bushes, and rocks edging the path
    And a thick ring of trees fills the woods beyond the trail so no blank field shows
    # proves: NONE - no automated test checks the four town house styles, window dressing, or the trail tree ring

  Scenario: A waystone and a deep portal look different for a reason
    Given a golden-ringed stone that leads out and a framed doorway that drops deeper
    When either one is built for the screen
    Then the waystone stands as a grey stone with a golden ring and no swirling doorway
    And the deep portal shows a swirling doorway in the colour its floor gives it
    And a tiny copy of the floor beyond glows inside the portal, readable from either side
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: the waystone is not dressed as a portal
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: the portal vortex wears its tint, not a hardcoded blue
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: the far-side miniature straddles the portal plane and glows

  Scenario: Party and foe models arrive on stage with their motion
    Given a battle or a town street that needs people and creatures on stage
    When each model is loaded for the screen
    Then its walk motion and skin are read from its model file
    And town folk use their proper town models, fetched fresh when the models change
    And party fighters are placed at their stage slots, turned to face the foes
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: models: the browser parser actually reads clips from a bin
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: mpfb: every town NPC model is MPFB-built and model fetches are cache-busted
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: party bone matrices use the party bake, not NPC fields
