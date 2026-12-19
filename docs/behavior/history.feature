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
