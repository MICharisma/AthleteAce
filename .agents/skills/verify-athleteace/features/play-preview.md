# Play preview

A visitor who isn't signed in can answer one Team Match question: a player's name with four team choices and "I don't know". The answer is checked in place, and the page invites the visitor to sign in for saved rounds.

## Sub-features

- `preview-question`: a player heading, the prompt "Which team is this player on?", four team buttons and "I don't know".
- `preview-wrong`: a wrong answer or "I don't know" shows the status "Not quite. <team>".
- `preview-right`: the correct team shows a correct status.
- `preview-invite`: after any answer, the page shows "Sign in to start saved rounds and track your streak." and the "Ways to play" list.

## How to get to it (user POV)

- From the home page, choose `Try one question`.
- From the top bar, choose `Play` (labeled `Preview` while signed out). `/strength` links to the preview.
- Visit `/play/preview` directly.

## Driving it with journey.rb

Preconditions: a healthy run, signed out (every journey starts with a fresh browser).

- **Open from home.** Run `visit /`, `click Try one question`, `expect_path /play/preview`, `expect Which team is this player on?`, `shot question`.
- **Answer.** Run `click I don't know`, `expect Not quite`, `expect Sign in to start saved rounds`, `shot answered`.
- **Correct answer.** The player is random on each load, so a correct answer can't be scripted blind. Use the interactive browser: read the player heading, find the player's team with `psql … -c "select t.name from players p join teams t on t.id=p.team_id where p.first_name||' '||p.last_name = '<name>'"`, then click that team.
- **Proof.** The `answered` shot shows the status line. Preview answers aren't saved, so no database row is expected. Confirm with `select count(*) from game_attempts where ace_id is null` before and after.

## Gotchas

- Every load picks a different player. Assert the shape of the page, not a name.
- The "I don't know" button text uses a straight apostrophe here. The game-round skip button uses a curly one.
