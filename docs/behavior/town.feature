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
    And their bars on the screen are full again at once
    # proves: dungeon_crawler/t/game_test.b :: rest costs 8 gold
    # proves: dungeon_crawler/t/app_test.b :: a night at the inn shows on the party's bars

  Scenario: The town board's notices are read in turn
    Given a chronicle and its town, with the board in the square
    When the party, with the board's work answered, walks up to the board again and again
    Then it reads, in turn, the faction's circular, the faction's order on the town's trouble, the missing last seen at the stair, the year's tally of parties gone down and come up, and the memorial stone of the keepers
    And then the first again
    And the missing are the same names every time, none named twice and none a keeper's name
    And the tally chalks the party's own last, by its leader's name, once it has walked a floor of the dungeon
    And the memorial stone names every keeper of the seals, the elves first
    # proves: dungeon_crawler/t/history_test.b :: the board's first notice is the faction's circular
    # proves: dungeon_crawler/t/history_test.b :: the faction posts its order on the town's trouble
    # proves: dungeon_crawler/t/history_test.b :: the board lists the missing
    # proves: dungeon_crawler/t/history_test.b :: the missing are the same names each time
    # proves: dungeon_crawler/t/history_test.b :: none of the missing is a keeper
    # proves: dungeon_crawler/t/history_test.b :: the board keeps the year's tally
    # proves: dungeon_crawler/t/history_test.b :: a party that has walked no floors is not on it
    # proves: dungeon_crawler/t/history_test.b :: a party that has been down is chalked last
    # proves: dungeon_crawler/t/history_test.b :: the memorial stone names every keeper
    # proves: dungeon_crawler/t/history_test.b :: the board's notices come round again
    # proves: dungeon_crawler/t/history_test.b :: no chronicle, no board
    # proves: dungeon_crawler/t/explore_test.b :: walking up to the town board reads it
    # proves: dungeon_crawler/t/explore_test.b :: and the party stands before it
    # proves: dungeon_crawler/t/app_test.b :: the town has its board
    # proves: dungeon_crawler/t/app_test.b :: the board's first notice is read first
    # proves: dungeon_crawler/t/app_test.b :: and the next one after it

  Scenario: The town's trouble is named on the town's scene
    Given a chronicle whose town has one of the six troubles
    When the town is drawn
    Then its scene names the trouble, as a slug
    And towns of other chronicles have other troubles
    And a scene line that is not a short lower-case slug is ignored, and a new kind of scene clears it
    # proves: dungeon_crawler/t/history_test.b :: the town's trouble has its name
    # proves: dungeon_crawler/t/history_test.b :: no chronicle, no trouble
    # proves: dungeon_crawler/t/history_test.b :: towns have different troubles
    # proves: dungeon_crawler/t/app_test.b :: the town scene names the town's trouble
    # proves: disvm-sharp/Draw9.Tests/SceneBurdenTests.cs :: TownSceneCarriesItsTrouble
    # proves: disvm-sharp/Draw9.Tests/SceneBurdenTests.cs :: AMalformedTroubleIsIgnored

  Scenario: Each run's town is laid out from its seed
    Given a run's seed
    When its town is made
    Then it is a walled town of blocks of houses between lanes, the gate in the north wall, the stair on the south street, and a square on the line between them
    And it has one each of the shop, the arms dealer, the shrine, and the inn, each door against a house, and the board free-standing in the square, where it shuts no street
    And every street is reached from the stair, and the catalog's own town check passes it
    And the same seed makes the same town, other seeds other towns, of more than one size
    And it says where its people stand, two guards at the gate, the merchant by the shop, the villager by the inn, the keeper in the square, none on another's cell or on the old stair
    And it says where its well, tithe barn, old stair, square and low street are, each where it belongs
    # proves: dungeon_crawler/t/town_test.b :: every town is whole, its doors usable and its places where they belong
    # proves: dungeon_crawler/t/town_test.b :: towns differ from seed to seed
    # proves: dungeon_crawler/t/town_test.b :: towns differ in size
    # proves: dungeon_crawler/t/town_test.b :: the run's town is its seed's town
    # proves: dungeon_crawler/t/town_test.b :: the party comes into town on the stair
    # proves: dungeon_crawler/t/game_test.b :: town entrance is the stair
    # proves: dungeon_crawler/t/game_test.b :: town shop door
    # proves: dungeon_crawler/t/game_test.b :: stepping on the inn rests
    # proves: dungeon_crawler/t/game_test.b :: town x kept

  Scenario: It is plain who in town can be talked to
    Given one of the town's people a few steps down an open street
    Then a speech mark hangs over their head, and none is seen through a house
    When the party is a step from them
    Then the middle button says TALK and a banner gives their name
    # proves: dungeon_crawler/t/ui_test.b :: someone ahead can be talked to, and the button says so
    # proves: dungeon_crawler/t/ui_test.b :: the banner says who and how
    # proves: dungeon_crawler/t/ui_test.b :: a tap on TALK talks, and does not walk into them
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: town: those who can be talked to have a speech mark, in plain sight only

  Scenario: Talk in town is the party's to start, with whoever stands within a step
    Given a run's town and the places its streets give its people
    When the party walks the streets, even up to one of them
    Then no one starts talking, and the town rolls no meetings
    When the party presses talk standing on one of their places or a step beside it
    Then the merchant, the villager, the keeper and the guard each answer at their own place
    And from two steps off, or from a corner of the town, no one answers, and nothing is told
    And a talk by the shop is recorded under the merchant's name
    # proves: dungeon_crawler/t/talk_test.b :: the town rolls no meetings
    # proves: dungeon_crawler/t/talk_test.b :: and has no townfolk encounters
    # proves: dungeon_crawler/t/talk_test.b :: a step in town starts no talk
    # proves: dungeon_crawler/t/talk_test.b :: walking up to the merchant starts no talk
    # proves: dungeon_crawler/t/talk_test.b :: no one answers out of earshot
    # proves: dungeon_crawler/t/talk_test.b :: pressing talk by a townsperson starts a rumor
    # proves: dungeon_crawler/t/talk_test.b :: a step beside the merchant is close enough to talk
    # proves: dungeon_crawler/t/talk_test.b :: two steps off the merchant does not hear
    # proves: dungeon_crawler/t/talk_test.b :: from a corner no one answers
    # proves: dungeon_crawler/t/game_test.b :: no one in town walks up to the party
    # proves: dungeon_crawler/t/talk_test.b :: talk by the shop is the merchant
    # proves: dungeon_crawler/t/talk_test.b :: talk by the inn is the villager
    # proves: dungeon_crawler/t/talk_test.b :: talk in the square is the keeper
    # proves: dungeon_crawler/t/talk_test.b :: talk at the gate is the guard
    # proves: dungeon_crawler/t/talk_test.b :: shop rumor is the merchant's

  Scenario: The town's scene says where its people and landmarks stand
    Given the town's scene
    When it is written for the screen
    Then it carries a place line for each of the town's people and landmarks
    And the web view keeps them, ignores a malformed one, keeps no more than its limit, and forgets them with a new kind of scene
    # proves: dungeon_crawler/t/app_test.b :: the town scene says where its people and landmarks stand
    # proves: disvm-sharp/Draw9.Tests/SceneBurdenTests.cs :: TownSceneSaysWhereItsPlacesAre
    # proves: disvm-sharp/Draw9.Tests/SceneBurdenTests.cs :: AMalformedPlaceIsIgnored
    # proves: disvm-sharp/Draw9.Tests/SceneBurdenTests.cs :: ASceneKeepsNoMoreThanItsPlaces

  Scenario: No one is walked through
    Given the town's people where they stand
    When the party walks, backs or sidesteps into one of them
    Then it stops, and is told who is there and how to talk to them
    And no one stands where they would shut a street
    # proves: dungeon_crawler/t/town_test.b :: no one walks through the keeper
    # proves: dungeon_crawler/t/town_test.b :: its people shut a street

  Scenario: The party is told where to go
    Given a party in town, on the trail or in the dungeon
    When it stands or turns
    Then the card beside the map names what it is after, the gate, the Vault's stair or the way down, and which way it lies
    And a stair not yet seen is not given away
    # proves: dungeon_crawler/t/ui_test.b :: in town the party is after the gate
    # proves: dungeon_crawler/t/ui_test.b :: and is told which way it is
    # proves: dungeon_crawler/t/ui_test.b :: on the trail it is after the stair
    # proves: dungeon_crawler/t/ui_test.b :: below, a stair not yet seen is not given away

  Scenario: The town board is easy to find
    Given a run's town
    When the party comes up from the stair
    Then the board stands in the square by the street, its notices turned to the stair, a lantern lit on each post
    And it is on the map in a colour of its own
    And it is read by walking up to it, or by pressing E before it
    And each shop's door is named as a shop's, the relief stall's too
    # proves: dungeon_crawler/t/app_test.b :: facing the board, E reads it too
    # proves: dungeon_crawler/t/ui_test.b :: and so is the relief stall's
    # proves: dungeon_crawler/t/town_test.b :: the board is not in the square
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: its notices face the stair
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: with two lanterns of its own

  Scenario: The board gives work, and the work is in the dungeon
    Given the board's three pieces of work: a named beast to hunt, a lost thing to bring back, a missing person to find
    When the party takes one
    Then it is on the floor the board named, in reach of the way in
    And a hunt is a fight with the beast by its name, stronger than its kin
    And a lost thing or person is found by walking to it
    And the board pays the gold it said and a piece of gear, once
    And after another trip the board has other work
    And quests are kept in the save, and a floor with one is made again the same
    # proves: dungeon_crawler/t/dungeon_test.b :: a quest taken is on its floor
    # proves: dungeon_crawler/t/dungeon_test.b :: in reach of the way in
    # proves: dungeon_crawler/t/dungeon_test.b :: the beast has the board's name for it
    # proves: dungeon_crawler/t/dungeon_test.b :: a lost thing or person is found by walking to it
    # proves: dungeon_crawler/t/dungeon_test.b :: and pays once
    # proves: dungeon_crawler/t/dungeon_test.b :: after another trip the board has new work
    # proves: dungeon_crawler/t/dungeon_test.b :: the floor of a done quest is made again the same
    # proves: dungeon_crawler/t/save_test.b :: a quest comes back as it was
    # proves: dungeon_crawler/t/app_test.b :: each is taken by saying yes
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: quests: what the board sends the party after is on the floor to be seen

  Scenario: A shop's door opens straight on its counter
    Given a party in the street
    When they step to a shop's door, or the inn's
    Then they see a picture of the room with its keeper behind the counter
    And the wares are in a window at the left and the keeper's words along the foot
    And they have not left the street, which is as it was when they go
    And the shops have a song of their own, as do the camp traders and the inn
    # proves: dungeon_crawler/t/app_test.b :: a door opens on its own counter
    # proves: dungeon_crawler/t/app_test.b :: and the keeper speaks first
    # proves: dungeon_crawler/t/app_test.b :: the party has not left the street
    # proves: dungeon_crawler/t/screen_test.b :: the wares leave the keeper in view
    # proves: dungeon_crawler/t/game_test.b :: a camp's shelf is its floor's, from the door too
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: rooms: the shops have music of their own, and all of its band
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: rooms: a counter is a picture of its room, the keeper always in it
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: rooms: a shop is shown full width and the street is as it was after

  Scenario: Whoever keeps a shop is seen across the counter, and speaks
    Given a party at a shop
    When they come in, look at a thing, buy, sell, or have too little gold
    Then the shop's own keeper is shown by name and says something to the point
    And of a thing to wear, who in the party could use it, or that none of them can yet
    And they see when a hero is down or badly hurt
    And no one is behind a counter and out in the street as well
    And no shop in town opens with an empty shelf
    # proves: dungeon_crawler/t/game_test.b :: every shop in town has something to sell
    # proves: dungeon_crawler/t/keepers_test.b :: each shop has its own keeper
    # proves: dungeon_crawler/t/keepers_test.b :: no one is behind a counter and out in the street as well
    # proves: dungeon_crawler/t/keepers_test.b :: a keeper says whom a thing would better, and what it is better than
    # proves: dungeon_crawler/t/keepers_test.b :: and does not say so of one who cannot
    # proves: dungeon_crawler/t/keepers_test.b :: a keeper sees who is down
    # proves: dungeon_crawler/t/keepers_test.b :: no two keepers say the same thing
    # proves: dungeon_crawler/t/keepers_test.b :: the innkeeper knows who has paid

  Scenario: The public house has its regulars, and they talk
    Given the public house, the Low Lantern, open in every town
    When the party goes in on any day
    Then three or four of its five regulars are at the tables, and which of them changes with the day
    And sitting down with one is free, and now and then a tale is overheard for nothing
    And a round costs gold and buys a tale, two a visit at most, and is not paid for when there is nothing left to tell
    # proves: dungeon_crawler/t/pub_test.b :: three or four regulars are in on any day
    # proves: dungeon_crawler/t/pub_test.b :: a round is paid for only when it buys a tale, and only two a visit
    # proves: dungeon_crawler/t/pub_test.b :: now and then one is overheard for nothing
    # proves: dungeon_crawler/t/pub_test.b :: nothing is told twice
    # proves: dungeon_crawler/t/pub_test.b :: no gold, no round
    # proves: dungeon_crawler/t/app_test.b :: an evening at the public house, by its buttons

  Scenario: The tales are of heroes' deeds, the player's own among them
    Given a party that fell, won or fled, and the news of other parties of these days
    When a regular tells a tale
    Then it may be of a victory, a death, a flight or a hoard, each with its leader, foe, floor and prize
    And the news of a day is the same however often it is asked
    And the singer has heard what became of the player's own party
    # proves: dungeon_crawler/t/pub_test.b :: every party in the news has a leader, a foe, a floor and a prize
    # proves: dungeon_crawler/t/pub_test.b :: the news of a day is the same however often it is asked
    # proves: dungeon_crawler/t/pub_test.b :: the singer has heard what became of the party

  Scenario: A tale of treasure can be followed, and the gambler lies
    Given two tales of what a party left on a floor, one of them the gambler's lie
    When the party goes to the places they told of
    Then the true one's prize is found there, once, and some gold with it
    And the false one's place is bare
    And the same dungeon keeps those places where they were, and the next has neither
    # proves: dungeon_crawler/t/pub_test.b :: only the gambler lies, and not always
    # proves: dungeon_crawler/t/pub_test.b :: the true one's prize is in the bag
    # proves: dungeon_crawler/t/pub_test.b :: one true, one not
    # proves: dungeon_crawler/t/pub_test.b :: the same dungeon keeps the places where they were

  Scenario: A drink gives back magic and psycho, and slows the drinker
    Given a drink from the public house in the party's bag
    When a hero drinks it
    Then magic and psycho come back, and the drink's own effect stays on the drinker
    And saving and loading does not sober them, but a night's sleep does
    And nothing is poured into the fallen
    # proves: dungeon_crawler/t/pub_test.b :: and gives back magic and psycho
    # proves: dungeon_crawler/t/pub_test.b :: and slows the drinker
    # proves: dungeon_crawler/t/pub_test.b :: a saved game does not sober them up
    # proves: dungeon_crawler/t/pub_test.b :: a night's sleep does
    # proves: dungeon_crawler/t/pub_test.b :: nothing is poured into the fallen

  Scenario: Each quarter is built as its history left it
    Given a town and the chronicle of what happened to it
    When the town is laid out
    Then its square is of stone and each quarter has a style of its own, with the reason in the history
    And another history builds another town
    # proves: dungeon_crawler/t/pub_test.b :: every quarter of a town is built its own way, and the square of stone
    # proves: dungeon_crawler/t/pub_test.b :: and its history says why
    # proves: dungeon_crawler/t/pub_test.b :: another history builds another town

  Scenario: Those who walk about the town are somebody
    Given a run's town, and five of its six trades out in the street: a lamplighter, a water carrier, one of the watch, a mason, a shroud maker, a clerk
    Then each has a name, somebody of theirs who went down and did not come up, a friend in the town, and an opinion of the faction
    And they are the same people for the same run, and other people in another
    When the party stands by one and presses talk
    Then they say who they are, and the next time something else, in words of their own trade
    And nobody says the same words twice until they have no more to tell
    # proves: dungeon_crawler/t/lore_test.b :: each trade has words of its own
    # proves: dungeon_crawler/t/lore_test.b :: the town's people know their facts and say them
    # proves: dungeon_crawler/t/lore_test.b :: names differ from town to town
    # proves: dungeon_crawler/t/app_test.b :: one who walks about can be talked to
    # proves: dungeon_crawler/t/app_test.b :: and says who they are

  Scenario: They go about their errands
    Given the streets of the town, and the well, the square, the shops, the pub, the barn and the gate to go between
    When time passes
    Then each walks the streets from one errand to the next, and stands a while at each
    And no two are ever in one place, nor any in a wall, on the party or on one with a place of their own
    When the party stops beside one
    Then they stay to be talked to
    When the party walks into one
    Then they change places with it
    # proves: dungeon_crawler/t/folk_test.b :: they keep to the streets, one to a place
    # proves: dungeon_crawler/t/folk_test.b :: each of them goes from one errand to another
    # proves: dungeon_crawler/t/folk_test.b :: one the party stands by stays to be talked to
    # proves: dungeon_crawler/t/folk_test.b :: and they change places
    # proves: dungeon_crawler/t/app_test.b :: the town scene says where those who walk about are

  Scenario: The town knows things, and some of it is wrong
    Given what the chronicle says: who sealed what and where, whose seal has failed, what lies below yet, who raised the town and who fought over it
    When the party asks about the town
    Then each of its people knows some of it, the same for the same run
    And some of them have it wrong
    And they send the party to a friend who knows what they do not
    # proves: dungeon_crawler/t/lore_test.b :: some of it is wrong
    # proves: dungeon_crawler/t/lore_test.b :: and they send the party to one another

  Scenario: What the party does is known in town
    Given a party that has brought up a seal's relic, beaten a boss, or carried one of its own out
    Then it is written down once, and saved with the run
    When the party comes back to town
    Then the watch has it from the gate at once, and the rest as it goes from mouth to mouth, all of them by the next visit
    And they speak of it before anything else, those with places of their own among them
    # proves: dungeon_crawler/t/lore_test.b :: the town's people know their facts and say them
    # proves: dungeon_crawler/t/save_test.b :: what the party has done is saved
    # proves: dungeon_crawler/t/save_test.b :: each thing as it was, in order
