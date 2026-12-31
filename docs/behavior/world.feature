Feature: The world below is made fresh, but it holds together
  Each descent builds a new floor that can be entered, crossed, and left again. People met on the way speak of that same floor, sometimes truly and sometimes not, and the words they use are drawn from a wide stock that stays steady for the same topic.

  Scenario: Every floor has an entry, a way out, and a way down that can be reached
    Given a party stepping onto a newly built floor
    When the floor is laid out
    Then the floor has an entry where the party arrives
    And the floor has one stair up, cut into its wall
    And the floor has a way down to the next floor
    And the way down can be reached on foot from the entry
    And the stair up can be reached on foot from the entry
    # proves: dungeon_crawler/t/dungeon_test.b :: floor has an entry
    # proves: dungeon_crawler/t/dungeon_test.b :: floor has one stair up
    # proves: dungeon_crawler/t/dungeon_test.b :: floor has a way down
    # proves: dungeon_crawler/t/dungeon_test.b :: the way down is reachable
    # proves: dungeon_crawler/t/dungeon_test.b :: the stair up is cut into rock, and can be walked up to
    # proves: dungeon_crawler/t/dungeon_test.b :: nothing is put before a stair up
    # proves: dungeon_crawler/t/dungeon_test.b :: map height matches

  Scenario: Deeper floors sprawl wider and offer two stairs down
    Given a party that keeps descending through the floors
    When the party reaches the deep floors
    Then the deeper floors are wider than the first floor
    And a deep floor has two stairs down
    And both deep stairs can be reached on foot from the entry
    # proves: dungeon_crawler/t/dungeon_test.b :: deeper floors sprawl wider
    # proves: dungeon_crawler/t/dungeon_test.b :: deep floors have two stairs down
    # proves: dungeon_crawler/t/dungeon_test.b :: both deep stairs reachable

  Scenario: Deep floors change in look as the party goes down
    Given a party descending past the shallow stone floors
    When the party reaches the deeper floors
    Then the deep floors are made of machine metal
    And the deep floors are darker than the floors above
    # proves: dungeon_crawler/t/dungeon_test.b :: deep floors are machine metal
    # proves: dungeon_crawler/t/dungeon_test.b :: deep floors are darker

  Scenario: Below the ash vault lie the buried works, which keep their own look
    Given a party descending past the ash vault
    When the party goes down into the fourth depth
    Then it walks the buried works, an older people's halls
    And the works are of their own pale alloy, not the deep floors' iron
    And they keep their own cold light and their own dark, however deep they lie
    # proves: dungeon_crawler/t/data_test.b :: the buried works are the fourth depth
    # proves: dungeon_crawler/t/data_test.b :: the works are alloy
    # proves: dungeon_crawler/t/dungeon_test.b :: the descent reaches the buried works
    # proves: dungeon_crawler/t/dungeon_test.b :: the works keep their alloy
    # proves: dungeon_crawler/t/dungeon_test.b :: the works keep their own light
    # proves: dungeon_crawler/t/dungeon_test.b :: the works keep their own dark

  Scenario: The ash warden keeps the door down, and the custodian ends the run
    Given a party at the ash vault's last floor
    When the party kills the ash warden
    Then the run goes on, and the warden's room is the stair down
    And only the custodian, at the bottom of the buried works, ends the run when it dies
    # proves: dungeon_crawler/t/game_test.b :: the warden's death does not end the run
    # proves: dungeon_crawler/t/game_test.b :: the warden's room is the stair down
    # proves: dungeon_crawler/t/game_test.b :: run complete
    # proves: dungeon_crawler/t/data_test.b :: the custodian keeps the works

  Scenario: Below the first layer, a floor may keep a sealed door to the lower pens
    Given a run's seed
    When the party comes down to floors below the first layer
    Then some of them keep one sealed door, on a room's back wall, and most keep none
    And no floor keeps more than one
    And the same seed keeps the same door on the same floor
    And no floor of the first layer and no sanctum keeps one
    And the door takes nothing else's place: the floor is otherwise as it would be without it
    # proves: dungeon_crawler/t/dungeon_test.b :: some floors below the first layer keep a door to the pens
    # proves: dungeon_crawler/t/dungeon_test.b :: most floors keep no door to the pens
    # proves: dungeon_crawler/t/dungeon_test.b :: the pens door is on a back wall
    # proves: dungeon_crawler/t/dungeon_test.b :: a floor keeps at most one door to the pens
    # proves: dungeon_crawler/t/dungeon_test.b :: the pens door is the same for the same seed
    # proves: dungeon_crawler/t/dungeon_test.b :: the first layer keeps no door to the pens
    # proves: dungeon_crawler/t/dungeon_test.b :: no sanctum keeps a door to the pens
    # proves: dungeon_crawler/t/dungeon_test.b :: the pens door moves nothing else

  Scenario: The lower pens are a lost place, where the Pale Brood was bred
    Given a party at a sealed door to the lower pens
    When the party steps through it
    Then it walks the lower pens, a place of their own, as deep as the floor they open from
    And the pens breed only the Pale Brood
    And the First Litter waits in every pens, reached from the way in, and once beaten stays beaten
    And the way out of the pens leads back to the door the party came in by
    # proves: dungeon_crawler/t/game_test.b :: the pens door opens on the lower pens
    # proves: dungeon_crawler/t/game_test.b :: the pens are as deep as their floor
    # proves: dungeon_crawler/t/game_test.b :: the pens breed only the Pale Brood
    # proves: dungeon_crawler/t/game_test.b :: the first litter waits in the pens
    # proves: dungeon_crawler/t/dungeon_test.b :: every pens keeps the first litter and one way out, both reached from the way in
    # proves: dungeon_crawler/t/game_test.b :: the door is a way into a lost place
    # proves: dungeon_crawler/t/game_test.b :: the pens' one way out is their door
    # proves: dungeon_crawler/t/game_test.b :: the first litter stays beaten
    # proves: dungeon_crawler/t/game_test.b :: the way out of the pens is their door
    # proves: dungeon_crawler/t/data_test.b :: the Pale Brood are bred in the pens

  Scenario: The path in is short, and the way back winds with dead ends
    Given a party setting out toward the deep
    When the approach path is made
    Then the short path joins the town gate to the stairs
    And the way back joins its entry to its end
    And the way back winds enough to have dead ends
    And a chest waits along the way back
    # proves: dungeon_crawler/t/trail_test.b :: short path connects
    # proves: dungeon_crawler/t/trail_test.b :: return path connects
    # proves: dungeon_crawler/t/trail_test.b :: maze has dead ends
    # proves: dungeon_crawler/t/trail_test.b :: maze chest
    # proves: dungeon_crawler/t/trail_test.b :: different seed different maze

  Scenario: Lamplight is fixed to walls and faces open floor
    Given a party entering a newly built floor
    When the floor is lit for the party to see
    Then each lamp sits on a wall
    And each lamp faces open floor, not solid rock
    And the dust in the air stays within the view
    # proves: dungeon_crawler/t/room_test.b :: torch on a wall
    # proves: dungeon_crawler/t/room_test.b :: torch faces floor
    # proves: dungeon_crawler/t/room_test.b :: dust in bounds

  Scenario: Talk on a floor speaks of that floor's own things
    Given a party on a floor, and a tale to be made of it
    When what to speak of is chosen
    Then the tale can turn on the floor itself, a chest or door here, a prize held here, a creature that hunts here, or the stair down
    And the spoken words name the thing spoken of
    And no talk invents prize gold that this floor does not hold
    # proves: dungeon_crawler/t/rumor_test.b :: fallback substitutes name
    # proves: dungeon_crawler/t/rumor_test.b :: no vault gold topics
    # proves: dungeon_crawler/t/rumor_test.b :: topic kind range
    # proves: dungeon_crawler/t/rumor_test.b :: kind has a name

  Scenario: Those who live in the vault are there to be seen and talked to
    Given the upper stair, the cistern and the ash vault, each with somebody who lives on it
    When the party comes down to one of them
    Then the person stands a few steps from the way in, where they can be walked up to
    And they are in the way of nothing, and nobody walks through them
    And they are in the same place when the party comes back
    And they answer from beside them, and not to a party that has only come in
    # proves: dungeon_crawler/t/dungeon_test.b :: somebody lives on each of the three floors that have people
    # proves: dungeon_crawler/t/dungeon_test.b :: and are in the way of nothing
    # proves: dungeon_crawler/t/dungeon_test.b :: nobody walks through them
    # proves: dungeon_crawler/t/dungeon_test.b :: and they keep their place
    # proves: dungeon_crawler/t/dungeon_test.b :: a few steps from the way in
    # proves: dungeon_crawler/t/talk_test.b :: nobody unseen answers at the way in
    # proves: dungeon_crawler/t/talk_test.b :: beside them, E talks

  Scenario: Those who live in the vault speak for themselves
    Given a party talking with somebody who lives in the vault
    When the party asks them again and again
    Then they say who they are first, in words nobody else has
    And they tell the way to the stair down, once
    And they are right about their own floor, whatever they have wrong of the rest
    And they always answer, and do not repeat themselves while they have more to say
    # proves: dungeon_crawler/t/talk_test.b :: and they say who they are, in words of their own
    # proves: dungeon_crawler/t/talk_test.b :: they tell the way to the stair down, once
    # proves: dungeon_crawler/t/talk_test.b :: they always answer
    # proves: dungeon_crawler/t/talk_test.b :: and do not repeat themselves
    # proves: dungeon_crawler/t/lore_test.b :: each of those below has words of their own
    # proves: dungeon_crawler/t/lore_test.b :: does not know their own floor

  Scenario: A stranger is met on the road down, now and then
    Given the floors of the vault where nobody lives
    When many dungeons are walked
    Then on a few of those floors, and no more, the road stranger is sitting
    # proves: dungeon_crawler/t/dungeon_test.b :: now and then a stranger is met on another floor

  Scenario: Talk in town comes from the person the party stands beside
    Given a party standing by the shop in town
    When the party talks there
    Then the talk comes from the shopkeeper at that spot
    And the tale heard there is kept under that shopkeeper's name
    # proves: dungeon_crawler/t/talk_test.b :: talk by the shop is the merchant
    # proves: dungeon_crawler/t/talk_test.b :: shop rumor is the merchant's

  Scenario: Some tales lie, and true tales point toward the real stair
    Given a party listening to tales on a floor
    When a tale names a creature to fear or the way down
    Then a false tale names a creature that does not hunt this floor
    And a true tale names a creature that does hunt this floor
    And a true tale of the way down names the real stair down
    And the tale points in a direction the party can follow
    And tales of chests, doors, and other sights on this floor are true
    # proves: dungeon_crawler/t/rumor_test.b :: false enemy is a stranger here
    # proves: dungeon_crawler/t/rumor_test.b :: enemy rumor hunts this floor
    # proves: dungeon_crawler/t/rumor_test.b :: stair topic is the real stair
    # proves: dungeon_crawler/t/rumor_test.b :: stair rumor points somewhere
    # proves: dungeon_crawler/t/rumor_test.b :: stair rumor drawn
    # proves: dungeon_crawler/t/rumor_test.b :: feature rumors are true

  Scenario: A named holder carries the prize a tale names
    Given a floor where a strong named creature holds a prize
    When tales on that floor speak of a held prize
    Then the holder is a named creature of this floor
    And the same floor always names the same holder and the same prize
    And the tale names the very prize the holder carries
    # proves: dungeon_crawler/t/rumor_test.b :: floor has a holder
    # proves: dungeon_crawler/t/rumor_test.b :: holder is named
    # proves: dungeon_crawler/t/rumor_test.b :: holder item deterministic
    # proves: dungeon_crawler/t/rumor_test.b :: holder name deterministic
    # proves: dungeon_crawler/t/rumor_test.b :: item topic names the held item
    # proves: dungeon_crawler/t/rumor_test.b :: choose offers the held item
    # proves: dungeon_crawler/t/rumor_test.b :: item topic is the held item
    # proves: dungeon_crawler/t/rumor_test.b :: held item rumor is true

  Scenario: The first town tale points to the floor where a lost prize sleeps
    Given a party newly arrived in town
    When the party talks to the townsperson nearest the stair and hears its first town tale
    Then the tale points to a lost prize and the floor where it sleeps
    # proves: dungeon_crawler/t/talk_test.b :: town first talk is a history hook
    # proves: dungeon_crawler/t/talk_test.b :: pressing talk by a townsperson starts a rumor

  Scenario: A wide stock of words varies the telling and stays steady for the same topic
    Given the stock of sayings, names, colours, and turns of phrase the world draws on
    When tales and signs are made from that stock
    Then the stock holds many entries across all its kinds
    And drawing words from the stock gives real text
    And the same start gives the same words again
    And asking the stock for a kind it does not have gives nothing back
    And the same topic opens and closes its tale the same way each time
    And tales of the same kind are not all phrased alike
    # proves: dungeon_crawler/t/spice_test.b :: spice entries loaded
    # proves: dungeon_crawler/t/spice_test.b :: draw returns text
    # proves: dungeon_crawler/t/spice_test.b :: draw deterministic for a seed
    # proves: dungeon_crawler/t/spice_test.b :: unknown category is empty
    # proves: dungeon_crawler/t/spice_test.b :: hash draw returns text
    # proves: dungeon_crawler/t/spice_test.b :: hash draw stable
    # proves: dungeon_crawler/t/rumor_test.b :: assembled rumors vary beyond core templates
    # proves: dungeon_crawler/t/rumor_test.b :: fallback phrasing varies by topic

  Scenario: Small things happen along the way, each at long odds of its own
    Given a table of small events, each with its odds, what must be so for it, and what comes of it
    When the party walks
    Then every hundred steps or two one of them happens, and never one on the heels of another
    And none happens twice in a run, and most of a run's are not those of the run before
    And its names are those of the party, of the place, or of the fact it is about
    And the dice it throws are its own, so nothing else of the run moves for it
    # proves: dungeon_crawler/t/event_test.b :: there are hundreds of them
    # proves: dungeon_crawler/t/event_test.b :: every event can happen
    # proves: dungeon_crawler/t/event_test.b :: no name is left unfilled
    # proves: dungeon_crawler/t/event_test.b :: the table names nothing that is not there
    # proves: dungeon_crawler/t/event_test.b :: one every hundred steps or two
    # proves: dungeon_crawler/t/event_test.b :: never one on the heels of another
    # proves: dungeon_crawler/t/event_test.b :: most of a run's are not those of the run before
    # proves: dungeon_crawler/t/event_test.b :: nothing happens twice
    # proves: dungeon_crawler/t/event_test.b :: events throw dice of their own

  Scenario: What the party answers is remembered, and more comes of it
    Given an event that asks the party something
    When they say yes or no
    Then what comes of it is read, and a yes may go wrong and end in a fight
    And a later event may follow from the answer, in this run or after it is saved and loaded
    And one of the townspeople may have heard of it, and tells them so
    # proves: dungeon_crawler/t/app_test.b :: a yes is answered in the message window
    # proves: dungeon_crawler/t/app_test.b :: a yes that goes wrong ends in a fight, once it is read
    # proves: dungeon_crawler/t/event_test.b :: the sausage is remembered
    # proves: dungeon_crawler/t/event_test.b :: and is kept in the save
    # proves: dungeon_crawler/t/event_test.b :: the dog follows whoever fed it
    # proves: dungeon_crawler/t/event_test.b :: one of the town has heard of it

  Scenario: Each person, thing and place has a few facts of its own, and events come of two of them
    Given a hundred nouns, and for each the few facts that can be so of it
    When a run begins
    Then the run's history has one fact so of each, and another run's has others
    And the townspeople know and tell them as they do the rest of its history, now and then wrongly
    And below ground a noun may lead the party to another, and what comes of a yes is the other's fact
    And either may be changed by it to another of its own facts, which is kept, and which one of the town tells
    # proves: dungeon_crawler/t/event_test.b :: a hundred nouns make events by the thousand
    # proves: dungeon_crawler/t/event_test.b :: every fact of every noun has its event
    # proves: dungeon_crawler/t/event_test.b :: and says it with no name left out
    # proves: dungeon_crawler/t/event_test.b :: any two of them can be read in the window
    # proves: dungeon_crawler/t/event_test.b :: another run begins with another fact
    # proves: dungeon_crawler/t/event_test.b :: one noun leads to another
    # proves: dungeon_crawler/t/event_test.b :: the one who asked is changed by a yes
    # proves: dungeon_crawler/t/event_test.b :: and so is what was asked about
    # proves: dungeon_crawler/t/event_test.b :: one fact at a time is so of a noun
    # proves: dungeon_crawler/t/event_test.b :: the town knows of the nouns as it does of the seals
    # proves: dungeon_crawler/t/event_test.b :: and no two of them say it in the same words
    # proves: dungeon_crawler/t/event_test.b :: and one of the town tells how things stand now

  Scenario: The people of each run have names of their own
    Given a player making a new party
    When the run begins
    Then its party, the founder and keepers of its town, and the missing on the board are given names made for that run
    And a named monster on the same floor of another run is called something else
    And changing a party member's name gives one nobody in the party has
    But a run saved before names were made keeps the names it had
    # proves: dungeon_crawler/t/spice_test.b :: few of 400 made names repeat
    # proves: dungeon_crawler/t/history_test.b :: thirty towns have different founders
    # proves: dungeon_crawler/t/rumor_test.b :: another run names it otherwise
    # proves: dungeon_crawler/t/app_test.b :: no two of a party share a name
    # proves: dungeon_crawler/t/app_test.b :: another party has other names
    # proves: dungeon_crawler/t/history_test.b :: an older run keeps its names

  Scenario: Somebody is lost on the floor
    Given a floor where one of the people of the tales has lost their way
    When the party goes about it
    Then they wander one part of it, looking about, feeling along walls, crouching and sitting down
    And they are never at the foot of the stair the party comes by
    And whoever is come up on from behind jumps first
    And what they want is asked when the party reaches them, and only once
    # proves: dungeon_crawler/t/folk_test.b :: whoever is lost is not met at the foot of the stair
    # proves: dungeon_crawler/t/folk_test.b :: they look about, feel the wall, crouch and sit
    # proves: dungeon_crawler/t/event_test.b :: they jump only when come up on from behind
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: mechanisms: whoever is lost feels along a wall, looks about, and jumps at once
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: scene-mesh: whoever is lost on a floor stands there in a paint of their own
    # proves: dungeon_crawler/t/event_test.b :: they ask it once

  Scenario: The dark passenger is a shadow on a wall with nobody to cast it
    Given one floor in eight or so of those with one level, never the first, with a shadow of its own on one of its walls
    When the party comes near and looks at it
    Then it goes off along the wall and is gone, and nothing is said of it
    And it is on another wall further on, where it does the same
    And the third time it stays, and is the taller the nearer they come
    And whoever steps up to that wall has it to fight
    # proves: dungeon_crawler/t/game_test.b :: the passenger is on few floors:
    # proves: dungeon_crawler/t/game_test.b :: and never on the first
    # proves: dungeon_crawler/t/folk_test.b :: it goes off along the wall twice before it stays
    # proves: dungeon_crawler/t/folk_test.b :: the passenger is always on a wall over open floor
    # proves: dungeon_crawler/t/folk_test.b :: it does not go from a party that looks the other way
    # proves: dungeon_crawler/t/folk_test.b :: it is never put down beside the party
    # proves: dungeon_crawler/t/folk_test.b :: it finds a party that walks on
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: omens: the dark passenger goes off along the wall when it is looked at, until the time it stays
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: floor: the dark passenger is on the wall the scene says, and its going elsewhere builds the floor again

  Scenario: The dark passenger fights alone, as strong as a named monster, from the wall
    Given the dark passenger has come off its wall
    When the fight begins
    Then it is alone, and half as hardy again as the hardiest its floor breeds
    And it is in the wall, where all but fire is likelier to miss it
    And fire that hits it brings it out, and it cannot go back while it burns
    And beaten, it leaves something behind, and is gone from that floor
    # proves: dungeon_crawler/t/game_test.b :: it comes alone
    # proves: dungeon_crawler/t/game_test.b :: it is as hardy as a named monster
    # proves: dungeon_crawler/t/game_test.b :: it fights from the wall it was on
    # proves: dungeon_crawler/t/game_test.b :: it always leaves something
    # proves: dungeon_crawler/t/game_test.b :: beaten, it is gone from that floor
    # proves: dungeon_crawler/t/battle_test.b :: in the wall, it is missed more
    # proves: dungeon_crawler/t/battle_test.b :: but not by fire
    # proves: dungeon_crawler/t/battle_test.b :: fire that hits it brings it out of the wall
    # proves: dungeon_crawler/t/battle_test.b :: but not while it burns

  Scenario: People talk of a shadow that walks by itself
    Given the first of the keepers, whose seal has failed
    When the party talks to those in the town and those who live below
    Then some of them tell of a shadow that was that keeper's
    And once the party has beaten it, nobody says it still walks
    # proves: dungeon_crawler/t/lore_test.b :: each trade has words of its own:
    # proves: dungeon_crawler/t/lore_test.b :: the first keeper's shadow is not told of
    # proves: dungeon_crawler/t/lore_test.b :: the shadow is said to walk after it is beaten
