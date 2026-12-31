Feature: Spells, hits, and places sound and look like themselves
  Every move lands with its own burst of light, and every
  place carries its own song. A hit shakes the view, and
  water and stone are made on the spot rather than pasted on.

  Scenario: Every ability has its own effect structure
    Given the party or a foe uses any named ability from the ability list
    When the move lands in a fight
    Then the move shows its own shapes, going their own way
    And no two abilities share them, and a greater form is not the lesser with more added
    And each kind of weapon has its own swing and its own effect
    And a strike of the body made with a bow in the hand is a shot, and with a boomerang a throw that comes home, each skill its own
    And a move that helps the party blooms over the party, not over the foe
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: moves: every skill, combination and weapon is shown in a way of its own
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: moves: what flies leaves the hand and comes to each in turn

  Scenario: Spell cloth bursts take a different shape for each kind of spell
    Given a plain hit, a fire spell, a magic spell, a healing spell, or a song spell lands
    When the burst of shining cloth appears over the target
    Then each kind uses its own shape, such as a ring, a swirl, a whip, or a canopy
    And none of them hangs like a plain upright banner
    And the burst fades in under a second
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: spell-vfx: triggerSpellCloth uses distinct non-banner NeDO shapes per spell type
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: ftype ${ftype} should not look like a vertical banner

  Scenario: Ready-made burst models carry the spell, and a missing model is skipped
    Given a hit, fire, magic, healing, wind, or song spell lands in a fight
    When the burst plays
    Then each kind shows its own ready-made shapes, growing as they fade
    And a fire burst still plays without its round centre piece when that model has not loaded yet
    And once the model has loaded, the round centre piece joins the fire burst
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: spell-vfx: FxBurstSystem maps spell types to pre-made effect models
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: burst grows and lives

  Scenario: A song spell throws a burst of musical notes
    Given a song spell lands on a foe
    When the burst plays
    Then eleven small notes fly up around the target, swaying and turning as they rise
    And the notes fade and are gone in about a second
    And a second burst pushes out the oldest notes when too many are on screen
    # proves: NONE - no automated test spawns the musical note burst, caps it, or fades it

  Scenario: A hit shakes the view and briefly freezes the fighters
    Given a weapon hit, a strong spell, or a guarded blow lands in a fight
    When the blow connects
    Then the view shakes, harder for a strong spell than for a plain hit
    And a guarded blow shakes the view only a little
    And the fighters freeze for a short moment while the shake runs
    And the shake eases off on its own instead of stopping all at once
    And foes that struck one after another shake the view one at a time, not all at once
    # proves: NONE - no automated test checks the shake amounts, the brief freeze, or the shake easing off

  Scenario: The title song is slow and loops through three parts
    Given the title screen is showing and sound has started
    When the title song plays
    Then the song moves slowly and feels open and spacious
    And the tune loops through three full parts before it repeats
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: fm-bgm: new title song, and changing screen cuts the old song
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: title song is slower and spacious
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: title song is a full 3-section loop

  Scenario: Changing the place cuts the old song and starts the new one
    Given the party moves between town, the trail, the caves, the flooded caves, the deep vault, and a fight
    When the new place arrives
    Then the old song fades out at once instead of ringing over the new place
    And a fresh song starts for the new place
    And a deep place with no song of its own falls back to the cave song
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: nes-bgm: scene kinds map to tracks and the track is readable
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: deep floors fall back to dungeon
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: track change fades the old bus out at once
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: new track starts a fresh bus

  Scenario: A boss has its own song, and a final form
    Given a fight against a boss
    When the fight opens
    Then the boss's song starts at once instead of the common battle song
    And below half the boss's health its final form takes over and stays
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: nes-bgm: a boss has its own song, and a final form
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: battle: a foe's digit tells its row and whether it is a boss
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: the boss's song opens the fight at once
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: under half its health, the final form

  Scenario: The songs come from the Mega Drive's own chips
    Given a browser that can run code on its audio thread
    When any of the game's songs plays
    Then each sound is made by emulated YM2612 and SN76489 chips, sample for sample
    And a busy game cannot make it stumble
    But a browser that cannot do so plays the same song on the plain voices
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: md-chip: the YM2612 matches a reference emulator, sample for sample
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: md-driver: the songs come out of the chips, in tune and in level
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: nes-bgm: the songs go to the chips, or to the plain voices without them

  Scenario: The level-up chime rises once on the victory screen
    Given a fight has just been won and the victory screen arrives
    When the victory screen is shown for the first time
    Then a rising chime of six bright notes plays, with the last note held longest
    And showing the same victory screen again does not play the chime a second time
    # proves: NONE - no automated test plays the level-up chime or checks that it plays only once

  Scenario: The celebration ends and the place song comes back
    Given a fight has ended and the party is back out in the world
    When the first world scene arrives after the fight
    Then a short celebration plays and ends
    And the song for the place the party is standing in starts again at once
    And the victory song does not keep looping over the world
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: victory music resume follows the current scene
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: the first scene back in the world restarts its own music
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: no fanfare timer: a cleared timer strands the victory loop

  Scenario: Opening a chest rings a rising chime and a golden burst
    Given the party stands on a floor with an unopened chest
    When the chest is opened and it leaves the floor plan
    Then a rising four-note chime rings, ending on a held high note
    And a small golden burst flashes just ahead of the party
    And the view gives a small shake
    # proves: NONE - no automated test opens a chest on screen or checks its chime, burst, or small shake

  Scenario: Water in the flooded caves ripples and the wet stone darkens
    Given the party enters the flooded caves
    When they look at the water and the stone beside it
    Then the water surface ripples and catches the light as they move
    And sunken flat stone in the water reads as water, not dry floor
    And stone low beside the water looks dark and wet, while stone higher up stays dry
    And away from the flooded caves, stone does not get the wet look at all
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: procedural-materials: WGSL library exposes triplanar, bump/normal, POM, water, and waterline
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: procedural-materials: Fresnel & cistern waterline wetness bounds
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: submerged flat cistern flagstone should upgrade to MAT_WATER (17)

  Scenario: Stone, wood, and metal are made in the shader, not pasted on
    Given walls, floors, doors, and fittings built from stone, flagstone, planks, or hammered metal
    When the player walks around them and looks from different sides
    Then the pattern follows the shape with no seams where faces meet
    And the facing side takes most of the pattern, so corners stay clean
    And mortar lines, plank grain, and metal dimples sit raised or sunk in the light
    And looking at a surface from straight on or from a shallow angle changes its shine the right way
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: procedural-materials: WGSL library exposes triplanar, bump/normal, POM, water, and waterline
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: procedural-materials: triplanarWeights normalize to 1 and favor dominant axis

  Scenario: The band fills in with the party
    Given a walker in the field whose party grows one member at a time
    When the overland song plays
    Then a lone walker hears the lead alone
    And the second member adds the bass, the third the harmony, and the fourth the drums
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: fm-bgm: field layers grow with the party, Phantasy Star III style

  Scenario: What is sealed on a floor is heard there
    Given a floor whose scene names its burden
    When the party walks it
    Then one song plays for as long as they are on it, and no other floor has it
    And it is the burden's where the burden belongs, or else the floor's own
    And a song a fight broke into goes on from the bar it was in
    And the burden is heard in the party's steps, and now and then from far off
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: burden songs: every burden has a song to walk to and one to fight to
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: music: one song to a floor, round and round, taken up again after a fight
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: burden sounds: steps, a fight's opening and far-off sounds are each burden's own

  Scenario: A fight's song is chosen by the odds
    Given the game has weighed both sides' health, blows and chances to hit
    When a fight begins, on any floor or on the trail
    Then an easy fight, an even one, one against the odds and one all but lost each open with a song of their own
    And the even one goes with the song of the place, and the others are in its key or near it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: burden songs: every burden has a song to walk to and one to fight to
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: music: one song to a floor, round and round, taken up again after a fight

  Scenario: The battle song changes as the fight turns
    Given a fight has started with its opening sting and the normal battle song
    When the odds turn well against the party
    Then a harder battle song, and near the end a dreadful one, takes over at the next bar line
    When the fight is all but won
    Then a battle song that cheers the party on takes over instead
    And a single blow or a little healing does not flip the song back
    And winning the fight still ends on the victory song
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: fm-bgm: the battle song changes as the fight turns, Phantasy Star III style
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: scenes feed party size, health and battle status to the music
