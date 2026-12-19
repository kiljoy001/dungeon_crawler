Feature: Loot and money
  What the party finds in chests and wins in fights becomes
  gold at the town counters.  Every price has a rule, and a
  party with empty pockets is told so, not quietly short-changed.

  Scenario: A chest with a named prize gives it once
    Given a chest in the dungeon that holds a salve
    When the party opens the chest
    Then one salve is added to the party's bag
    # proves: dungeon_crawler/t/game_test.b :: chest item
    # proves: dungeon_crawler/t/game_test.b :: salve added
    # proves: dungeon_crawler/t/game_test.b :: take chest

  Scenario: A chest with no set prize yields made loot
    Given a chest the dungeon placed with no named prize
    When the party opens it
    Then a fresh weapon, suit, or charm with a price of its own appears in the bag
    And the same good fortune can be found again on other floors and other journeys
    # proves: dungeon_crawler/t/game_test.b :: generated chest holds loot
    # proves: dungeon_crawler/t/game_test.b :: generated chest opens
    # proves: dungeon_crawler/t/game_test.b :: seed sweep chest loot
    # proves: dungeon_crawler/t/loot_test.b :: loot price
    # proves: dungeon_crawler/t/loot_test.b :: loot slot

  Scenario: An empty chest gives nothing
    Given a chest with nothing in it
    When the party opens it
    Then the party is refused and the bag stays as it was
    # proves: dungeon_crawler/t/game_test.b :: empty chest refused

  Scenario: The rumored strong monster pays its prize once
    Given a rumored prize said to be carried by a named, tougher monster leading a pack on its floor
    When the party wins the fight and that monster falls
    Then the rumored prize lands in the party's bag
    And the next fight on that floor has no such leader
    # proves: dungeon_crawler/t/game_test.b :: holder leads the pack
    # proves: dungeon_crawler/t/game_test.b :: holder is tougher than the pack
    # proves: dungeon_crawler/t/game_test.b :: killing the holder pays the item
    # proves: dungeon_crawler/t/game_test.b :: holder stays dead

  Scenario: A chest on the missing prize's own floor claims it
    Given a lost prize that sleeps on a known dungeon floor
    When the party opens a chest on that floor
    Then the prize itself is recovered and marked as claimed
    # proves: NONE - no test opens a chest through the vaultfall claim path

  Scenario: The merchant buys only a claimed prize
    Given a copy of a lost prize that was never claimed from its floor
    When the party offers it to the merchant in town
    Then the merchant ignores it and it stays in the bag
    When the party offers a prize that was claimed from its floor
    Then the merchant names it, takes it, and pays for it
    # proves: dungeon_crawler/t/talk_test.b :: merchant ignores an unclaimed relic
    # proves: dungeon_crawler/t/talk_test.b :: unclaimed relic stays in the bag
    # proves: dungeon_crawler/t/talk_test.b :: merchant names the relic
    # proves: dungeon_crawler/t/talk_test.b :: merchant took the relic
    # proves: dungeon_crawler/t/talk_test.b :: merchant paid for the relic

  Scenario: The keeper in the square rewards a return and names the next prize
    Given a claimed prize in the party's bag
    When the keeper in the square is asked
    Then the keeper names the returned prize and pays a reward
    When the keeper is asked again
    Then the keeper points to the next prize still out in the dungeon
    # proves: dungeon_crawler/t/talk_test.b :: keeper names the returned relic
    # proves: dungeon_crawler/t/talk_test.b :: keeper paid a reward
    # proves: dungeon_crawler/t/talk_test.b :: keeper then names the next relic out

  Scenario: Each shop keeps its own shelf
    Given the shops of the town
    When the party looks for a weapon or a suit of armour
    Then those belong to the smithy shelf
    When the party looks for a cure or a charm
    Then those belong to the relief stall shelf
    And every priced good in town belongs to some shelf
    # proves: dungeon_crawler/t/game_test.b :: weapons belong to the smith
    # proves: dungeon_crawler/t/game_test.b :: cures belong to the relief stall
    # proves: dungeon_crawler/t/game_test.b :: every sold item has a trade

  Scenario: Buying costs full price and selling pays half
    Given a party in town with gold in the purse
    When they buy a salve
    Then 10 gold leaves the purse and the salve is in the bag
    When they sell a salve back
    Then 5 gold comes back into the purse
    When they ask for something that does not exist or sell something they do not carry
    Then the trade is refused
    # proves: dungeon_crawler/t/game_test.b :: buy price
    # proves: dungeon_crawler/t/game_test.b :: sell price
    # proves: dungeon_crawler/t/game_test.b :: unknown item refused
    # proves: dungeon_crawler/t/game_test.b :: uncarried item refused

  Scenario: Buying with too little gold is refused
    Given a party whose purse cannot cover a shop price
    When they try to buy at the counter
    Then the sale is refused and no gold or goods change hands
    # proves: NONE - the not-enough-gold sale check has no test

  Scenario: The inn asks its price before it makes the party whole
    Given a hurt party with empty pockets at the inn
    When they ask to rest
    Then the rest is refused and they stay hurt
    Given a hurt party that can pay for the night
    When they rest at the inn
    Then their health and their magic are full again
    # proves: dungeon_crawler/t/game_test.b :: rest needs gold
    # proves: dungeon_crawler/t/game_test.b :: failed rest leaves hp
    # proves: dungeon_crawler/t/game_test.b :: rest heals hp
    # proves: dungeon_crawler/t/game_test.b :: rest restores magic

  Scenario: The guard at the gate trains the party for 15 gold
    Given a party in town with gold in the purse
    When they pay the guard at the north gate to train them
    Then 15 gold leaves the purse and the party earns experience
    # proves: dungeon_crawler/t/talk_test.b :: guard charges 15 gold
    # proves: dungeon_crawler/t/talk_test.b :: training grants xp
