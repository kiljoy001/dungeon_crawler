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

  Scenario: The fastest go first, by their stats alone
    Given the five callings as they first set out, and a foe
    When the turn order is set, whatever the dice would say
    Then each acts before anyone slower, and the order is the same every time
    And the wayfarer is the first of the heroes
    # proves: dungeon_crawler/t/battle_test.b :: the order is by speed, and the wayfarer's is the greatest

  Scenario: The first move is nearly always the party's
    Given a foe quicker than the party's fastest hero
    When a fight starts
    Then the fastest hero moves first, and the rest follow by speed
    And from the second round the order is by speed alone
    But a foe more than half again as quick as that hero moves before them
    And the might that makes a foe hard to beat does not make it quicker
    # proves: dungeon_crawler/t/battle_test.b :: a foe's might does not make it quick
    # proves: dungeon_crawler/t/battle_test.b :: a quicker foe does not take the first move
    # proves: dungeon_crawler/t/battle_test.b :: and is first by its speed from the second round
    # proves: dungeon_crawler/t/battle_test.b :: one far quicker does

  Scenario: No one is hurt out of turn
    Given a hero has acted and foes are next
    When the foes take their turns
    Then each turn is taken and shown by itself before the next
    And a hero's health changes only on the turn of the foe who is shown hurting them
    And no command is taken until it is a hero's turn again
    # proves: dungeon_crawler/t/flow_test.b :: and no one is hurt before it is
    # proves: dungeon_crawler/t/flow_test.b :: no command is taken on a foe's turn
    # proves: dungeon_crawler/t/app_test.b :: no one is hurt but on a turn that is shown

  Scenario: A move is shown on the monster it was aimed at
    Given several monsters on the stage
    When a hero strikes one that is not in the middle
    Then the blow, its number and the flinch are on that monster
    And one it beats stays until the blow has landed
    # proves: dungeon_crawler/t/app_test.b :: no one is hurt but on a turn that is shown
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: battle fx: a move lands on the monster it was aimed at

  Scenario: A bleeding or burning foe is seen to lose health
    Given a foe left bleeding by a blade
    When each of its next three turns begins
    Then it loses a twentieth of its whole health, and a boss half that
    And the loss is named and its number shown over it
    # proves: dungeon_crawler/t/battle_test.b :: a wound costs a foe health for three turns
    # proves: dungeon_crawler/t/battle_test.b :: and it is gone from its health

  Scenario: Agility dodges a monster's blows
    Given a monster of the hero's level with a physical move
    When it strikes at a hero with more agility than its own kind has
    Then each point more is a point in a hundred more to dodge it
    And no more than sixty blows in a hundred are dodged
    # proves: dungeon_crawler/t/battle_test.b :: a point of agility is a point of dodge
    # proves: dungeon_crawler/t/battle_test.b :: dodge stops at sixty in a hundred
    # proves: dungeon_crawler/t/battle_test.b :: agility does not dodge magic

  Scenario: A ward holds for three rounds
    Given a hero who casts a ward on themself or another
    When the turns after it are played
    Then it always takes, and takes a third off every blow
    And it is there for three turns of the one it is on, after the one it is cast in
    And that hero's card shows it with the turns left
    # proves: dungeon_crawler/t/battle_test.b :: a ward always takes on a friend
    # proves: dungeon_crawler/t/battle_test.b :: a ward on oneself holds three turns after
    # proves: dungeon_crawler/t/battle_test.b :: a ward takes a third off a blow
    # proves: dungeon_crawler/t/battleui_test.b :: a ward is shown on the hero's card

  Scenario: Enervation makes every kind of attack miss more
    Given monsters facing a Cantor
    When the Cantor sings Enervation and it takes hold
    Then for three turns what they strike, cast or sing is thirty in a hundred likelier to miss
    # proves: dungeon_crawler/t/battle_test.b :: enervation applied
    # proves: dungeon_crawler/t/battle_test.b :: enervated, a foe misses more with what is

  Scenario: Backlash is sung over a whole row
    Given foes in a front row and a back row
    When a Cantor sings Backlash or Great requiem at one of them
    Then it can take hold of every living foe in that one's row
    And the other row is left alone
    # proves: dungeon_crawler/t/battle_test.b :: backlash falls on the whole row
    # proves: dungeon_crawler/t/battle_test.b :: and not on the row behind

  Scenario: Backlash takes a share of the monster's health
    Given a monster under Backlash
    When it acts
    Then it loses a tenth of its whole health if it is of the Cantor's level
    And the share is a hundredth part larger for each level it has over the Cantor
    And the share is never under a tenth nor over six tenths
    # proves: dungeon_crawler/t/battle_test.b :: backlash takes a tenth at equal levels
    # proves: dungeon_crawler/t/battle_test.b :: and more from a foe of a higher level
    # proves: dungeon_crawler/t/battle_test.b :: and no less from one of a lower
    # proves: dungeon_crawler/t/rules_test.b :: never under a tenth
    # proves: dungeon_crawler/t/rules_test.b :: nor over six tenths

  Scenario: A trap's ambush ends like any other fight
    Given a trap that brings monsters
    When they are beaten and the results are read
    Then the party stands on the floor again
    # proves: dungeon_crawler/t/app_test.b :: a trap's ambush, won, goes back to the floor

  Scenario: Going on from the title after the party has fallen
    Given a party that fell, and the title chosen
    When CONTINUE is tapped there
    Then the last save is gone back to, not the fallen party
    # proves: dungeon_crawler/t/app_test.b :: continue after a fall wakes the saved party

  Scenario: One foe's blow hurts one hero
    Given every kind of foe against four heroes
    When it takes turn after turn
    Then no blow of its hurts more than one, unless the move is one that reaches them all
    # proves: dungeon_crawler/t/battle_test.b :: a foe's single blow hurts one hero

  Scenario: A skill that cannot be paid for stays on the list
    Given a hero with too little magic for a skill they know
    When the skills are listed
    Then it is there, dim, and says what is short
    And it can be used again once the pool is back
    # proves: dungeon_crawler/t/flow_test.b :: a move not paid for is still listed
    # proves: dungeon_crawler/t/flow_test.b :: it can be used once the pool is back

  Scenario: Picking a command, then a target, makes it happen
    Given it is a hero's turn
    When the player picks Attack and then taps a foe
    Then the attack lands or misses and the foe can lose health
    And control passes on to the next turn
    And backing out of target picking returns to the command list
    # proves: dungeon_crawler/t/flow_test.b :: attack target mode
    # proves: dungeon_crawler/t/flow_test.b :: attack resolved
    # proves: dungeon_crawler/t/flow_test.b :: attack hands the turn on
    # proves: dungeon_crawler/t/flow_test.b :: cancel target
    # proves: dungeon_crawler/t/battleui_test.b :: attack command

  Scenario: A monster keeps its health to itself, and its name until it is selected
    Given a fight with two monsters
    When the player has not yet picked a command
    Then no monster's name or health is on the screen
    And picking Attack names the monster that is selected, and only that one
    And a tap on the other monster selects and names it
    And a second tap on it makes the attack
    # proves: dungeon_crawler/t/battleui_test.b :: a hurt monster looks as a whole one does
    # proves: dungeon_crawler/t/battleui_test.b :: no monster is named before one is selected
    # proves: dungeon_crawler/t/battleui_test.b :: the selected monster alone is named
    # proves: dungeon_crawler/t/battleui_test.b :: the first tap only selects it
    # proves: dungeon_crawler/t/battleui_test.b :: the second tap chooses it

  Scenario: Monsters stand in two rows, and a weapon must clear the front one first
    Given a fight with a monster in the front row and one behind it
    When a hero aims a blade, or a weapon art done with one, at the back row
    Then the blow is refused, the turn is not used up, and the screen says the front row is in the way
    And a spell, a mind art, an arrow or a thrown boomerang can be aimed at either row
    And so can the plain attack of a staff, a wand, an orb, beads, a hand bell or a chime staff, whoever holds it
    And a hero's skills reach just as far as the weapon they are done with
    And once the front row has fallen anything can reach the back row
    And three or four monsters of one kind also stand in two rows
    # proves: dungeon_crawler/t/battle_test.b :: a blade does not reach the back row
    # proves: dungeon_crawler/t/battle_test.b :: nor does a weapon art
    # proves: dungeon_crawler/t/battle_test.b :: the blow at the back row is refused
    # proves: dungeon_crawler/t/battle_test.b :: a spell reaches every row
    # proves: dungeon_crawler/t/battle_test.b :: a mind art reaches every row
    # proves: dungeon_crawler/t/battle_test.b :: an arrow reaches the back row
    # proves: dungeon_crawler/t/battle_test.b :: what is cast from reaches the back row
    # proves: dungeon_crawler/t/battle_test.b :: and so does a skill done with it
    # proves: dungeon_crawler/t/battle_test.b :: nor does a skill done with it
    # proves: dungeon_crawler/t/battle_test.b :: what is struck with does not
    # proves: dungeon_crawler/t/battle_test.b :: with the front row down the back row is open
    # proves: dungeon_crawler/t/battle_test.b :: four of a kind stand two and two
    # proves: dungeon_crawler/t/battleui_test.b :: a tap on the back row says what is in the way

  Scenario: A choice the hero cannot pay for does not use up the turn
    Given a hero tries a spell with an empty magic pool
    When the spell is chosen
    Then the game says no and the same hero is still to act
    And a plain healing item likewise cannot be aimed at a downed ally
    # proves: dungeon_crawler/t/battle_test.b :: insufficient magic invalid
    # proves: dungeon_crawler/t/battle_test.b :: invalid action keeps turn
    # proves: dungeon_crawler/t/flow_test.b :: heal excludes downed ally
    # proves: dungeon_crawler/t/flow_test.b :: heal cannot target downed ally

  Scenario: Every skill a hero has can be chosen
    Given a hero with more skills than the panel has rows
    When the skills are listed in a fight
    Then each has a row of its own to tap, and the way back is still there
    # proves: dungeon_crawler/t/battleui_test.b :: more moves than the panel has rows each have one
    # proves: dungeon_crawler/t/battleui_test.b :: nor cover BACK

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

  Scenario: Heroes are seen in what they wear
    Given a party whose heroes wear armour, helms, gloves and boots
    When a fight begins
    Then each hero stands on the stage in the shapes and colours of those very things, over a suit of their own colour
    And a thing that was found looks like what it is, edged in the colour of its rarity
    # proves: dungeon_crawler/t/battle_test.b :: a hero is seen in what they wear
    # proves: dungeon_crawler/t/battle_test.b :: a found thing looks like what it is, by its rarity

  Scenario: Foes mind who hurts them and who heals
    Given a fight in which some heroes have dealt damage or healed
    When a foe chooses whom to go for
    Then half the time it goes by the habit of its kind: the weakest, the strongest or anyone
    And otherwise it goes for a hero by the threat they have made, a sturdier hero counting for more
    And every hero begins with threat by their health, so the first to strike is not the only one minded
    And threat fades by a quarter each round, and red marks on a portrait tell how much of the foes' eye is on it
    And the sturdiest hero standing draws most of the blows while on guard
    # proves: dungeon_crawler/t/battle_test.b :: a foe no one has troubled goes by its habit
    # proves: dungeon_crawler/t/battle_test.b :: half the time a foe goes for who has hurt it
    # proves: dungeon_crawler/t/battle_test.b :: the sturdier hero is minded more for the same
    # proves: dungeon_crawler/t/battle_test.b :: heroes alike are minded alike as a fight begins
    # proves: dungeon_crawler/t/battle_test.b :: threat fades by a quarter each round
    # proves: dungeon_crawler/t/battle_test.b :: half of what is healed is threat
    # proves: dungeon_crawler/t/battle_test.b :: the sturdiest hero, guarding, draws most of the blows
    # proves: dungeon_crawler/t/battle_test.b :: a lesser one guards only itself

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

  Scenario: A fallen hero stays down until something raises them
    Given an ally is down with no health left during a fight
    When a raise reaches that ally
    Then the ally stands again
    And an ally still down when the fight is won or fled stays in the party, and stays down
    And neither winning, training nor a salve gets them up, but a raising skill, a waking salt, a dawn cordial or a night at the inn does
    And if the whole party is down, the fight is lost
    # proves: dungeon_crawler/t/battle_test.b :: threshold-grace raises the fallen
    # proves: dungeon_crawler/t/battle_test.b :: victory does not raise the fallen
    # proves: dungeon_crawler/t/game_test.b :: the fallen stay in the party
    # proves: dungeon_crawler/t/game_test.b :: the fallen stay down after the fight
    # proves: dungeon_crawler/t/game_test.b :: training does not raise the fallen
    # proves: dungeon_crawler/t/game_test.b :: a salve does not raise the fallen
    # proves: dungeon_crawler/t/game_test.b :: a waking salt raises the fallen to a quarter of their health
    # proves: dungeon_crawler/t/game_test.b :: a dawn cordial raises the fallen to three fifths
    # proves: dungeon_crawler/t/game_test.b :: a night at the inn raises the fallen
    # proves: dungeon_crawler/t/game_test.b :: a party with no one standing is lost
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

  Scenario: Losing is a game over, and closing it lands somewhere clean
    Given the whole party is down and the fight is lost
    When the last blow has been shown
    Then a game over says where the party fell and who was in it, to a song of its own
    And it offers the last save, if there is one, and the title
    And a tap anywhere else does not close it
    # proves: dungeon_crawler/t/screen_test.b :: game over offers the last save and the title
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: battle fx: a lost party has a song of its own
    # proves: dungeon_crawler/t/app_test.b :: defeat results dismiss to a clean mode

  Scenario: Each floor has its own range of monster levels
    Given a floor of the vault and a party of any level
    When monsters meet them there
    Then each monster's level is within the floor's range, two higher for each floor down
    And a party that has outgrown a floor finds the same monsters a beginner does
    And the floor is no larger for them
    # proves: dungeon_crawler/t/battle_test.b :: each floor has its range of monster levels
    # proves: dungeon_crawler/t/game_test.b :: a floor's monsters are of its range, however strong the party
    # proves: dungeon_crawler/t/game_test.b :: and the floor is no larger for a veteran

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

  Scenario: Healing keeps up with health, and can be critical
    Given a healer and a hurt friend with far more health than either began with
    When the healer mends the friend
    Then a share of the friend's health comes back, more for a better healer
    And psycho's stat stands behind the heal's own, in what it mends and how often it is critical
    And a critical heal is half as much again and is announced
    # proves: dungeon_crawler/t/rules_test.b :: a first heal is no less than it was
    # proves: dungeon_crawler/t/rules_test.b :: a trained healer mends a good share of great health
    # proves: dungeon_crawler/t/rules_test.b :: psycho's stat stands behind a heal
    # proves: dungeon_crawler/t/rules_test.b :: a better healer has more critical heals
    # proves: dungeon_crawler/t/battle_test.b :: a critical heal is announced

  Scenario: A boomerang passes along a whole row and comes back
    Given two rows of two foes
    When the wayfarer throws a light boomerang at one of them
    Then everyone in that row can be hurt and no one in the other
    And it may be thrown over the front row
    And it finds a critical hit often, and a small one
    # proves: dungeon_crawler/t/battle_test.b :: a boomerang passes along the row, and no other
    # proves: dungeon_crawler/t/battle_test.b :: the light boomerang flies over the front row
    # proves: dungeon_crawler/t/battle_test.b :: a boomerang crits more often than knives
    # proves: dungeon_crawler/t/battle_test.b :: its crit is a small one

  Scenario: The heavy boomerang is the warden's
    Given a warden with a heavy boomerang and a wayfarer with a light one
    When each is judged for the weapons of their calling
    Then each is trained in their own and not in the other's
    And the heavy one takes either row, as the light one does
    # proves: dungeon_crawler/t/battle_test.b :: the heavy boomerang takes the front row
    # proves: dungeon_crawler/t/battle_test.b :: or flies over it to the back one
    # proves: dungeon_crawler/t/battle_test.b :: the heavy boomerang is the warden's
    # proves: dungeon_crawler/t/battle_test.b :: the light boomerang is the wayfarer's

  Scenario: Two heroes' skills meet
    Given a hero who has used a flame skill and no foe has acted since
    When another hero uses a wind skill
    Then both skills do their own work
    And one joint blow more falls on every foe in both rows
    And any rank of either skill will do
    # proves: dungeon_crawler/t/battle_test.b :: flame and wind meet, whatever their rank
    # proves: dungeon_crawler/t/battle_test.b :: the joint blow reaches every foe in both rows
    # proves: dungeon_crawler/t/battle_test.b :: a combination uses up the skills that made it

  Scenario: The skill list says what would be set off
    Given a skill already used that another would meet
    When the next hero opens the skill list
    Then the skill that would meet it names the combination
    # proves: dungeon_crawler/t/battle_test.b :: the menu knows what a skill would set off

  Scenario: A foe that acts parts them
    Given a hero who has used a skill that another would meet
    When a foe takes its turn before the second skill
    Then nothing is set off
    But a foe too stunned to act does not part them
    # proves: dungeon_crawler/t/battle_test.b :: a foe that acts between two skills parts them
    # proves: dungeon_crawler/t/battle_test.b :: a stunned foe does not part them

  Scenario: Three skills make the greatest combination
    Given flame, current and steel from three heroes in any order
    When no foe acts between them
    Then they make one blow greater than any two would
    And one hero alone cannot meet themself
    # proves: dungeon_crawler/t/battle_test.b :: three skills make the greatest of them
    # proves: dungeon_crawler/t/battle_test.b :: one hero alone cannot meet themself

  Scenario: Healers' work meets
    Given a mender who dresses the party's wounds
    When a warden lays hands on one of them next
    Then the whole party is healed once more
    # proves: dungeon_crawler/t/battle_test.b :: two healers' work meets
    # proves: dungeon_crawler/t/battle_test.b :: and reaches the whole party

  Scenario: Speed is agility, and a little psycho
    Given a hero's five stats
    When their speed is worked out
    Then a point of agility is worth five of charisma, which psycho runs on
    And strength, willpower and intelligence do not count
    # proves: dungeon_crawler/t/rules_test.b :: agility makes most of speed
    # proves: dungeon_crawler/t/rules_test.b :: psycho's stat makes a little
    # proves: dungeon_crawler/t/rules_test.b :: and no other stat makes any
