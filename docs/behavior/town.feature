Feature: Town talk has a purpose
  Town folk say what their job knows: prices, directions,
  and work that pays.  Nobody recites the chronicle's years
  at a passer-by.

  Scenario: The keeper pays for relics and names the work
    Given a claimed relic in the party's bag
    When the keeper is asked
    Then the keeper says "Bring it back to me" and pays for it
    # proves: dungeon_crawler/t/talk_test.b :: Bring it back to me

  Scenario: Nobody recites the chronicle at the player
    Given the keeper or the villager in town
    When either of them talks
    Then their words carry town knowledge, not the words "In 40"
    # proves: dungeon_crawler/t/talk_test.b :: findsub(pt, "In 40") < 0

  Scenario: The inn rests the party for 8 gold
    Given a tired party at the inn with gold to spend
    When they rest
    Then rest costs 8 gold
    # proves: dungeon_crawler/t/game_test.b :: rest costs 8 gold
