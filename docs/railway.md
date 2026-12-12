# Deploy AthleteAce on Railway

Use the AthleteAce Railway project's `staging` environment for the first deployment.
Run Rails with `RAILS_ENV=staging` (backed by `config/environments/staging.rb`). If
a service still runs with `RAILS_ENV=production`, `RAILWAY_ENVIRONMENT_NAME=staging`
is also honored as a safety guard for non-production mail and search-indexing protections.

## Configure the services

Create a Postgres service and an `athleteace-staging` web service. Use the repository's
Dockerfile. It fetches the public seed catalog and importer at the commits recorded
by the application's submodules. When either submodule changes, update its Dockerfile
commit too. The private UGC backup repository is not required to boot the application.

The image contains the seed manifests but no canonical media files. During explicit
seed ingestion, the application fetches files from their pinned GitHub commit,
verifies their checksums and sizes, and stores them on the persistent volume.

Set these web-service variables:

| Variable | Value |
|---|---|
| `RAILS_ENV` | `staging` |
| `DOPPLER_TOKEN` | Read-only Doppler service token (`athleteace/stg`); injects app secrets at runtime via `doppler run` in [docker-entrypoint](../bin/docker-entrypoint) (`--preserve-env` keeps Railway DB/port/env vars intact) |
| `RAILWAY_RUN_UID` | `0` |
| `PORT` | `3000` |
| `HTTP_PORT` | `80` |
| `SOLID_QUEUE_IN_PUMA` | `true` |
| `SKIP_SEEDS` | `1` |
| `BUNDLE_GITHUB__COM` | `x-access-token:<read-only MainCharacter repository token>` from Doppler (needed at Docker build time and on Railway) |
| `SECRET_KEY_BASE` | Staging-only secret in Doppler `athleteace/stg` |
| `MAIN_CHARACTER_ENDPOINT` | Injected from Doppler `athleteace/stg` (MainCharacter staging HTTPS origin) |
| `MAIN_CHARACTER_SCOPE` | Injected from Doppler `athleteace/stg` (`athleteace.staging`) |
| `MAIN_CHARACTER_API_TOKEN` | Injected from Doppler `athleteace/stg` (AthleteAce client credential in MainCharacter) |
| `POSTSHIBA_API_KEY` | Injected from Doppler `athleteace/stg`; omit to save mail to files |
| `POSTSHIBA_CLUSTER_ID` | Injected from Doppler `athleteace/stg` (optional PostShiba cluster ID) |
| `MAIL_FROM` | Verified sender in Doppler, such as `AthleteAce <accounts@mail.athleteace.win>` |
| `APP_HOST` | Public host used in email links; staging defaults to `begin.athleteace.win` |
| `MAILER_TEST_RECIPIENT` | Injected from Doppler `athleteace/stg`; required when enabling PostShiba in staging |
| `STRIPE_SECRET_KEY` | Injected from Doppler `athleteace/stg` |
| `STRIPE_WEBHOOK_SECRET` | Injected from Doppler `athleteace/stg` |
| `BACKUP_BUCKET` | Injected from Doppler `athleteace/stg`; dedicated Railway backup bucket (`athleteace-backups`) |
| `BACKUP_ENDPOINT` | Injected from Doppler `athleteace/stg` (`https://t3.storageapi.dev`) |
| `BACKUP_REGION` | Injected from Doppler `athleteace/stg` (`auto`) |
| `BACKUP_ACCESS_KEY_ID` | Injected from Doppler `athleteace/stg` |
| `BACKUP_SECRET_ACCESS_KEY` | Injected from Doppler `athleteace/stg` |
| `DATABASE_URL` | `${{Postgres.DATABASE_URL}}` (stays on Railway) |
| `CACHE_DATABASE_URL` | `postgresql://${{Postgres.PGUSER}}:${{Postgres.PGPASSWORD}}@${{Postgres.PGHOST}}:${{Postgres.PGPORT}}/athleteace_staging_cache` (stays on Railway) |
| `QUEUE_DATABASE_URL` | `postgresql://${{Postgres.PGUSER}}:${{Postgres.PGPASSWORD}}@${{Postgres.PGHOST}}:${{Postgres.PGPORT}}/athleteace_staging_queue` (stays on Railway) |
| `CABLE_DATABASE_URL` | `postgresql://${{Postgres.PGUSER}}:${{Postgres.PGPASSWORD}}@${{Postgres.PGHOST}}:${{Postgres.PGPORT}}/athleteace_staging_cable` (stays on Railway) |

Set the Postgres service's `POSTGRES_DB` to `athleteace_staging`. Use separate
databases on the same server for the primary data, cache, queue, and cable schemas.
The Postgres role must be able to create the three additional databases.

