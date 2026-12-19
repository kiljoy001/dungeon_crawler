# Behavior specs (BDD)

These `.feature` files are the game's behavior record. They
replace decisions kept in chat: a behavior is settled only
when it is written here as a scenario and proven by a named
automated test.

Rules:

- Every `Scenario:` is written Given / When / Then, in words
  a player would recognise.
- Every scenario carries at least one `# proves:` line,
  naming the test file and the exact test title or assertion
  text that proves it. Paths are relative to the workspace
  root (the folder holding both repositories).
- A scenario with no passing proof is a wish, not a spec.
  Write the failing test first, watch it fail, then make it
  pass — the usual loop, with the scenario as the contract.
- Where a real behavior has no proof yet, the scenario says
  `# proves: NONE - <reason>` instead. The checker prints
  every such gap on each run, and the gap count may not grow
  past twelve without a decision. Closing a gap means adding
  the test and replacing the NONE line with its name.
- When a behavior changes, change the scenario and the test
  in the same commit. Stale scenarios are deleted, not left
  to describe a game that no longer exists.

Check the proofs from the site repository:

    node --test scripts/test_bdd_traceability.mjs

That checker fails when a scenario's proof is missing, when
its named test cannot be found, or when a scenario lacks
Given / When / Then. The proofs themselves run in the two
usual suites: `make check` in dungeon_crawler and
`node --test scripts/test_webgpu_modules.mjs` in
Online_Resume.
