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

  Scenario: A shopkeeper's advice is true
    Given the party at a shop's counter
    When a thing to wear or wield is chosen
    Then the keeper names the one in the party it betters most, by their own way of fighting, and what it is better than
    And says so when it is no better than what they all have, or when none of them is fit for it yet
    # proves: dungeon_crawler/t/game_test.b :: wherever they stand in the party
    # proves: dungeon_crawler/t/game_test.b :: what is worse than all they have is for nobody
    # proves: dungeon_crawler/t/game_test.b :: a spellsword is not told to put down their blade
    # proves: dungeon_crawler/t/keepers_test.b :: a keeper says whom a thing would better, and what it is better than
    # proves: dungeon_crawler/t/keepers_test.b :: and owns to it when it would better nobody

  Scenario: A shop's screen buys what its rows show and buys back what the party carries
    Given the party at a shop's counter
    Then the shop's rows are its own stock, one ware a row, and buying a row buys the ware on it
    When they press SELL
    Then the rows become what the party carries that has a price, whatever the shop stocks, and selling one pays half its price
    And BUY turns the rows back to the shop's own stock
    And a shop's buttons are buy, sell and leave; resting is the inn's, and the way to the dungeon is the town gate
    # proves: dungeon_crawler/t/screen_test.b :: a shop's rows show the items it sells, one a row
    # proves: dungeon_crawler/t/screen_test.b :: a shop does not show the catalog's other wares
    # proves: dungeon_crawler/t/screen_test.b :: town draws its sell list
    # proves: dungeon_crawler/t/screen_test.b :: a shop has only buy, sell and leave
    # proves: dungeon_crawler/t/app_test.b :: buying a shop's row buys the thing on that row
    # proves: dungeon_crawler/t/app_test.b :: the sell list starts with the bag's first thing of value
    # proves: dungeon_crawler/t/app_test.b :: a shop buys what the party carries, whatever it stocks
    # proves: dungeon_crawler/t/app_test.b :: and pays half its price
    # proves: dungeon_crawler/t/app_test.b :: BUY goes back to the shop's own stock

  Scenario: A shop's shelves run out and restock while the party is below
    Given a shop whose shelves were rolled when it restocked: two to six of each cure in town and one to three at a camp, one to three of plain gear and one or two of better
    When the party buys a row until its shelf is empty
    Then the row says it is sold out, and the shop sells no more of it and takes no gold
    And each row with stock says how many are left
    And an empty shelf stays empty through a save and a load, and one shop's shelf is not another's
    When the party comes back to town from below
    Then the shops have restocked, each shelf rolled anew, which walking about the town does not do
    # proves: dungeon_crawler/t/game_test.b :: buying empties the shelf
    # proves: dungeon_crawler/t/game_test.b :: an empty shelf sells no more
    # proves: dungeon_crawler/t/game_test.b :: and takes no gold for it
    # proves: dungeon_crawler/t/game_test.b :: a town shop sets out two to six of a cure
    # proves: dungeon_crawler/t/game_test.b :: a camp trader one to three
    # proves: dungeon_crawler/t/game_test.b :: every restock rolls a shelf within its range
    # proves: dungeon_crawler/t/game_test.b :: restocks roll different counts
    # proves: dungeon_crawler/t/game_test.b :: a deep shelf holds one or two of its best
    # proves: dungeon_crawler/t/game_test.b :: each camp keeps its own shelves
    # proves: dungeon_crawler/t/game_test.b :: another trade's shelf is its own
    # proves: dungeon_crawler/t/game_test.b :: the empty shelf stays empty after a load
    # proves: dungeon_crawler/t/game_test.b :: coming back from below, the shops have restocked
    # proves: dungeon_crawler/t/game_test.b :: a shelf does not restock without a trip below
    # proves: dungeon_crawler/t/save_test.b :: what left the shops' shelves is saved
    # proves: dungeon_crawler/t/app_test.b :: the shop sells a row until its shelf is empty
    # proves: dungeon_crawler/t/app_test.b :: then says it is sold out
    # proves: dungeon_crawler/t/screen_test.b :: a sold-out row says so
    # proves: dungeon_crawler/t/screen_test.b :: a row with stock says how many are left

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
    And coming in costs nothing until they choose to stay
    # proves: dungeon_crawler/t/app_test.b :: the inn asks before it takes the gold
    # proves: dungeon_crawler/t/keepers_test.b :: the innkeeper names the price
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

  Scenario: The deeper the shop, the better its gear
    Given the town's shops sell their trade's cures and plain gear
    When the party finds a camp trader below
    Then it sells cures, and the two best tiers of gear its floor allows: the next tier from three floors down, the best from six
    # proves: dungeon_crawler/t/game_test.b :: the town smith sells plain gear
    # proves: dungeon_crawler/t/game_test.b :: but not the better tiers
    # proves: dungeon_crawler/t/game_test.b :: a camp in town has no gear
    # proves: dungeon_crawler/t/game_test.b :: the town's best tier is plain
    # proves: dungeon_crawler/t/game_test.b :: three down the next
    # proves: dungeon_crawler/t/game_test.b :: six down the best
    # proves: dungeon_crawler/t/game_test.b :: and no better below
    # proves: dungeon_crawler/t/game_test.b :: a camp is as deep as its floor
    # proves: dungeon_crawler/t/game_test.b :: three floors down a camp sells the two best tiers it may
    # proves: dungeon_crawler/t/game_test.b :: but not the deep tier
    # proves: dungeon_crawler/t/game_test.b :: six floors down a camp sells the best gear
    # proves: dungeon_crawler/t/game_test.b :: and no longer the plain
    # proves: dungeon_crawler/t/game_test.b :: a camp always sells cures

  Scenario: There is gear for every place a hero can wear it
    Given the eight places: weapon, armour, helm, gloves, boots, charm, ring and amulet
    When gear is made for the vault
    Then each place has three types of gear, each leaning on different strengths but worth the same
    And each type comes in three qualities, each a base with its own name and worth more than the last
    And each can turn up as made loot
    And the defence of all that is worn is taken from every physical blow
    And a shop says what a thing worn gives
    # proves: dungeon_crawler/t/loot_test.b :: a slot has three types at every quality
    # proves: dungeon_crawler/t/loot_test.b :: types of one quality are worth the same
    # proves: dungeon_crawler/t/loot_test.b :: a better base is worth more
    # proves: dungeon_crawler/t/loot_test.b :: a slot is found as loot
    # proves: dungeon_crawler/t/game_test.b :: worn defence turns physical blows
    # proves: dungeon_crawler/t/screen_test.b :: a shop says what a thing worn gives

  Scenario: A long shelf has pages
    Given a shop with more wares than its rows
    When the party taps MORE
    Then the next page of wares is shown, and after the last page the first again
    # proves: dungeon_crawler/t/screen_test.b :: MORE turns the page
    # proves: dungeon_crawler/t/screen_test.b :: every ware of a long shelf can be seen and chosen

  Scenario: The two finer qualities ask for a trained stat
    Given a hero whose willpower is one short of what a ward plate asks
    When the hero tries to put it on, even with gear on that lends willpower
    Then it is refused, saying what it needs, and stays in the bag
    And with one more point trained it can be worn
    And plain gear can be worn by anyone, and made loot asks what its base asks
    # proves: dungeon_crawler/t/game_test.b :: finer gear takes training, and what gear lends does not count
    # proves: dungeon_crawler/t/game_test.b :: equip armor
    # proves: dungeon_crawler/t/loot_test.b :: anyone can wear plain gear
    # proves: dungeon_crawler/t/loot_test.b :: each finer base asks for one trained stat
    # proves: dungeon_crawler/t/loot_test.b :: made loot asks what its base asks
