---
name: verify-athleteace
description: Launch an isolated AthleteAce web server on a disposable lab database, drive its pages in headless Chrome (or your browser tool) the way a fan would, and keep screenshots, page text and database checks as proof. Use when you need to show that a change to AthleteAce's web UI — play, browse, sign-in, feed — works in the real app, not just in specs.
---

# Verify AthleteAce in the running app

AthleteAce is a Rails 8 web app. Fans browse sports data (sports → leagues → teams → players), play name-learning games, and read the shout-out feed. This skill starts a private copy of the app, drives it, captures evidence, and tears it down without touching the developer's own server or data.

The feature map in [features/README.md](features/README.md) lists the user journeys and how to drive each one. Read it before you drive anything.

Every command below runs from the repository root.

## Isolation rules

- **Never use `http://athleteace.test` for proof.** puma-dev serves the developer's own instance and their own database there.
- **Never run `bin/lab use`.** It switches the database behind the developer's puma-dev server.
- In a clove clone, the default port starts at 3311 plus `CLOVE_PORT_OFFSET`, so clones don't race for the same port. A clone also has its own development database (see `.clove.toml`), but verify runs still make their own lab database.
- Each verify run has its own name (`[a-z0-9_]+`), port, Postgres database `athlete_ace_lab_<name>`, and server process. You can run several side by side with different names and ports.

## Launch

```sh
.agents/skills/verify-athleteace/scripts/up.sh <run-name> [port]   # defaults: verify_<timestamp>, first free port from 3311
PROFILE=layout_stress .agents/skills/verify-athleteace/scripts/up.sh <run-name> 3312
```

`up.sh` does the following:

1. Runs `bin/lab create <profile> --name <run-name>`. This clones `athlete_ace_template_seed_base` (the full seeded catalog), applies any migrations newer than the template, and seeds the Oaken scenario `db/oaken/cases/<profile>.rb`.
2. Starts `bin/rails server` on `127.0.0.1:<port>` with `ATHLETE_ACE_DEV_DATABASE=athlete_ace_lab_<run-name>`.
3. Waits until the home page renders the lab banner that names that database. A process that only answers isn't counted as ready.

The `happy_path` profile is the default. It adds three fan accounts, a moderator, approved spectrums and ratings, quests, shout-outs, playbooks and receipts. `adversarial` adds hostile content and moderation backlog. `layout_stress` adds very long and very short text and lists with 0, 1 and 25 items.

When the script is ready, it prints `ready: http://127.0.0.1:<port>  db=… pid=…`. A launch takes about 30–60 s. If the template database doesn't exist, `bin/lab` first clones it from the developer's default dev database, which takes longer.

Run state lives in `tmp/verify/<run-name>/`. It holds `server.log`, `lab.log`, `server.pid`, `port` and `database`.

## Doctor

```sh
.agents/skills/verify-athleteace/scripts/doctor.sh <run-name>
```

This check is read-only. It confirms the following:

- The server PID is alive.
- The port is owned by that PID and by nothing else.
- `/up` returns 200.
- Pages render the lab banner for this run's database.
- The database exists.

It also prints the git revision and the number of uncommitted paths, so you know which code the server is running. Run it first whenever a step behaves oddly. Exit 1 means you shouldn't drive this instance; run `down.sh` and launch again.

The server runs in development mode and reloads app code on each request. After you change gems, `config/` or `lib/`, restart: run `down.sh` and `up.sh` again.

## Drive

### Scripted: `journey.rb` (portable, leaves evidence)

```sh
mise exec -- bundle exec ruby .agents/skills/verify-athleteace/scripts/journey.rb <run-name> <journey-label> <steps-file|->
```

Steps go one per line, either in a file or on stdin. The full list is in the script header:

