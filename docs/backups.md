# Database Backups

AthleteAce backs up its primary PostgreSQL database as compressed custom-format dumps (`pg_dump --format=custom --compress=9 --no-owner --no-acl`) to a dedicated **Railway Storage Bucket** (S3-compatible Tigris object storage), with app-side Grandfather-Father-Son (GFS) retention and audit tracking in `backup_runs`.

## Environment Variables (`BACKUP_*`)

All backup variables use the `BACKUP_` prefix so they never collide with Active Storage or third-party S3 settings:

| Variable | Default | Purpose |
|---|---|---|
| `BACKUP_BUCKET` | — (required to enable) | Dedicated Railway Storage Bucket name (`athleteace-backups`) |
| `BACKUP_ENDPOINT` | — (required to enable) | S3-compatible endpoint URL (`https://t3.storageapi.dev`) |
| `BACKUP_ACCESS_KEY_ID` | — (required to enable) | Bucket S3 access key ID (stored in Doppler) |
| `BACKUP_SECRET_ACCESS_KEY` | — (required to enable) | Bucket S3 secret access key (stored in Doppler) |
| `BACKUP_REGION` | `auto` | Bucket region |
| `BACKUP_PREFIX` | `pg/<Rails.env>` | Key prefix inside the bucket (e.g. `pg/staging`, `pg/production`) |
| `BACKUP_FORCE_PATH_STYLE` | `false` | Set `true` only if an S3 endpoint requires path-style URLs |
| `BACKUP_RETENTION_DAILY` | `7` | Newest backup kept per distinct UTC day |
| `BACKUP_RETENTION_WEEKLY` | `4` | Newest backup kept per distinct UTC ISO week (`%G-W%V`) |
| `BACKUP_RETENTION_MONTHLY` | `6` | Newest backup kept per distinct UTC month (`%Y-%m`) |
| `BACKUP_STALE_AFTER_HOURS` | `36` | Threshold after which `/admin` marks backup health `Stale` |

Staging credentials live in Doppler `athleteace/stg`. If none of the four required variables are present (for example in local development or CI), scheduled runs record a `skipped` `BackupRun` and return cleanly. Partial configuration raises `DatabaseBackup::Config::ConfigurationError`.

## Schedule, Retention, and Container Tooling

- **Solid Queue recurring job:** `DatabaseBackupJob` runs via `config/recurring.yml` (`production` and `staging`) every day at **04:15 UTC**.
- **PostgreSQL 18 client:** The Docker runtime image installs `postgresql-client-18` from `apt.postgresql.org` so `pg_dump` matches Railway's PostgreSQL 18 server without version mismatch errors.
- **GFS retention (`DatabaseBackup::Retention`):** After every upload, old backups matching `*_YYYYMMDD_HHMMSSZ.dump` under `BACKUP_PREFIX` are pruned down to the newest `7` daily + `4` weekly + `6` monthly snapshots (capped at roughly 17 objects). Unrelated files in the bucket are never touched, and the newly uploaded dump is always protected.
- **Admin Overview (`/admin`):** `Admin::Overview` surfaces current backup health (`Healthy`, `Stale`, `Failed`, `Not recorded`, `Not configured`), last verified completion timestamp, dump size, and retained count.

## Rake Tasks

Run via `doppler run` (or inside a deployed Railway container):

```bash
bin/rails backup:run     # Create dump, upload, enforce GFS retention, record BackupRun
bin/rails backup:list    # List stored backups under BACKUP_BUCKET/BACKUP_PREFIX
bin/rails backup:status  # Inspect latest BackupRun and last successful backup age
```

## Accessing Backup Files Outside Code (`rclone` / GUI Clients)

Railway Buckets do not provide an in-browser file explorer, so inspect or download files with any S3-compatible client (`rclone`, Cyberduck, Transmit) using the credentials from Doppler (`athleteace/stg` or `athleteace/prd`) or the bucket's **Credentials** tab in Railway.

Without storing permanent plaintext credentials on disk, inject them from Doppler for a single `rclone` command:

```bash
doppler run --project athleteace --config stg -- sh -c '
  RCLONE_CONFIG_AA_TYPE=s3 \
  RCLONE_CONFIG_AA_PROVIDER=Other \
  RCLONE_CONFIG_AA_ENDPOINT="$BACKUP_ENDPOINT" \
  RCLONE_CONFIG_AA_REGION="${BACKUP_REGION:-auto}" \
  RCLONE_CONFIG_AA_ACCESS_KEY_ID="$BACKUP_ACCESS_KEY_ID" \
  RCLONE_CONFIG_AA_SECRET_ACCESS_KEY="$BACKUP_SECRET_ACCESS_KEY" \
  rclone lsf "aa:$BACKUP_BUCKET/pg/staging"
'
```

Replace `rclone lsf` with `rclone copy "aa:$BACKUP_BUCKET/pg/staging/<file>.dump" ./` to download a single dump or `rclone sync "aa:$BACKUP_BUCKET" ~/Backups/athleteace` to pull an off-Railway copy.

## Restoring from a Dump (CLI-Only)

Restores are intentionally **CLI-only** (never exposed as destructive buttons on `/admin`). Always restore into a scratch or target PostgreSQL 18+ database first and verify before swapping traffic:

```bash
pg_restore \
  --clean \
  --if-exists \
  --no-owner \
  --no-acl \
  --dbname="$TARGET_DATABASE_URL" \
  path/to/backup_YYYYMMDD_HHMMSSZ.dump
```
