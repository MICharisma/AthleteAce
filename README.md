# AthleteAce

AthleteAce runs on Ruby 4.0.10, Rails 8.1.4.1, and PostgreSQL. Ruby is pinned in
`.ruby-version` and `mise.toml`.

See [Railway deployment](docs/railway.md) for staging configuration and the first-deploy checks.

## Local accounts

In development, registration on a host ending in `.test` confirms the account immediately without a confirmation email. Signing in on that host also confirms an existing unconfirmed account after a correct password and retains the saved return page.

Email/password signups on other hosts and environments keep the normal email confirmation flow. [Google sign-in](docs/google-sign-in.md) uses Google's verified email and automatically links matching accounts. [Sign in with Rizz](https://linear.app/athleteace/document/athleteace-publishing-paid-reach-and-moderation-b04e91523b41) connects an existing account to Rizz or creates one from a verified Google email.

Registration asks for a handle and display name. Handles use 3–24 letters, numbers, or underscores, are stored in lowercase, and are unique without regard to case. System names such as `admin`, `moderator`, and `athleteace` are reserved. Handles stay fixed after selection. Display names can change and have a 60-character limit.

Existing accounts choose a handle and display name after their next sign-in, then return to their saved destination. An already signed-in account without a handle also completes this setup before using the app. Sign-out, account security settings, and appearance controls remain accessible during setup.

Open **Profile** in the account menu to view or edit your display name and initials-avatar color. Public attribution and moderation views show the name and handle, with a generic Ace label for older accounts that have not completed setup. Email remains in private account settings. Photo uploads are not included.

## Local development

Activate the pinned Ruby with mise, make sure PostgreSQL is running, then run:

```sh
bin/setup --skip-server
bin/dev
```

`bin/dev` starts Rails and the Tailwind CSS watcher.

## Optional manual checks

Tests and analysis tools remain available when useful; they do not run automatically:

```sh
RAILS_ENV=test bin/rails db:prepare tailwindcss:build
bundle exec rspec
bundle exec rubocop
bundle exec brakeman
bin/importmap audit
```

Browser tests also need Google Chrome. Build Tailwind before browser tests so
visibility and navigation checks use the application's CSS.

## CI deferred until launch

The GitHub Actions CI workflow is disabled, and its workflow file, `bin/ci`, and
`config/ci.rb` have been removed. Pull requests and pushes to `main` do not run the
former test/security pipeline. No CI checks are required for merging.

The separate Claude Code Review and Claude mention workflows remain enabled.
Dependabot also remains enabled for dependency update proposals.

Revisit automated tests and security scans during launch preparation. The previous
CI setup can be recovered from Git history; include Tailwind compilation before
browser tests when rebuilding it. This change does not configure deployment.

Transactional mail setup and development capture: [Configure transactional email](docs/email.md).

## Architecture and roadmap in Linear

- [AthleteAce · A person, a uniform and a place in history](https://linear.app/athleteace/document/athleteace-a-person-a-uniform-and-a-place-in-history-472c492206b3)
- [AthleteAce · Practice, recall and a fair round](https://linear.app/athleteace/document/athleteace-practice-recall-and-a-fair-round-489977cf15a2)
- [AthleteAce · Rebuilding the catalog without losing the conversation](https://linear.app/athleteace/document/athleteace-rebuilding-the-catalog-without-losing-the-conversation-9fb53fe5f1f7)
- [AthleteAce · Publishing, paid reach and moderation](https://linear.app/athleteace/document/athleteace-publishing-paid-reach-and-moderation-b04e91523b41)
- [AthleteAce · Browsing, filters and the interface roadmap](https://linear.app/athleteace/document/athleteace-browsing-filters-and-the-interface-roadmap-20a54e7df442)
