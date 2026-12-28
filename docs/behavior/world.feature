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
    Given a party talking with someone who lives on this floor
    When the person chooses what to speak of
    Then the talk can turn on the floor itself, a chest or door here, a prize held here, a creature that hunts here, or the stair down
    And the spoken words name the thing spoken of
    And no talk invents prize gold that this floor does not hold
    # proves: dungeon_crawler/t/rumor_test.b :: fallback substitutes name
    # proves: dungeon_crawler/t/rumor_test.b :: no vault gold topics
    # proves: dungeon_crawler/t/rumor_test.b :: topic kind range
    # proves: dungeon_crawler/t/rumor_test.b :: kind has a name

  Scenario: A named teller never repeats a tale and stops after two
    Given a party talking with the person who lives at the entry
    When the party asks that same person again and again
    Then the first talk starts a tale
    And the second talk tells a new tale, not the first one again
    And the second talk adds one tale to what the party has heard
    And the third talk still answers, but adds no new tale
    # proves: dungeon_crawler/t/talk_test.b :: talk at the entrance starts a rumor
    # proves: dungeon_crawler/t/talk_test.b :: second talk tells a new rumor
    # proves: dungeon_crawler/t/talk_test.b :: second talk adds one record
    # proves: dungeon_crawler/t/talk_test.b :: third talk still answers
    # proves: dungeon_crawler/t/talk_test.b :: third talk adds no record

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
