# Shout-out feed

The public feed lists fans' shout-outs about players and teams as cards (`.shout-out-card`), updating live over Turbo Streams. The leaderboard ranks the most shouted players and teams.

## Sub-features

- `feed-latest`: `/feed` has the heading `Shout-outs` and cards that show a message, targets and a byline.
- `feed-leaders`: `/feed/leaders` has the heading `Most shouted`.
- `feed-target`: a card's target links to that player's or team's page.
- `feed-empty`: with no approved shout-outs, the feed shows an empty state. Check this on an `ingest_lab` run, which has no Oaken shout-outs.

## How to get to it (user POV)

- Choose `Feed` in the top bar. The home page's `Read the feed` also links there.
- Choose `Leaders` in the Feed side navigation.

## Driving it with journey.rb

Preconditions: a healthy `happy_path` run, which seeds approved shout-outs.

- **Latest.** Run `visit /`, `click Read the feed`, `expect Shout-outs`, `expect_css .shout-out-card`, `shot feed`.
- **Leaders.** Run `click Leaders`, `expect_path /feed/leaders`, `expect Most shouted`, `shot leaders`.
- **Count.** Compare the number of cards on the first page with the approved shout-outs: `select count(*) from shout_outs where moderation_status='approved'`. Check the column names with `\d shout_outs` first.

## Gotchas

- The feed morphs in place when a new shout-out arrives. Take shots right after loading, before another run's writes can land. Lab runs don't share databases, so this only matters within one run.
- Pending or rejected shout-outs never appear publicly. To test them, use the moderator account on an `adversarial` run.