Mount a persistent web-service volume at `/rails/storage`. `RAILWAY_RUN_UID=0` lets
the application write to Railway's root-owned volume, as described in
[Railway's volume permissions](https://docs.railway.com/volumes#permissions).
Route the public Railway
domain to port `80`. Set the health check to `/up` and the pre-deploy command to
`./bin/rails db:prepare`. `SKIP_SEEDS=1` leaves seed ingestion disabled while Rails
creates and migrates all four databases. After MainCharacter is ready and the consumer
connection is verified, run `SKIP_SEEDS=0 bin/rails db:seed` explicitly.

## Check the first deployment

Deploy the reviewed setup branch. Require a successful image build, database
creation and migration, and a `200` response from `/up`. A failed build, nonzero pre-deploy
exit, or another health response means the deployment failed. Check the home page
before importing seeds. After ingestion, check a seeded Figure or Team page.

Configure Google sign-in using [the Google sign-in instructions](google-sign-in.md).
Store `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` in Doppler `athleteace/stg`,
copy them to the Railway staging service, and register its HTTPS
`/aces/auth/google_oauth2/callback` redirect URL with Google. Google sign-in remains
disabled until both variables are present. Email confirmation also needs the
[mail settings](email.md). See also [shout-out payments](https://linear.app/athleteace/document/athleteace-publishing-paid-reach-and-moderation-b04e91523b41) for Stripe setup
and [database backups](backups.md) for nightly bucket dumps and GFS retention.

The private MainCharacter client gem tracks the `rename-main-character` branch in the Gemfile. Keep
`SKIP_SEEDS=1` until MainCharacter is healthy, the AthleteAce credential works, and the MainCharacter
place catalog has been loaded. After importing seeds, use `main_character:sync_places` and
`main_character:sync_figures` to adopt the MainCharacter codes.

Catalog ingestion also downloads pinned files from the public media repository
into Active Storage on `/rails/storage`. The media repository is not a submodule,
and Docker builds do not download media. After ingestion, run
`bin/rails seeds:assets:verify` to check every stored canonical media file against
its recorded size and SHA-256. A missing or changed file fails this check. See
[seed media](https://linear.app/athleteace/document/athleteace-rebuilding-the-catalog-without-losing-the-conversation-9fb53fe5f1f7) for source reconciliation and resume behavior.
Once figure synchronization finishes, run
`bin/rails main_character:refresh_names` to populate the authorized display-name cache.
The production job schedule polls name changes every five minutes and revalidates
the cache at 4am each day. Figures awaiting identity review remain in MainCharacter's
review workflow.


### Player shots

Admins can upload images from **Sports data → Shots**, filter by a descriptive
tag, and tag players after upload. A Capture links a Shot to a Player.
Each Capture has its own selection weight. Zero keeps the tag and skips
the Shot in rotation. Uploaded images use the existing Active Storage volume.

To load the 15 generated portraits into a development database, set
`PORTRAIT_DIR` to the directory containing the three
`fictional_<sport>_players` folders and run `mise exec -- bin/rails shots:import_samples`.
The task uploads them as unassigned Shots tagged `sample`, `portrait`, and their
sport. It reports how many files it added out of 15 and exits nonzero if the
expected files are missing or an upload fails. A successful replay adds zero.
Image recognition skips Shots tagged `sample`.

### Uploading Shots from an agent

Issue a credential in the target environment with
`bin/rails 'shots:issue_token[Portrait agent]'`. The command prints the token ID
and the bearer secret once. Give the secret to the agent through its secret
store. To revoke access, run `bin/rails 'shots:revoke_token[TOKEN_ID]'` in the
same environment.

Send one multipart request per file. The `metadata` part is a JSON object.
Both `tags` and `captures` may be omitted. A Capture accepts a local Player
entity code, its `MIC-ALA-` form, or a registered alias. Weight defaults to 1.

```bash
curl --fail-with-body "$ATHLETEACE_URL/api/v1/shots" \
  -H "Authorization: Bearer $SHOT_UPLOAD_TOKEN" \
  -H "Idempotency-Key: portrait-2026-001" \
  -F 'image=@portrait.png' \
  --form-string 'metadata={"tags":["portrait"],"captures":[{"player_entity_code":"PLAYER-EXAMPLE","weight":4}]}'
```

Keep the same key and payload when retrying a file. The endpoint returns
`201` for a new Shot, `200` for a replay, or `409` if the same token reuses a key
with a different payload. The response includes the Shot ID, image path,
tags, and Captures with their weights and canonical Player codes. Images
may be up to 25 MB. An invalid image, tag, player code, or weight rejects
the upload as a whole.
