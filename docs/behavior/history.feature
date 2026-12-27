Feature: The chronicle belongs to the vanished ancient elves
  Every run rolls one chronicle from its seed.  The ancient
  elves held the deep first and vanished from it; the human
  ages are an inheritance kept badly.  Towns, keepers,
  shrines, and rumors all read this same record.

  Scenario: The first age is the elves, and they vanish
    Given a chronicle rolled from any run seed
    When the ages are read in order
    Then the first age is the ancient elves'
    And the elf age tells of the vanishing
    # proves: dungeon_crawler/t/history_test.b :: the first age is the ancient elves'
    # proves: dungeon_crawler/t/history_test.b :: the elf age tells of the vanishing

  Scenario: The first human age answers the elf seal
    Given the elves vanished in year 460
    When the first human sealer is called down in 520
    Then the first human age answers the elf seal
    # proves: dungeon_crawler/t/history_test.b :: the first human age answers the elf seal
    # proves: dungeon_crawler/t/history_test.b :: the elves vanished before the human ages

  Scenario: The town knows whose gate it stands on
    Given a party entering Threshold
    When the town line is read
    Then the town line names the ancient elves
    And every relic power the chronicle names is real
    # proves: dungeon_crawler/t/history_test.b :: town line names the ancient elves
    # proves: dungeon_crawler/t/history_test.b :: relic power is a real prefix affix

  Scenario: Each floor shows the burden its age sealed there
    Given a chronicle whose ages each sealed a burden at a place in the deep
    When the party comes down to a floor
    Then the floor shows the burden of the youngest age sealed at that place, on every level of it, sanctum too
    And a floor no age sealed shows the age as old as the floor is deep, the youngest near the top and the oldest at the bottom
    And the floor's scene names that burden, while the town's names none
    # proves: dungeon_crawler/t/history_test.b :: floor burden is the burden sealed there
    # proves: dungeon_crawler/t/history_test.b :: a generated floor keeps its place's burden
    # proves: dungeon_crawler/t/history_test.b :: a sanctum keeps its place's burden
    # proves: dungeon_crawler/t/history_test.b :: an unsealed first floor shows the youngest age
    # proves: dungeon_crawler/t/history_test.b :: an unsealed deep floor shows the oldest age
    # proves: dungeon_crawler/t/history_test.b :: unsealed floors change burden with depth
    # proves: dungeon_crawler/t/app_test.b :: a dungeon scene names one known burden
    # proves: dungeon_crawler/t/app_test.b :: the town scene names no burden

  Scenario: The signs on a floor tell one story of its burden
    Given a floor and the burden sealed there
    When the party reads the signs on its walls
    Then the first four are the parts of one story of that burden, out of four it has
    And the people in it have names of this run's, the same from sign to sign
    And the next floor of that burden tells another of its stories
    And the elves' floors have a story of their own
    # proves: dungeon_crawler/t/history_test.b :: a sign says something, with every name filled in
    # proves: dungeon_crawler/t/history_test.b :: a sign reads the same every time
    # proves: dungeon_crawler/t/history_test.b :: the elves' floors have a story of their own
    # proves: dungeon_crawler/t/history_test.b :: a floor's signs are parts and not copies
    # proves: dungeon_crawler/t/history_test.b :: each burden has four stories of four signs
    # proves: dungeon_crawler/t/history_test.b :: a hundred signs in all

  Scenario: Notices on the stair are posted by the age the floor belongs to
    Given a chronicle and a floor of one of its ages
    When the party reads a notice on that floor
    Then it reads the same every time it is read
    And it is one of the forms a keeper's stair has: the keeper's order, the town faction's notice, a crew's tally of who went down and who came up, a surveyor's plate, or an order with a later hand written under it
    And each order is a rule made against a sign of that age's burden
    And on the elves' floors it is ward-script, with a human gloss scratched under it
    # proves: dungeon_crawler/t/history_test.b :: a notice has something written on it
    # proves: dungeon_crawler/t/history_test.b :: a notice reads the same every time
    # proves: dungeon_crawler/t/history_test.b :: no chronicle, no notice
    # proves: dungeon_crawler/t/history_test.b :: a keeper's order names the keeper of the floor's seal
    # proves: dungeon_crawler/t/history_test.b :: the town's faction posts notices of its own
    # proves: dungeon_crawler/t/history_test.b :: a crew's tally counts who went down and who came up
    # proves: dungeon_crawler/t/history_test.b :: a surveyor's plate names the place, not its floor
    # proves: dungeon_crawler/t/history_test.b :: some orders have a later hand under them
    # proves: dungeon_crawler/t/history_test.b :: every notice is one of the keepers' forms
    # proves: dungeon_crawler/t/history_test.b :: the stair is not papered with one notice
    # proves: dungeon_crawler/t/history_test.b :: the elves' floors carry ward-script, not notices
