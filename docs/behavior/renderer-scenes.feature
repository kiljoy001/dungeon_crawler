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

  Scenario: Those who walk about the town walk where the game says
    Given the game telling the view which cell each of them is in, a cell at a beat
    When they go down a street and round a corner
    Then they keep a walking pace, face the way they go, and do not stop between one cell and the next
    And their legs step as far as they have gone
    And a step of theirs does not build the town again
    When the party stops by one who stands
    Then they turn to look at it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town: those who walk about walk where the game says, at a walking pace

  Scenario: Walkers make way for the party
    Given someone walking a street the party is in
    When the two meet
    Then they move over to one side, pass with room between, and go back to their line
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town: a walker and the party do not go through each other

  Scenario: A door in town is a door
    Given the town's houses, shops and inn
    When they are drawn
    Then only a door the party can go in at is drawn as one, lit, painted, and broader than the windows beside it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town: only a door that opens is drawn as a door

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

  Scenario: The town's people and the party stand and walk as people do
    Given any person or two-legged monster of the game
    When they stand, or walk about
    Then their knees and elbows are bent, not hanging straight
    And a standing foot stays where it is on the ground
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: clips: nobody hangs from the ceiling: knees and elbows bend at rest

  Scenario: The notice board is drawn from a texture, not its corners' colours
    Given the town's notice board
    When it is built for the screen
    Then its papers and their writing come from the painted sheet
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: the notice board wears its baked texture

  Scenario: A stair up is a real flight of steps in the wall
    Given a wall with a stair up in it
    When the wall is built for the screen
    Then steps rise one behind the other into the rock, up to the light
    And that light is the sky's when the stair leads to the surface
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: a stair up is a flight of steps rising into the wall

  Scenario: A deep portal shows where it leads
    Given a framed doorway that drops deeper
    When it is built for the screen
    Then the deep portal shows a swirling doorway in the colour its floor gives it
    And a tiny copy of the floor beyond glows inside the portal, readable from either side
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

  Scenario: Rune-levers stand on the floor and the stair shows its seal
    Given a floor whose stair down is held shut by rune-levers
    When the floor is built for the screen
    Then each lever stands on a pedestal, its rune lit and its arm up while it sleeps
    And the stair is covered by two stone leaves with a rune stud for every lever, lit for each one still asleep
    When the party turns a lever
    Then its arm is thrown over the slot and its rune goes dark, moving while the party watches
    And the last lever swings the seal's leaves down into the pit
    And a lever already turned before the party arrives is simply shown turned
    And a lever, the seal opening, and a stair still sealed each have their own sound
    # proves: dungeon_crawler/t/app_test.b :: scene row lowers a turned lever and a found door
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: rune-levers are drawn, glow while they sleep, and seal the stair
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: mechanisms: a lever turns about its pivot, eased, and only when watched
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: moving scenery follows its bone, a climb can fade the view, and each has its sound

  Scenario: A secret door looks like the wall around it until it is found
    Given a stretch of wall that is secretly a door
    When it is built for the screen
    Then it is the same stone as the wall beside it, with no frame and no glint, only a hairline joint seen close up
    When the party finds it
    Then the stone sinks into the floor while the party watches, and the way through is open
    # proves: dungeon_crawler/t/app_test.b :: scene row lowers a turned lever and a found door
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: a secret door is wall to look at, and sinks away when found

  Scenario: Climbing a ladder is seen, not cut to
    Given a gallery joined to the floor below by a ladder
    When the floor is built for the screen
    Then the ladder on the floor below climbs to a hatch in the ceiling, and the gallery's ladder rises from a hatch in its floor
    When the party climbs
    Then the view steps to the ladder, rises toward the hatch and goes dark there
    And it comes back once the party is out of the other end's hatch, standing where the game put it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: mechanisms: a ladder's ends tell the gallery from the floor you enter by
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: mechanisms: a climb goes through the hatch in the dark and out at the far end
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: a ladder climbs to a ceiling hatch, and its gallery end rises from a floor hatch
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: moving scenery follows its bone, a climb can fade the view, and each has its sound

  Scenario: A floor is dressed for the burden sealed on it
    Given a floor whose scene names its burden
    When the floor is built for the screen
    Then its stone, its torches and its air take the burden's colour
    And its walls and floors carry the burden's own marks: the Rust Choir's organ pipes, rust and fallen bells; the Pale Brood's egg clutches and hanging threads; the Drowned Saint's standing water, votive candles and the Saint herself; the Ash Parliament's soot, ash drifts, embers and benches; the Hollow Engine's brass conduits, pistons and gears overhead; the Unlit Flock's roosts and watching eyes, with most torches cold
    And anything that stands tall stands against a wall, out of the way the party walks
    And a floor with no burden, and the surface, look as they always did
    And a battle on the floor keeps the floor's air
    And the widest floor, however it is dressed, stays inside the vertex budget
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: burdens: each burden dresses its floor its own way, and no burden leaves it as it was
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: burdens: the stone takes the burden's tint, and the Unlit Flock keeps it dark
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: burdens: every burden has its own air, set below ground only, and a battle keeps its floor's
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: burdens: the widest floor stays inside the vertex budget however it is dressed
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: a floor's burden reaches its mesh and rebuilds it when it changes

  Scenario: A burdened floor shows the signs its gospels name
    Given a floor whose scene names its burden
    When the party walks it
    Then the signs the chronicle tells of that burden happen there, each with its sound
    And the Rust Choir's pipes swell with light and sing when the party stands near, though no one struck them
    And the Pale Brood's litters huddle on the floor, run for a crack in the wall when the party comes, and are gone
    And the Drowned Saint's water stands higher the longer the party stays, and rain rises upward off the stones
    And ash falls on the Ash Parliament's floor with no fire lit
    And the Hollow Engine's gears all turn a tooth together when the party comes near one, and then rest
    And the Unlit Flock's torches go out as the party nears them, and burn again once it is well past
    And on the Unlit Flock's floor a man's shadow with no man walks on along the wall once it is seen, and is gone
    And the Drowned Saint, and the burned dead on the Ash Parliament's benches, turn their heads toward the party only while no one is looking at them
    And what an omen has done on a floor stays done when the floor's mesh is built again
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: omens: a bone can shrink a part about its pivot, and a part is in view only ahead
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: omens: the torch ahead goes out as the party nears it, and lights again once they are past
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: omens: a head turns toward the party only while nobody looks at it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: omens: the machine's gears all turn a tooth together, once, then rest
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: omens: the litter runs for the wall and is gone; the shadow walks only once it is seen
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: omens: the pipes swell and sing when the party stands near; the water creeps up while it stays
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: omens: every burden puts its own omens on its floor, their parts drawn on their bones
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: omens run every frame, dim the lights they put out, and each has its sound and motes

  Scenario: A notice is nailed to the wall with a candle to read it by
    Given a floor with a notice cell
    When the floor is built for the screen
    Then a written sheet is nailed to the wall beside the cell, facing the room, at reading height
    And a candle stub burns below it, and reading it is heard
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: a notice is nailed to the wall beside its cell, with a candle to read it by

  Scenario: The town is dressed for its trouble, and its board stands in the square
    Given the town, and the trouble its chronicle names
    When the town is built for the screen
    Then the trouble is there to see: the well's water grey and ash drifted on the walls and falling; stakes, pelts and claw marks at the north gate; one block burned black with its beams standing; the low street under water with sandbags; half the lamps, glass and light, burning blue; or the old stair in the square slabbed, chained and sealed
    And the wolves past the gate, and the voice under the slab, are heard when the party comes near, and again after a while
    And no two troubles look alike, the town without one is as it was, and only the town has one
    And the town board stands papered with notices on the wall south of its cell, the memorial stone beside it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town-trouble: each trouble dresses the town its own way, and the board stands in every town
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town-trouble: blue lamps burn blue, glass and light; wolves and the voice are heard; ash falls

  Scenario: A generated town is built where its places say
    Given a town the game generated, and the places its scene sends
    When the town is built for the screen
    Then each of its people stands at their place, and those who walk about are where the game has them
    And banners hang on the town wall either side of the gate and on the houses about the square, with the gate's hero banner, and the people wear their capes
    And its well is drawn on its own cell, and its troubles stand at its own places: the barn it names burned, its low street flooded
    And a town given no places still builds
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town: a generated town stands its people, hangs its cloth and dresses its troubles where its places say

  Scenario: A town is many houses, not one house repeated
    Given a town the game generated
    When the town is built for the screen
    Then each block of houses is split into houses of one to three cells, and every house cell belongs to one
    And each house has its own kind, its height of one, two or three storeys, its roof, hipped, ridged or steep, its tint and its shutters, and some a chimney
    And a house with a shop's, the inn's or the gate's door on it stands two storeys at least
    And next-door houses mostly differ, and where one stands over another its side wall rises above the lower roof
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town: its blocks are many houses, and no two neighbours need look alike

  Scenario: The buried works are drawn as halls of alloy under cold lamps
    Given a floor of the buried works
    When the floor, or a fight on it, is built for the screen
    Then its walls are alloy panels with rails, lit strips and dead screens, under pipe
    And only the works' own cold lamps light it, and no torch burns there
    And each lamp hangs by the wall it is set in
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: the buried works are halls of alloy under cold lamps, with no torch burning

  Scenario: Creatures are drawn as cel art over a painted world
    Given any scene with the party, townsfolk or monsters in it
    When it is drawn
    Then every creature is lit in two flat tones with a hard edge between, and ringed in a dark ink line two scene pixels wide
    And the ink shows only at the figure's edge, and fades into the fog with the figure
    And walls, ground, trees and the rest of the scenery keep their own graded light and carry no ink
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: renderer: creatures are cel-shaded in two tones and ringed in ink; scenery is not

  Scenario: The way into the vault is a broken lift
    Given the party at the end of the forest trail
    When they come to the way down
    Then it is the head of a lift shaft, rusted and overgrown with the forest's leaves, its doors jammed and its car at the bottom
    And wooden steps have been built down the shaft since, with no grass over them
    And the lamps over the door, one for each floor, are broken, and only the last still flickers
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: the way into the vault is a lift shaft, open to the bottom, with steps built down it
    # proves: dungeon_crawler/t/trail_test.b :: the vault's lift is come at from its front alone

  Scenario: A fight on the trail is fought under a moving sky
    Given a fight on the trail
    When the fight is built for the screen
    Then the open plain reaches to the horizon behind the enemy line, under a sky of banded cloud
    And the ground slides one way under the party while the clouds go the other way overhead, the near faster than the far
    And the enemy line stands still, and no banner hangs over the open plain
    And a fight under a roof keeps its back wall still
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: a trail fight is fought under a moving sky, the ground one way and the clouds the other

  Scenario: The lower pens are drawn as skin grown over alloy, lit by their vats
    Given a floor with a sealed door to the lower pens, and the pens behind it
    When the floor, the pens, or a fight in the pens is built for the screen
    Then the door is an alloy frame on the back wall, its leaves grown shut, an amber seam down the middle
    And the pens' walls are a veined skin over the old alloy, with the grates of empty pens and vats lit from within
    And the vats' amber lights the pens and the fights in them, each lamp by its wall, and no torch burns there
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: the lower pens are skin over alloy, lit by their vats, behind a sealed door

  Scenario: A hero strikes with what they hold, and the blow lands when the swing does
    Given a battle whose heroes each have a weapon equipped
    When one of them attacks
    Then the weapon is in their hand, of its own shape, and stays in it unless it is thrown
    And they step out whole toward the one they strike, draw back, and swing, thrust, shoot or cast as the weapon asks
    And the effect, the number and the shake come when the swing arrives and not before
    And a hero a monster strikes shows what it cost them, and flinches
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: attacks: a hero's limbs keep their length and the blow goes forward as it lands
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: attacks: who steps out to strike goes whole, and the blow waits for the swing
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: attacks: a hero holds what they have equipped

  Scenario: From one table to the next the picture sweeps over
    Given the party at the public house's bar
    When it sits down with a regular
    Then the regular's picture is drawn over the last from left to right, a column at a time
    And coming in from the street does not sweep
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: rooms: from one table to the next the picture sweeps over from the left

  Scenario: The town's houses stand in their quarter's style, under true roofs
    Given a town whose places name its quarters' styles
    When it is drawn
    Then each house has its quarter's walls and front
    And its roof slopes, covers the house whatever its shape, and hangs over it no further than its eaves
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town: each quarter is built in its own style, under roofs that fit its houses

  Scenario: The town is built of modelled fronts
    Given a town whose quarters have their styles
    When it is drawn once the town's models are in
    Then its houses, its wall and the shops, inn and public house have modelled fronts, each shop its own
    And the town stays inside what the renderer can hold, whichever style it is in
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town: every front and shop front is in the kit, and a town built of it stays inside the budget

  Scenario: The picture comes back when the browser drops the graphics device
    Given a game left on until the browser has dropped its graphics device
    When the player comes back to it
    Then another device is opened, tried for until there is one
    And the interface and the scene that was in view are drawn on it, with the game where it was
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: a graphics device the browser drops is opened again, and tried for until it comes
