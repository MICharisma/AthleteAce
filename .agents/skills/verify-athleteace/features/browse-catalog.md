# Browse the catalog

Anyone can explore the sports catalog: sports, leagues, conferences, divisions, teams, players, stadiums and places. Index pages are paginated. A record's page links to related records, and filtered lists such as `/teams/<id>/players` scope one resource by another.

## Sub-features

- `browse-hub`: `/browse` groups the links under "Sports data" (Player Groups, Sports, Leagues, Conferences, Divisions, Teams, Players, Stadiums) and "People and interests".
- `browse-index`: each index lists records with pagination (`.pagy.series-nav`), and later pages respond.
- `browse-show`: a record page shows its name as the `h1.page-title` and links to related records.
- `browse-filtered`: `/teams/<id>/players` lists only that team's players under a `Players` heading, with breadcrumbs back to the team.
- `browse-empty`: a filtered list with no records shows an empty state, not an error.

## How to get to it (user POV)

- Choose `Browse sports` on the home page, or `Browse` in the Play side navigation.
- Choose `Players` or `Teams` in the Feed side navigation.
- Follow links from any team, league or player page.

## Driving it with journey.rb

Preconditions: a healthy run. Pick a team with players: `psql "$(cat tmp/verify/<run>/database)" -Atc "select t.id, t.name from teams t join players p on p.team_id=t.id group by t.id order by count(*) desc limit 1"`.

- **Hub.** Run `visit /`, `click Browse sports`, `expect Sports data`, `shot hub`.
- **Index and pages.** Run `click Teams`, `expect_path /teams`, `expect_css .pagy.series-nav`, `shot teams`, `visit /teams?page=2`, `expect_css h1`.
- **Show.** Run `visit /teams/<id>`, `expect <team name>`, `shot team`.
- **Filtered.** Run `visit /teams/<id>/players`, `expect Players`, `shot team_players`. Compare the listed names against `select first_name, last_name from players where team_id='<id>' order by last_name limit 10`.

## Gotchas

- Record ids are UUIDs. Take them from the database, not from guessed integers.
- Filtered routes go one level deep only (`/teams/<id>/players/<id>`). Deeper nesting isn't routed.
- The side navigation changes with `?side=feed` or `?side=play`, so the same index can look different depending on the link that led there.
