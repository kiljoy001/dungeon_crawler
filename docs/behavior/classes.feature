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

  Scenario: The Mender closes wounds and calls back the fallen
    Given a Mender standing beside a hurt friend
    When the Mender tends that friend
    Then the friend's health goes back up
    And a friend who has already fallen can be brought back standing
    # proves: dungeon_crawler/t/battle_test.b :: mend heals
    # proves: dungeon_crawler/t/battle_test.b :: mend restores health
    # proves: dungeon_crawler/t/battle_test.b :: threshold-grace raises the fallen

  Scenario: The party page lists only the chosen companion's own skills
    Given the player opens the party page for a Mender
    When the skill list on that page is read
    Then all three of the Mender's own skills are listed
    And no skill from any other calling is listed
    # proves: dungeon_crawler/t/screen_test.b :: all three Mender skills listed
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
    # proves: dungeon_crawler/t/screen_test.b :: hp bar under the details
    # proves: dungeon_crawler/t/screen_test.b :: pp bar inside the panel
    # proves: dungeon_crawler/t/screen_test.b :: party tab tap
