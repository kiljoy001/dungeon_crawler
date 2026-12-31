Feature: A run can be put down and picked up again
  The game keeps the whole run — gold, place, party, and pack — so a player can stop and return later. Screens guide the player from the title through making a party, exploring, fighting, and the end of a run.

  Scenario: A saved run comes back whole
    Given a party partway down the stair with gold in hand
    When the run is saved and loaded again
    Then the gold, floor, and place are as they were left
    And the party, pack, and heard tales are as they were left
    # proves: dungeon_crawler/t/save_test.b :: decode run
    # proves: dungeon_crawler/t/save_test.b :: gold
    # proves: dungeon_crawler/t/save_test.b :: floor id
    # proves: dungeon_crawler/t/save_test.b :: party size
    # proves: dungeon_crawler/t/save_test.b :: bag size
    # proves: dungeon_crawler/t/save_test.b :: rng state matches

  Scenario: A run saved in the lower pens wakes in them
    Given a party partway through the lower pens
    When the run is saved and loaded again
    Then the party stands where it stood in the pens
    And the way out still leads back to the door it came in by
    # proves: dungeon_crawler/t/game_test.b :: a run saved in the pens loads in the pens
    # proves: dungeon_crawler/t/game_test.b :: the way back survives a load

  Scenario: The newest save is damaged and the older one takes over
    Given two saves written one after the other
    When the newest save is damaged
    Then the game loads the older save instead
    And the gold from the older save is what the player sees
    # proves: dungeon_crawler/t/save_test.b :: store first
    # proves: dungeon_crawler/t/save_test.b :: first load gold
    # proves: dungeon_crawler/t/save_test.b :: fallback load
    # proves: dungeon_crawler/t/save_test.b :: fallback gold
    # proves: dungeon_crawler/t/save_test.b :: tampered slot falls back
    # proves: dungeon_crawler/t/save_test.b :: fallback after tamper gold

  Scenario: An edited save is refused rather than loaded wrong
    Given a save whose numbers were changed by hand
    When the game tries to load it
    Then the load is refused
    And a save from a newer game version is refused too
    # proves: dungeon_crawler/t/save_test.b :: tampered gold refused
    # proves: dungeon_crawler/t/save_test.b :: bad facing refused
    # proves: dungeon_crawler/t/save_test.b :: newer version refused

  Scenario: Older saves still load
    Given a save written by an older version of the game
    When the game loads it
    Then the run opens and the party faces the way the old save allows
    # proves: dungeon_crawler/t/save_test.b :: version 1 save loads
    # proves: dungeon_crawler/t/save_test.b :: version 1 faces north
    # proves: dungeon_crawler/t/save_test.b :: version 2 save loads
    # proves: dungeon_crawler/t/save_test.b :: version 2 keeps facing
    # proves: dungeon_crawler/t/save_test.b :: version 3 save loads

  Scenario: A heard tale with no words still saves and loads
    Given a tale the party was told that is kept only as a marker
    When the run is saved and loaded again
    Then the marker is still there and its text stays empty
    # proves: dungeon_crawler/t/save_test.b :: marker run encodes
    # proves: dungeon_crawler/t/save_test.b :: marker rumor decodes
    # proves: dungeon_crawler/t/save_test.b :: marker text stays empty

  Scenario: The title screen offers a new run, a return, and the story
    Given the title screen with no save to return to
    When the player picks Continue
    Then the game stays put and says there is no save
    When the player picks a new run or the story
    Then the party-making screen or the story opens
    And with a save in hand Continue returns to exploring
    # proves: dungeon_crawler/t/app_test.b :: title continue without save
    # proves: dungeon_crawler/t/app_test.b :: title new run opens create
    # proves: dungeon_crawler/t/app_test.b :: title about opens dialog
    # proves: dungeon_crawler/t/app_test.b :: title continue enters explore

  Scenario: Making a party of four from any callings
    Given the party-making screen with four places already filled and a card for each calling
    When the player taps a calling
    Then it fills the lit place and the next place lights
    And the same calling can be taken more than once
    When the player taps a place and then a calling
    Then that place is the one filled
    And tapping a name changes it to one no one else has
    # proves: dungeon_crawler/t/screen_test.b :: every calling has a card
    # proves: dungeon_crawler/t/screen_test.b :: a place can be tapped
    # proves: dungeon_crawler/t/screen_test.b :: start tap
    # proves: dungeon_crawler/t/app_test.b :: creation makes a party
    # proves: dungeon_crawler/t/app_test.b :: a party is four
    # proves: dungeon_crawler/t/app_test.b :: a tapped class fills the first place
    # proves: dungeon_crawler/t/app_test.b :: then the next, and a class can be taken twice
    # proves: dungeon_crawler/t/app_test.b :: places not touched keep theirs
    # proves: dungeon_crawler/t/app_test.b :: any place can be picked first
    # proves: dungeon_crawler/t/app_test.b :: no two of a party share a name

  Scenario: Saving and loading from the pause menu asks first
    Given the pause menu during a run
    When the player chooses Save or Load and then agrees
    Then the save file is written or the saved run comes back
    And the saved gold is what returns, not the gold in hand
    When the player chooses Load and then says no
    Then the game returns to the menu with the run untouched
    # proves: dungeon_crawler/t/app_test.b :: menu save asks
    # proves: dungeon_crawler/t/app_test.b :: confirm save
    # proves: dungeon_crawler/t/app_test.b :: save file written
    # proves: dungeon_crawler/t/app_test.b :: menu load asks
    # proves: dungeon_crawler/t/app_test.b :: confirm load pending
    # proves: dungeon_crawler/t/app_test.b :: load restores saved gold
    # proves: dungeon_crawler/t/app_test.b :: confirm no returns to menu
    When the player starts a new run or quits from the menu
    Then the current run is saved first
    # proves: dungeon_crawler/t/app_test.b :: new run autosaves
    # proves: dungeon_crawler/t/app_test.b :: new run saved gold
    # proves: dungeon_crawler/t/app_test.b :: menu quit sets flag
    # proves: dungeon_crawler/t/app_test.b :: quit autosaves
    # proves: dungeon_crawler/t/app_test.b :: quit saved gold

  Scenario: Winning a fight shows results, then play goes on
    Given a fight that the party wins
    When the last blow lands
    Then the results screen shows what was won
    And closing the results returns to exploring
    When the win earns a step up
    Then closing the results opens the step-up screen
    And spending the points there returns to exploring
    And a level gained from a trap, a shrine or an event opens it too, once its message is read
    # proves: dungeon_crawler/t/app_test.b :: kill plays, results show, dismiss returns
    # proves: dungeon_crawler/t/app_test.b :: results with level-up spend and return
    # proves: dungeon_crawler/t/app_test.b :: a level gained outside a fight opens the step-up screen, once
    # proves: dungeon_crawler/t/screen_test.b :: level draws
    # proves: dungeon_crawler/t/screen_test.b :: level plus hit
    # proves: dungeon_crawler/t/screen_test.b :: level done hit

  Scenario: Losing a fight shows results, then a clean screen
    Given a fight that the party loses
    When the results screen is closed
    Then the game reloads the last save or returns to the title
    And the player is never left on a dead screen
    # proves: dungeon_crawler/t/app_test.b :: defeat results dismiss to a clean mode

  Scenario: The pack, party, and log screens open and close
    Given exploring with a pack, a party, and a log
    When the player opens each screen and taps a row or a name
    Then the tapped row or companion is chosen
    And closing each screen returns to the one below it
    # proves: dungeon_crawler/t/screen_test.b :: bag row select kind
    # proves: dungeon_crawler/t/screen_test.b :: bag use kind
    # proves: dungeon_crawler/t/screen_test.b :: bag equip kind
    # proves: dungeon_crawler/t/screen_test.b :: log row tap
    # proves: dungeon_crawler/t/screen_test.b :: party tab tap
    # proves: dungeon_crawler/t/ui_test.b :: party button
    # proves: dungeon_crawler/t/ui_test.b :: bag button
    # proves: dungeon_crawler/t/ui_test.b :: log button
    # proves: dungeon_crawler/t/app_test.b :: screen stack push/pop

  Scenario: The end-of-run screen closes back to the title
    Given the end-of-run screen after the final fight
    When the player taps to close it
    Then the title screen returns
    # proves: dungeon_crawler/t/screen_test.b :: end draws
    # proves: dungeon_crawler/t/screen_test.b :: end prompt hit

  Scenario: The view takes what room a wide screen has
    Given a phone held on its side, wider for its height than the game was drawn
    When the game is shown on it
    Then the view into the vault grows to fill the screen
    And the map, the pad and the buttons stay the size they were
    # proves: dungeon_crawler/t/ui_test.b :: a wider screen is a wider view
    # proves: dungeon_crawler/t/ui_test.b :: and the panel keeps its size

  Scenario: A run outlives the page it was played on
    Given a run saved in the browser
    When the page is closed and opened again
    Then Continue returns to the run where it was left
    And a browser that will not keep the save is told of in the log
    # proves: Online_Resume/OnlineResume.Tests/VaultSaveFileTests.cs :: ASaveIsReadBackByTheNextVisit
    # proves: Online_Resume/OnlineResume.Tests/VaultSaveFileTests.cs :: OpeningAFileToWriteDoesNotLoseWhatIsKept
    # proves: Online_Resume/OnlineResume.Tests/VaultSaveFileTests.cs :: StorageTheBrowserRefusesIsToldToTheGame

  Scenario: No two visits begin the same run
    Given a visit to the game that starts its clock from nothing
    When a new run begins
    Then its seed is drawn from chance and not from the clock alone
    # proves: dungeon_crawler/t/app_test.b :: creation seeds differ
