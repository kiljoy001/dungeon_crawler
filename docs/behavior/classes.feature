Feature: Callings shape what each party companion can do
  Each companion takes one of five callings, and that calling sets their starting strength, their own list of skills, and the work they do best in a fight. As the party earns experience, companions gain levels, raise their stats, and open stronger skills that were locked before.

  Scenario: A new party can be built from five callings
    Given the player is making a party
    When the callings on offer are counted
    Then there are five callings to choose from
    # proves: dungeon_crawler/t/data_test.b :: five callings
    # proves: dungeon_crawler/t/data_test.b :: calling count

  Scenario: The Warden stands at the front with heavy cuts
    Given a Warden in the party
    When the Warden's own skills are listed
    Then the list holds the Warden's heavy cuts and party guard skills
    And it holds no other calling's skills
    # proves: dungeon_crawler/t/flow_test.b :: warden kit: cleave, sunder, ash-ward, iron-oath
    # proves: dungeon_crawler/t/flow_test.b :: warden sees no other calling's skills

  Scenario: The Wayfarer lands hard hits more often than the rest
    Given a Wayfarer and a Warden side by side
    When each one's chance of a hard hit is compared
    Then the Wayfarer's chance is the higher one
    # proves: dungeon_crawler/t/rules_test.b :: wayfarer crit chance leads
    # proves: dungeon_crawler/t/rules_test.b :: crit scales with agility and strength (wayfarer)

  Scenario: The Cantor works on minds and can be worn out
    Given a Cantor singing against a foe
    When the song drains the Cantor's inner pool to empty
    Then the Cantor is knocked out and must sit out a turn
    # proves: dungeon_crawler/t/battle_test.b :: pool drained
    # proves: dungeon_crawler/t/battle_test.b :: empty pool knocks you out

  Scenario: Every hero sets out dressed for it
    Given a new party
    When the run begins
    Then every hero has a weapon, a coat, a helm, gloves and boots on
    And what they wear counts in the health they start with
    # proves: dungeon_crawler/t/game_test.b :: every hero sets out in a full set
    # proves: dungeon_crawler/t/game_test.b :: what they wear counts in their first health

  Scenario: Levels harden heroes
    Given a hero who gains a level
    When their health is counted
    Then its most has grown by a tenth of their physical, and they have that much more of it
    And a level does not raise a fallen hero, nor harden a monster
    # proves: dungeon_crawler/t/rules_test.b :: ten levels give ten tenths of physical
    # proves: dungeon_crawler/t/rules_test.b :: and the health is gained with the level
    # proves: dungeon_crawler/t/rules_test.b :: but a level does not raise the fallen
    # proves: dungeon_crawler/t/battle_test.b :: levels harden heroes and not monsters

  Scenario: A caster trained in body fights with a weapon of their own
    Given an Arcwright with a blade, a Cantor with a bell-mace or a Mender with a censer
    When they have trained enough in physical
    Then they can strike with it through their own art, harder the more physical they have
    And they cannot without that weapon in hand, nor past the front row
    # proves: dungeon_crawler/t/battle_test.b :: and not without it
    # proves: dungeon_crawler/t/battle_test.b :: nor by one untrained in physical
    # proves: dungeon_crawler/t/battle_test.b :: a blade does not pass the front row

  Scenario: The bell-mace frightens and the censer breathes
    Given a Cantor swinging a bell-mace and a Mender swinging a censer
    When their blows land
    Then the bell-mace can leave fear
    And the censer does what its own smoke has in it: a burn, a poison, a little magic back, or nothing
    # proves: dungeon_crawler/t/battle_test.b :: a bell-mace's swing brings fear
    # proves: dungeon_crawler/t/battle_test.b :: a censer burns only if its smoke does
    # proves: dungeon_crawler/t/battle_test.b :: and poisons only if its smoke does
    # proves: dungeon_crawler/t/battle_test.b :: one with magic in it gives back six in a hundred when it hits, and no other does
    # proves: dungeon_crawler/t/battle_test.b :: a plain swing of it gives magic back too

  Scenario: No two censers are filled alike
    Given a censer found below or bought in town
    When it comes into the party's hands
    Then burning, poisoning and giving magic back are each in its smoke or not, and none is one way it can come
    And its words say which, and the game keeps it so
    # proves: dungeon_crawler/t/loot_test.b :: every mix of the three is found, and none of them
    # proves: dungeon_crawler/t/loot_test.b :: a censer says what its smoke does
    # proves: dungeon_crawler/t/game_test.b :: a censer bought is one of its own
    # proves: dungeon_crawler/t/game_test.b :: and each with its smoke

  Scenario: The Mender closes wounds and calls back the fallen
    Given a Mender standing beside a hurt friend
    When the Mender tends that friend
    Then the friend's health goes back up
    And a friend who has already fallen can be brought back standing
    # proves: dungeon_crawler/t/battle_test.b :: mend heals
    # proves: dungeon_crawler/t/battle_test.b :: mend restores health
    # proves: dungeon_crawler/t/battle_test.b :: threshold-grace raises the fallen

  Scenario: A strong-willed Warden raises the fallen with their own health
    Given a Warden trained to willpower 68 and a fallen friend
    When the Warden calls them to their feet, in a fight or out of one
    Then the friend stands with exactly the health the Warden gave up, and it costs psycho too
    And it cannot be used on one who stands, nor with the last of the Warden's health
    # proves: dungeon_crawler/t/game_test.b :: the warden's raise opens at willpower 68
    # proves: dungeon_crawler/t/game_test.b :: the warden raises the fallen outside a fight
    # proves: dungeon_crawler/t/game_test.b :: with exactly the health the warden gave up
    # proves: dungeon_crawler/t/battle_test.b :: the transfer raises the fallen
    # proves: dungeon_crawler/t/battle_test.b :: the transfer costs the warden that health
    # proves: dungeon_crawler/t/battle_test.b :: the transfer costs psycho
    # proves: dungeon_crawler/t/battle_test.b :: the transfer needs a downed ally
    # proves: dungeon_crawler/t/battle_test.b :: the last of one's health cannot be given

  Scenario: The Mender takes burning, bleeding and poison out of a friend
    Given a Mender whose turn it is, and a friend who is losing health turn by turn
    When the Mender draws it out, or with more will clears the whole party at once
    Then what does harm turn by turn is gone, and a ward is left as it was
    And no magic can be spent on someone with nothing to draw out
    # proves: dungeon_crawler/t/rules_test.b :: a cure takes the burning and the poison
    # proves: dungeon_crawler/t/rules_test.b :: and leaves the ward
    # proves: dungeon_crawler/t/battle_test.b :: there is nothing to draw out of the well
    # proves: dungeon_crawler/t/battle_test.b :: the poison is drawn out
    # proves: dungeon_crawler/t/battle_test.b :: doing it for everyone takes more will

  Scenario: Gear does not teach a skill
    Given a skill that asks for more of a stat than a hero has trained
    When the hero wears something that lends them the difference
    Then the skill is still locked until they have trained for it
    # proves: dungeon_crawler/t/rules_test.b :: gear does not teach a skill

  Scenario: The Mender heals outside a fight from the party page
    Given a party with a Mender, out of battle
    When the party page is opened on the Mender
    Then each technique usable outside a fight has a button with its price
    And a technique for one ally asks whom it is for, and nothing is spent before the choice
    And it heals as much and costs as much as it does in a fight, and the page says by how much
    And a technique for the whole line reaches every standing member at once, and the fallen are raised only by threshold grace
    And nothing is spent when no one needs it, when the price is not there, or when the Mender is down
    And a technique made for battle only stays in battle, and a calling with no field technique has no button
    # proves: dungeon_crawler/t/game_test.b :: a mender can mend outside a fight
    # proves: dungeon_crawler/t/game_test.b :: a warden has no technique to use outside a fight
    # proves: dungeon_crawler/t/game_test.b :: mend heals as much as it does in a fight
    # proves: dungeon_crawler/t/game_test.b :: mend costs its MP outside a fight
    # proves: dungeon_crawler/t/game_test.b :: a refused mend costs nothing
    # proves: dungeon_crawler/t/game_test.b :: mend cannot reach a fallen ally
    # proves: dungeon_crawler/t/game_test.b :: mend needs its MP
    # proves: dungeon_crawler/t/game_test.b :: a battle-only technique stays in battle
    # proves: dungeon_crawler/t/game_test.b :: field dressing tends the line
    # proves: dungeon_crawler/t/game_test.b :: field dressing does not raise the fallen
    # proves: dungeon_crawler/t/game_test.b :: threshold grace raises the fallen outside a fight
    # proves: dungeon_crawler/t/game_test.b :: a fallen mender mends no one
    # proves: dungeon_crawler/t/app_test.b :: the party screen asks whom mend is for
    # proves: dungeon_crawler/t/app_test.b :: nothing is cast before the target is chosen
    # proves: dungeon_crawler/t/app_test.b :: tapping the hurt ally mends them
    # proves: dungeon_crawler/t/app_test.b :: field dressing tends the whole line at once
    # proves: dungeon_crawler/t/app_test.b :: a warden's sheet has no technique button

  Scenario: The party page lists only the chosen companion's own skills
    Given the player opens the party page for a Mender
    When the skill list on that page is read
    Then all three of the Mender's own skills are listed
    And no skill from any other calling is listed
    # proves: dungeon_crawler/t/screen_test.b :: all of the Mender's skills are hers to list
    # proves: dungeon_crawler/t/screen_test.b :: no foreign class skills listed

  Scenario: A locked late skill opens when its stat is high enough
    Given a Mender whose will is still growing
    When the will reaches the mark the strongest healing skill asks for
    Then that skill joins the Mender's list
    And the same kind of late skill opens for other callings when their own main stat reaches its mark
    And the Arcwright's strongest spell opens when the mind reaches its mark
    # proves: dungeon_crawler/t/flow_test.b :: threshold-grace opens at willpower 30
    # proves: dungeon_crawler/t/flow_test.b :: throat-cut opens at agility 30
    # proves: dungeon_crawler/t/flow_test.b :: immolate opens at intelligence 30

  Scenario: Earning enough experience raises a level and grants points
    Given a new companion at the first level
    When the companion earns enough experience to cross the line
    Then the companion rises to the next level
    And the companion gains two points to spend
    # proves: dungeon_crawler/t/rules_test.b :: level up
    # proves: dungeon_crawler/t/rules_test.b :: two points gained

  Scenario: Spending a point raises a stat and grows the pools it feeds
    Given a companion with a point to spend
    When the player spends it on the body stat
    Then that stat goes up by one and the point is used up
    And the companion's top health grows with it
    # proves: dungeon_crawler/t/rules_test.b :: spend physical
    # proves: dungeon_crawler/t/rules_test.b :: max hp grew
    # proves: dungeon_crawler/t/rules_test.b :: point consumed

  Scenario: Points kept back at a new level are spent on the party page
    Given a companion who left the step-up screen with a point to spend
    When the player opens the party page and taps the + beside a stat
    Then that stat goes up by one and the point is used up
    # proves: dungeon_crawler/t/app_test.b :: a point kept back is spent on the party page
    # proves: dungeon_crawler/t/app_test.b :: with none left, nothing is raised
    # proves: dungeon_crawler/t/screen_test.b :: party stat + tap

  Scenario: Every special move is paid for
    Given any spell, technique or strike a hero or a monster can use
    When it is used
    Then it costs magic or psycho, and a strike of the body costs psycho
    And without the psycho the strike cannot be made, though a plain attack always can
    And a Warden's or a Wayfarer's plain attack that lands gives a little psycho back
    # proves: dungeon_crawler/t/content_test.b :: every move is paid for
    # proves: dungeon_crawler/t/battle_test.b :: a strike of the body needs psycho
    # proves: dungeon_crawler/t/battle_test.b :: and it costs it
    # proves: dungeon_crawler/t/battle_test.b :: a plain blow gives a fighter psycho back

  Scenario: Resolve turns part of what a monster pays for
    Given a hero with willpower and charisma
    When a monster hurts them with a move that costs it magic or psycho
    Then the harm is less by their resolve, a fifth of the two together in a hundred, up to forty
    # proves: dungeon_crawler/t/rules_test.b :: resolve is a fifth of willpower and charisma, in a hundred
    # proves: dungeon_crawler/t/rules_test.b :: and stops at forty
    # proves: dungeon_crawler/t/battle_test.b :: resolve takes from what a foe pays for

  Scenario: A stat cannot be raised past its cap
    Given a companion whose body stat is already at the cap
    When the player tries to spend another point on it
    Then the spend is refused and the point stays unspent
    # proves: dungeon_crawler/t/rules_test.b :: stat cap

  Scenario: Health and the two inner pools start full and never pass their tops
    Given a brand new Warden
    When the companion's pools are read
    Then health and both inner pools sit at their tops
    And a pool pushed past its top is pulled back to that top
    # proves: dungeon_crawler/t/rules_test.b :: current hp at max
    # proves: dungeon_crawler/t/rules_test.b :: hp clamped to equipped max
    # proves: dungeon_crawler/t/rules_test.b :: magic clamped to equipped max

  Scenario: The party page shows level, stats and all three pools
    Given the player opens the party page for one companion
    When the companion's details are shown
    Then the health bar sits under the companion's details with the other two pool bars below it
    And each companion can be picked from their own tab at the top
    And the stats are named in full, with speed, guile and resolve below them, and gear is left to the bag
    # proves: dungeon_crawler/t/screen_test.b :: hp bar under the details
    # proves: dungeon_crawler/t/screen_test.b :: pp bar inside the panel
    # proves: dungeon_crawler/t/screen_test.b :: party tab tap

  Scenario: A hero can grow to level one hundred, and the monsters with the floors
    Given a hero at level one
    When enough is learned for ninety-nine more levels
    Then the hero is level one hundred, with two points to train for each, and goes no further
    And training raises a stat as far as ninety-nine, and gear can take it further
    And monsters are harder on each deeper floor, whatever the level of the party
    # proves: dungeon_crawler/t/rules_test.b :: a hero can reach level 100
    # proves: dungeon_crawler/t/rules_test.b :: two points for each level
    # proves: dungeon_crawler/t/rules_test.b :: and no further
    # proves: dungeon_crawler/t/rules_test.b :: training goes to 99
    # proves: dungeon_crawler/t/battle_test.b :: a grown monster is stronger and pays more
    # proves: dungeon_crawler/t/battle_test.b :: each floor has its range of monster levels

  Scenario: Every calling learns new skills for as long as it grows
    Given a hero of any calling
    When points are trained into the calling's first stat or its second
    Then new skills or stronger forms of old ones keep coming, to the end of both
    And a stronger form takes the place of the one before it in the list
    And the level-up screen says which skill each stat brings next
    And the second path is another part to play: mending for warden and wayfarer,
      wards for arcwright, hymns for cantor, flame for mender
    # proves: dungeon_crawler/t/battle_test.b :: and gives its place when it is learned
    # proves: dungeon_crawler/t/battle_test.b :: a skill stays while its next form is out of reach
    # proves: dungeon_crawler/t/battle_test.b :: warden and wayfarer can mend a friend, in a fight or out
    # proves: dungeon_crawler/t/battle_test.b :: a wide swing meets the front row and not the back
    # proves: dungeon_crawler/t/battle_test.b :: a skill not learned cannot be used
