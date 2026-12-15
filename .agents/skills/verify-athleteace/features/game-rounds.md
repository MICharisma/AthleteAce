# Game rounds

A signed-in fan sets up a round (game type, player group, sport, league, teams, length and delay), starts it, answers one question at a time with a running streak and progress bar, and ends on a summary. Every answer is saved as a game attempt.

## Sub-features

- `round-setup`: `/play/rounds/new` lists the game types (Team Match, On the Team, Guess the Sport, Guess the League, Guess the Division, Multiple Choice, Phased Repetition, Image Recognition, Name Ciphers, Flash Cards) and scope controls. `Start round` is disabled, with a reason, when the scope has no players.
- `round-question`: the question page shows the game name, the scope summary, `<n> / <length>`, `Streak <n>`, a progress bar, the subject heading and answer buttons.
- `round-answer`: answering shows a feedback status, "Correct — <answer>" or "Not quite — <answer>", marks the chosen and correct choices, and disables the choices.
- `round-skip`: "I don’t know — show me" counts as a miss and reveals the answer.
- `round-next`: Team Match and On the Team advance on their own 1.5 s after an answer and hide `Next`. The other games show `Next`, and on the last question `Round summary`.
- `round-pause`: `Pause round` shows "Take a breather", and `Resume round` continues.
- `round-summary`: `/play/rounds/<id>/summary` lists results and stats.
- `round-signed-out`: signed out, the setup page offers `Sign in to start` instead of `Start round`.

## How to get to it (user POV)

- From the Play side navigation, choose `Games` (`/play/rounds/new`).
- From `/strength` (Play home), use quick play or a listed unfinished round.
- From the preview, choose `Sign in to play`, then start a round.

## Driving it with journey.rb

Preconditions: a healthy `happy_path` run. Note the attempt count first: `psql "$(cat tmp/verify/<run>/database)" -Atc "select count(*) from game_attempts a join aces c on c.id=a.ace_id where c.email='lab.fan1@example.test'"`.

- **Set up.** Run `sign_in lab.fan1@example.test`, `visit /play/rounds/new`, `expect players available`, `expect_css input[type=submit][value="Start round"]:not([disabled])`, `shot setup`.
- **Start.** Run `click Start round`, `expect_css .round-game-progress`, `expect Streak 0`, `shot question`.
- **Skip one.** Run `click_css button.round-skip`, `expect Not quite`, `shot revealed`.
- **Advance.** The default Team Match advances itself: run `expect 2 /`, `shot second`. To test `Next`, set up Multiple Choice first (`visit /play/rounds/new?game_type=multiple_choice`, which preselects it), then `click Next`, `expect 2 /`.
- **Proof.** Run the count query again. It must be one higher. Check the new row with `select a.game_type, a.is_correct, a.round_position, a.game_round_id is not null as in_round from game_attempts a join aces c on c.id=a.ace_id where c.email='lab.fan1@example.test' order by a.created_at desc limit 1`. The seeded data already has other fans' attempts, so always filter by the ace.
- **Summary.** The shortest round is 10 questions (lengths are 10, 20 and 30). Skip ten times with `click_css button.round-skip` and `expect <n> /` between skips. A Team Match round lands on `/play/rounds/<id>/summary` by itself; a Multiple Choice round needs `click Round summary`. Then `expect_path` with the round's summary path and `shot summary`.

## Gotchas

- `Start round` and the sign-in submit are `<input type=submit>`. Their labels aren't page text, so check them with `expect_css`, not `expect`. `click` does match them.
- The skip button's text has a curly apostrophe (`I don’t know — show me`). Use `click_css button.round-skip`.
- `expect_path` matches a prefix, so `/play/rounds/` also matches the setup page `/play/rounds/new`. Use `expect_css .round-game-progress` to know a round started.
- The answer form submits inside a Turbo frame. Assert the page text after each click; the path stays `/play/rounds/<id>`.
- Team Match and On the Team move on 1.5 s after an answer. Take the `revealed` shot straight after `expect Not quite`, with no `wait` in between.
- A narrow scope (one team, a season with few players) disables `Start round`. That's the empty state, not a failure, when the scope is truly empty.