| Step | What it does |
| --- | --- |
| `visit /path` | Loads a path. |
| `sign_in <email>` | Uses the real sign-in form with the lab password from `db/oaken/base.rb`. Fails if the page stays on `/aces/sign_in`. |
| `click <exact text>` | Clicks the visible link, button or submit with that text. |
| `click_css <selector>` | Clicks the first element that matches the selector. |
| `fill <name-or-id>=<value>` | Fills a field. |
| `expect <text>` | Checks that the page text contains the text, case-insensitively. CSS uppercases many headings. Submit inputs' labels aren't page text; check those with `expect_css`. |
| `expect_no <text>` | Checks that the page text doesn't contain the text. |
| `expect_css <selector>` | Checks that something matches the selector. |
| `expect_path <prefix>` | Checks the URL path. |
| `wait <seconds>` | Pauses. |
| `viewport 390x844` | Resizes the window. |
| `shot <label>` | Saves a screenshot and the page text. |

The script stops at the first failed step, saves a `failure` screenshot, and exits 1. It drives Chrome through `selenium-webdriver` from the Gemfile's test group, so Google Chrome must be installed.

Example:

```sh
printf '%s\n' 'sign_in lab.fan1@example.test' 'visit /play/rounds/new' 'click Start round' \
  'expect_css .round-game-progress' 'shot question' | \
  mise exec -- bundle exec ruby .agents/skills/verify-athleteace/scripts/journey.rb <run-name> rounds -
```

### Interactive: your browser tool

Point the browser tool at `http://127.0.0.1:<port>`. For example, in Claude Code desktop, use `preview_start` with `{ url }`. Use the accessible names listed in the feature files. Sign in with a lab account (below). Save screenshots into the run's evidence directory yourself.

### Accounts and data

- **Fans:** `lab.fan1@example.test`, `lab.fan2@example.test` and `lab.fan3@example.test`.
- **Moderator:** `lab.steward@example.test`.
- The password for all of these is the lab password in `db/oaken/base.rb`. Don't copy it into reports.
- **Database checks:** query the run's database with `psql "$(cat tmp/verify/<run-name>/database)" -c "…"`.

## Evidence

Evidence goes to `tmp/verify-evidence/<run-name>/<journey-label>/`. Git ignores that directory, and cleanup keeps it. Each journey leaves the following files:

- `transcript.txt`: every step with `ok` or `FAIL` and the URL after it.
- `NN-<label>.png` and `NN-<label>.txt`: a screenshot, plus the URL and visible page text.

Proof standards:

- **Take the real user path.** Use the links, buttons and forms a fan uses. Don't call controller actions with curl or change records in the console to stage a result.
- **Capture the action and the result.** Take a shot before the action and one after it, not only the final screen.
- **Check side effects in the database.** Saved answers, ratings and follows must appear as rows, so query the run's database and paste the query and its output into your report.
- **Keep stubs at outside boundaries.** Rizz sign-in, Stripe and Google are outside services. Say "not verified" for flows that need them; don't fake them.
- **Report every entry point.** When the feature map lists more than one entry point, verify each one, or report it as unverified.

## Cleanup

```sh
.agents/skills/verify-athleteace/scripts/down.sh <run-name>
```

This command does the following:

1. Stops the server PID recorded by `up.sh`. It never kills by process name.
2. Drops `athlete_ace_lab_<run-name>` through `bin/lab drop`, which refuses non-lab databases.
3. Removes `tmp/verify/<run-name>/`.

It keeps `tmp/verify-evidence/<run-name>/`. Run it after every run, including failed ones. To find leftovers, run `ls tmp/verify` and `bin/lab status`.

## Gotchas

- **Stale styles:** CSS comes from `app/assets/builds/tailwind.css`, which the `bin/dev` watcher rebuilds. If a styling change doesn't appear, run `mise exec -- bin/rails tailwindcss:build`.
- **Banner in screenshots:** every page shows the brown `LAB DB:` banner, and it appears in screenshots. Before you call a layout change wrong, compare it against the same page without your change.
- **Random preview question:** `/play/preview` picks a random player on each load. Assert the answer shape, not a specific name.
- **Evidence in a clove clone:** the evidence folder is inside the clone, and `clove rm` takes it to the trash with the clone. Copy it out first.
- **Shared code on disk:** the server reads the working tree. Another agent's uncommitted edits are live in your instance too. `doctor.sh` prints how many paths are dirty.
