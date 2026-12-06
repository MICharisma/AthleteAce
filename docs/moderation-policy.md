# Moderation Policy (v1)

This document records the accepted v1 moderation policy for AthleteAce. It defines queue rules, overturn authority, credit handling, escalation and enforcement criteria, internal turnaround benchmarks, and v1 automation boundaries.

## Queue and review rules

- **Moderated content:** Fan-created proposals (`Quest`, `Achievement`, `Highlight`, `Spectrum`) and funded `ShoutOut` submissions require moderation review before publication.
- **Trusted creation:** Admin-created proposals are approved on creation. Admin-created `ShoutOut` submissions still require funding and review by another reviewer.
- **Funding boundary:** Unfunded `ShoutOut` posts stay outside the moderation queue and public Feed.
- **Queue ordering:** Ordinary submissions are reviewed oldest first. Custom bids do not buy queue priority.
- **Conflict-of-interest guards:** Self-review is forbidden across all roles, including admins. Reviewers cannot hide or decide posts carrying their own open report.
- **Immutability of paid submissions:** Paid `ShoutOut` submissions (message, target, and bid) are immutable after funding; author edits happen on a private draft and create a newly funded submission.

## Overturn authority and linkage

- **Authority:** Only **admins** may formally overturn a prior moderation decision—never the original reviewer, the content author, or an admin with an open report on the post.
- **Immutable audit linkage:** Formal overturns append a new immutable `ModerationDecision` linked to the original decision without rewriting or deleting history. Oversight reporting (AA-207 / AA-206) derives overturn statistics from these linked records.
- **v1 workflow:** Overturns in v1 are staff/admin-initiated through moderation review and escalation workflows (for instance, following an internal escalation or a fan request sent through existing contact/email channels). There is no public self-serve fan appeal button in v1.

## Credit handling on overturn

- **Overturning an approval (`approved` → `hidden`) on a `ShoutOut`:** Returns the full bid amount as available wallet credit.
- **Overturning a rejection or hide (`rejected` or `hidden`) on a `ShoutOut`:** Never silently re-debits an ace's wallet and never republishes a refunded `ShoutOut` for free. The formal overturn is recorded for audit and oversight, and the author submits a newly funded version via **Copy to new draft**.
- **Overturning a rejection or hide on free proposals (`Quest`, `Achievement`, `Highlight`, `Spectrum`):** Directly approves or reopens the proposal for publication.

## Escalation and enforcement criteria

Moderators and admins escalate a submission or account case to an admin via **Escalate to admin** when any of the following applies:

- Conflicts of interest (for example, a case involving a reviewer or a reviewer's own report).
- Candidate account suspensions (suspension is admin-only).
- Safety, legal, harassment, or athlete identity disputes.
- Repeat severe posting violations or ambiguous policy edge cases.
- Contested prior moderation decisions requiring an admin overturn check.

Account enforcement follows a graduated ladder:

1. **Warning:** Recorded via **Warn** (`PostingWarning`) with an optional linked submission and private moderator note. Does not block posting.
2. **Timed posting mute:** Recorded for **24 hours**, **7 days** (168 hours), or **30 days** (720 hours) (`Moderation::Policy::MUTE_DURATIONS_HOURS`). May optionally include an atomic hide + full wallet credit refund of a reported live `ShoutOut`.
3. **Account suspension:** Admin-only action in **Admin → People**, escalated by moderators when mutes are insufficient or behavior warrants disabling access.

## Internal turnaround benchmarks

Internal review benchmarks are defined in `Moderation::Policy::TURNAROUND_TARGETS`:

- **Funded `ShoutOut`s:** 24 hours (`24.hours`)
- **Free proposals (`Quest`, `Achievement`, `Highlight`, `Spectrum`):** 48 hours (`48.hours`)

These targets are **internal-only** benchmarks for queue aging and admin oversight. They are not guaranteed SLAs and must not be promised externally on checkout, wallet, or submission pages.

## Trusted aces and automation (v1)

- **Automatic clearance:** Disabled (`AUTO_CLEARANCE_ENABLED = false`). There is no trusted-ace automatic bypass in v1.
- **AI provider evaluations:** Jev and OpenAI Luna comparisons remain strictly advisory. They never publish content, mutate sports data, or override human decisions.
- **Report-count auto-hiding:** Disabled (`AUTO_HIDE_ON_REPORTS_ENABLED = false`). Open reports remain queued in the Reports inbox for reviewer action.
- **Automatic suspension:** Disabled (`AUTO_SUSPENSION_ENABLED = false`).

Any future automation introduced after v1 must preserve auditable source attribution and explicit decision records.
