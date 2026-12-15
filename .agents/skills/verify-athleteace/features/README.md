# AthleteAce verification map

This directory is the maintained source for verifying what a fan sees and does in AthleteAce. Read the index, then use the matching feature file as the recipe. Launching, health checks and cleanup are covered in [../SKILL.md](../SKILL.md).

## Baseline preconditions

- A run is up through `scripts/up.sh <run-name> [port]`, and `scripts/doctor.sh <run-name>` exits 0.
- The run uses the `happy_path` profile unless a feature says otherwise. That profile provides fans `lab.fan1`–`lab.fan3@example.test`, a moderator `lab.steward@example.test`, approved spectrums and ratings, quests, shout-outs, playbooks and receipts on top of the full catalog.
- The base URL is `http://127.0.0.1:<port>`, never `athleteace.test`.

## Driving conventions

- Recipes use `journey.rb` step lines. Feed them through stdin or a steps file: `mise exec -- bundle exec ruby .agents/skills/verify-athleteace/scripts/journey.rb <run-name> <label> -`.
- Prefer visible text, accessible names and stable class names (`.round-skip`, `.shout-out-card`) to positions.
- Text checks ignore case, because CSS uppercases many headings.
- Database checks run against the run's own database: `psql "$(cat tmp/verify/<run-name>/database)"`.

## Proof and skip reporting

- Shoot the screen before and after each user action that changes state.
- Back every saved change with a database query that shows the new row.
- Record the feature file and entry point with each evidence directory.
- When an entry point can't be reached, report the step that failed and the missing precondition. Don't report it as verified through another path.

## Feature entry contract

Each feature file has an H1 and one paragraph, then four H2s in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with journey.rb`, `Gotchas`.

## Features

- [Play preview](./play-preview.md): the anonymous one-question taste of the game.
- [Game rounds](./game-rounds.md): signed-in rounds, from setup through answering and the summary, with saved attempts.
- [Browse the catalog](./browse-catalog.md): sports → leagues → teams → players, and filtered lists such as a team's players.
- [Sign in](./sign-in.md): the email and password form, the bad-password error, and signing out.
- [Shout-out feed](./feed.md): the public feed and the leaderboard.
