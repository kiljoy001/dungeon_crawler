Feature: Moving through the floors
  The party explores one floor at a time on foot, turning and
  stepping through rooms and passages. What a step lands on
  decides what happens next, and some things only happen when
  the party chooses them on purpose.

  Scenario: Walking, turning, and bumping into walls
    Given the party stands at a floor entrance facing an open passage
    When the party turns in place and steps forward or back
    Then turning changes only the way the party faces and costs no step
    And a clear step moves the party one square and counts as a step
    And stepping into a wall or off the edge of the floor goes nowhere and counts as no step
    # proves: dungeon_crawler/t/explore_test.b :: turn left from north
    # proves: dungeon_crawler/t/explore_test.b :: forward from entrance
    # proves: dungeon_crawler/t/explore_test.b :: forward into the wall
    # proves: dungeon_crawler/t/explore_test.b :: blocked forward is not a step
    # proves: dungeon_crawler/t/explore_test.b :: wall blocks
    # proves: dungeon_crawler/t/explore_test.b :: out of bounds blocks

  Scenario: Stepping sideways from the turn buttons
    Given the party faces along a passage with open floor beside it
    When the player taps a turn button twice, quickly
    Then the party steps one square to that side and faces as it did before
    And two slow taps, or taps of both buttons, only turn it
    # proves: dungeon_crawler/t/app_test.b :: two quick taps sidestep, facing as before
    # proves: dungeon_crawler/t/app_test.b :: two slow taps turn about
    # proves: dungeon_crawler/t/app_test.b :: the left button sidesteps left

  Scenario: What the party has seen is kept as the floor is
    Given the party has walked part of a floor
    When the cells it has seen are kept, for the map and the save
    Then each seen row is as wide as the floor
    And each seen cell is the floor's own cell, in its own place
    # proves: dungeon_crawler/t/explore_test.b :: a seen row is as wide as its floor
    # proves: dungeon_crawler/t/explore_test.b :: a seen cell is the floor's own cell

  Scenario: The map shows where the party is and which way it faces
    Given the party stands somewhere on the small map
    When it turns or takes a step
    Then a small green triangle marks where it is and points the way it faces
    # proves: dungeon_crawler/t/view_test.b :: the party's mark on the map points north
    # proves: dungeon_crawler/t/view_test.b :: the party's mark on the map points west

  Scenario: Doors are entered on purpose, not by walking past
    Given the party stands on the square in front of a shop or gate door
    When the party walks past the door or backs into it while facing away
    Then the party does not enter and a backing step into the door is simply blocked
    When the party turns to face the door and steps forward into it
    Then the party goes through to the shop or out through the gate
    # proves: dungeon_crawler/t/explore_test.b :: walking past shop does not auto-enter
    # proves: dungeon_crawler/t/explore_test.b :: shop triggers when facing door and stepping in
    # proves: dungeon_crawler/t/explore_test.b :: backing into gate is blocked
    # proves: dungeon_crawler/t/explore_test.b :: town gate triggers when facing gate and stepping in

  Scenario: A hidden door looks like a wall until it is searched for
    Given a stretch of wall that is secretly a door, so it blocks walking like any wall
    When the party searches the walls beside and ahead of where it stands
    Then the hidden door is found and opened, and the way through can be walked
    And searching where nothing is hidden finds nothing
    # proves: dungeon_crawler/t/explore_test.b :: search finds nothing away from the door
    # proves: dungeon_crawler/t/explore_test.b :: secret door blocks like wall
    # proves: dungeon_crawler/t/explore_test.b :: secret door sounds hollow
    # proves: dungeon_crawler/t/explore_test.b :: search finds the secret door
    # proves: dungeon_crawler/t/explore_test.b :: found door is open
    # proves: dungeon_crawler/t/explore_test.b :: a found door is not found twice
    # proves: dungeon_crawler/t/explore_test.b :: walk through the found door

  Scenario: A chest gives its contents once
    Given an unopened chest on the floor, ahead of or behind the party
    When the party steps onto the chest square, even by backing into it
    Then the chest opens and its contents go into the party's bag
    And stepping on the same chest again gives nothing more
    And an empty chest hands over nothing
    # proves: dungeon_crawler/t/explore_test.b :: chest trigger
    # proves: dungeon_crawler/t/explore_test.b :: chest item
    # proves: dungeon_crawler/t/explore_test.b :: chest does not retrigger
    # proves: dungeon_crawler/t/explore_test.b :: backing into the chest fires it
    # proves: dungeon_crawler/t/game_test.b :: salve added
    # proves: dungeon_crawler/t/game_test.b :: empty chest refused

  Scenario: Traps, shrines, and fountains answer a single step
    Given a hidden trap underfoot, an old shrine, or a fountain on the floor
    When the party steps onto that square for the first time
    Then the trap springs, the shrine answers, or the fountain is drunk from, and the party is told what happened
    And a trap may hurt the party, move it across the floor, or call monsters down on it, while a shrine or fountain may help or harm
    # proves: dungeon_crawler/t/game_test.b :: trap produces message
    # proves: dungeon_crawler/t/game_test.b :: shrine produces message
    # proves: dungeon_crawler/t/game_test.b :: fountain produces message

  Scenario: Levers hold the stairs shut until every one is turned
    Given a stair down on a floor where rune-levers still sleep
    When the party steps onto the stair too soon
    Then the way down stays sealed and the party is told levers remain
    When the party steps on each lever until the last one turns
    Then the seal clears and stepping onto the stair takes the party down
    # proves: dungeon_crawler/t/explore_test.b :: sealed stair reports LEVER
    # proves: dungeon_crawler/t/explore_test.b :: sealed stair item
    # proves: dungeon_crawler/t/explore_test.b :: stepping on lever reports LEVER
    # proves: dungeon_crawler/t/explore_test.b :: last lever clears the seal
    # proves: dungeon_crawler/t/explore_test.b :: opened stair descends

  Scenario: A ladder is the only way into a gallery
    Given a high gallery with no passage into it, joined to the floor below by a pair of ladders
    When the party steps onto either ladder
    Then the party climbs at once to the ladder at the other end
    # proves: dungeon_crawler/t/dungeon_test.b :: gallery is ladder-only
    # proves: dungeon_crawler/t/dungeon_test.b :: ladder joins the gallery
    # proves: dungeon_crawler/t/dungeon_test.b :: stepping on a ladder climbs
    # proves: dungeon_crawler/t/dungeon_test.b :: the climb lands at the other ladder

  Scenario: A stair in the wall climbs to the surface or a floor above
    Given a stair cut into the wall of a floor
    When the party walks at it, and says yes
    Then it comes out on the surface, or beside the way down of a floor above, as the stair said it would
    And the first floor's stair always comes out on the surface
    And backing or sidling into a stair does not climb it
    And a floor come back to is as it was left, its chests open and its levers turned
    # proves: dungeon_crawler/t/dungeon_test.b :: walking at the stair up asks to climb it
    # proves: dungeon_crawler/t/dungeon_test.b :: backing into the stair up does not climb it
    # proves: dungeon_crawler/t/dungeon_test.b :: a stair up leads to the surface or a floor above
    # proves: dungeon_crawler/t/dungeon_test.b :: the stair comes out on the floor it names
    # proves: dungeon_crawler/t/dungeon_test.b :: beside its way down
    # proves: dungeon_crawler/t/dungeon_test.b :: a floor come back to is as it was left
    # proves: dungeon_crawler/t/dungeon_test.b :: the first floor's stair comes out on the way home
    # proves: dungeon_crawler/t/ui_test.b :: a stair up in the wall offers the climb

  Scenario: The pens' door and deep portals wait for a deliberate choice
    Given the door out of the lower pens or a deep portal that drops two floors
    When the party merely steps onto or into it
    Then nothing happens yet and the party just stands in its frame, with a hint naming the choice
    When the party then chooses to use it where it stands
    Then the door offers the way out or the portal offers the drop
    And using plain floor in the same way offers nothing
    # proves: dungeon_crawler/t/explore_test.b :: a door out does not fire on step-on
    # proves: dungeon_crawler/t/explore_test.b :: a door out offers the way when activated
    # proves: dungeon_crawler/t/dungeon_test.b :: stepping into a portal does not fire it
    # proves: dungeon_crawler/t/dungeon_test.b :: activating a deep portal offers the drop
    # proves: dungeon_crawler/t/dungeon_test.b :: plain floor activates nothing
    # proves: dungeon_crawler/t/ui_test.b :: standing in a portal shows the drop hint

  Scenario: Set ambushes and chance meetings start fights
    Given a guarded square on the floor, or open floor the party has crossed quietly for a while
    When the party steps onto the guarded square
    Then the waiting enemies attack at once, and losing leaves the square ready to try again
    And winning clears that square for good, while turning in place on it starts nothing
    When the party keeps walking after a quiet stretch
    Then a chance meeting may start a fight, after which the floor goes quiet again for a while
    # proves: dungeon_crawler/t/explore_test.b :: fixed battle trigger
    # proves: dungeon_crawler/t/explore_test.b :: fixed group
    # proves: dungeon_crawler/t/explore_test.b :: lost fixed battle can be retried
    # proves: dungeon_crawler/t/explore_test.b :: won fixed battle is one-shot
    # proves: dungeon_crawler/t/explore_test.b :: turning on a feature is free
    And the longer the quiet has lasted the likelier a meeting is, slowly at first, then quickly, then no further
    # proves: dungeon_crawler/t/explore_test.b :: the chance never falls while the party walks
    # proves: dungeon_crawler/t/explore_test.b :: the mean wait is the rate's
    # proves: dungeon_crawler/t/explore_test.b :: a meeting soon after the last is rare
    # proves: dungeon_crawler/t/explore_test.b :: random encounter
    # proves: dungeon_crawler/t/explore_test.b :: encounter resets cooldown

  Scenario: The guardian on the last floor ends the descent
    Given the guardian waiting on its square on the deepest floor
    When the party steps onto that square
    Then the guardian fight begins
    And beating the guardian finishes the run, and the square never starts that fight again
    # proves: dungeon_crawler/t/explore_test.b :: boss trigger
    # proves: dungeon_crawler/t/explore_test.b :: boss enemy
    # proves: dungeon_crawler/t/explore_test.b :: boss is one-shot after win
    # proves: dungeon_crawler/t/game_test.b :: run complete

  Scenario: A wandering leak drifts until it meets the party
    Given a deep floor where something leaks through and drifts as the party walks
    When the drifting thing and the party arrive on the same square
    Then it is a fight with what the floor breeds, not a message
    And shallow floors have no such drifting thing
    # proves: dungeon_crawler/t/dungeon_test.b :: a deep floor has a wandering leak
    # proves: dungeon_crawler/t/dungeon_test.b :: the leak drifts as steps pass
    # proves: dungeon_crawler/t/dungeon_test.b :: the leak catches you

  Scenario: Going down, by stair and by portal drop
    Given an open stair down, or a deep portal the party has chosen to use
    When the party takes the stair
    Then the party arrives at the entrance of the next floor down, and the floor left behind is as it was
    When the party takes the portal drop instead
    Then the party lands two floors down in one step
    And below the deepest floor there is no further way down
    # proves: dungeon_crawler/t/explore_test.b :: stairs trigger
    # proves: dungeon_crawler/t/explore_test.b :: descend returns next walk
    # proves: dungeon_crawler/t/explore_test.b :: descended floor
    # proves: dungeon_crawler/t/game_test.b :: no floor below the works
    # proves: dungeon_crawler/t/dungeon_test.b :: deep drop goes two floors down

  Scenario: A notice is read by standing at it
    Given a floor with a notice on a room's back wall
    When the party steps onto the notice's cell
    Then the notice is read, and read again whenever the party comes back to it
    And the notice's cell is floor, not wall
    And every floor has its notices, the made ones and the generated ones, each on a wall and each reachable
    # proves: dungeon_crawler/t/explore_test.b :: standing at a notice reads it
    # proves: dungeon_crawler/t/explore_test.b :: the notice's cell
    # proves: dungeon_crawler/t/explore_test.b :: a notice is no wall
    # proves: dungeon_crawler/t/explore_test.b :: walking on past it
    # proves: dungeon_crawler/t/explore_test.b :: and back, it is read again
    # proves: dungeon_crawler/t/dungeon_test.b :: a notice hangs on a wall
    # proves: dungeon_crawler/t/dungeon_test.b :: a notice can be reached
    # proves: dungeon_crawler/t/app_test.b :: the first floor has a notice
    # proves: dungeon_crawler/t/app_test.b :: standing at a notice reads the chronicle's notice

  Scenario: What the party finds is read in a window over the view
    Given the party exploring a floor
    When a step finds something to read, such as a notice, a chest, a shrine, a trap or a sealed stair
    Then a message window opens over the foot of the view with the whole text, and the text is kept in the log
    And a tap, or the act or back key, closes it, one message at a time, and a held walking key does not
    And a plain step opens no window
    # proves: dungeon_crawler/t/app_test.b :: a notice opens the message window with its whole text
    # proves: dungeon_crawler/t/app_test.b :: a tap closes the window and the party walks on
    # proves: dungeon_crawler/t/app_test.b :: a plain step opens no window
