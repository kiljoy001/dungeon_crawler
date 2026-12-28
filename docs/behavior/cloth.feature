Feature: Cloth is cheap in play and staged for the intro
  The NeDO solver is heavy.  Ordinary play runs its cheap
  tier; the full solver is saved for one staged moment when
  a run enters town from the title.

  Scenario: No wind underground
    Given a dungeon, cistern, or vault scene with cloth
    When the cloth steps
    Then it hangs still unless a spell blast moves it
    And still cloth steps at quarter rate, not every other frame
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: cloth hangs still underground and steps cheap

  Scenario: The intro showcase runs the full solver, then stops
    Given a party entering town from the title screen
    When the town cloth is set
    Then a high-resolution hero banner joins the gate pieces
    And the full solver runs five iterations for twelve seconds
    And the pieces then revert to the play set
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: cloth has a smooth play tier and a full-solver intro showcase

  Scenario: Play cloth is the smooth tier
    Given any ordinary town or trail scene
    When the cloth steps
    Then it uses two iterations, stepped every frame
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: webgpu3d: cloth has a smooth play tier and a full-solver intro showcase

  Scenario: A hero's cape or skirt is cloth
    Given a hero on the battle stage who wears a coat with a cape, a tunic or a robe
    When they stand, step out to strike, or the wind blows
    Then the cape hangs from their shoulders, or the skirt from their hips, trails behind them and swings as cloth
    And it is kept off their body and legs, and never stretches
    And a view that has no solver draws it as it was made
    # proves: Online_Resume/scripts/test_webgpu_modules.mjs :: capes: a hero's cape is cloth hung from the shoulders and kept off the body
