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
