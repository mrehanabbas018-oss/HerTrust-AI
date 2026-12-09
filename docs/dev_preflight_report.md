Update: owner reports Supabase Free with no project backups and counts sellers=2, expenses=1, delivery_records=2. Complete compatibility findings remain pending. Superseding manual backup procedure (public + Auth + Storage metadata, not the earlier public-only scope): docs/dev_manual_backup_windows.md. Single-result inspection: supabase/dev_preflight_single_result.sql. No backup has been created by the assistant.
# Dev preflight — 13 November 2026

Authorization: read-only preflight only on Dev liqlqasqyatjxayqfwpr. No migration, cleanup, backup export, restore, DDL or DML executed.

## Local findings

Reviewed docs/dev_database_deployment_plan.md. Current migration SHA-256 matches the documented value exactly:

ED56A29C2E98F81CB85F43001E9B3A8B04D559CA82C39E52FAE9AD893169DF99

There is no callable Supabase/database connector, no configured PostgreSQL environment-variable names, and no separate approved Dev database connection configuration available in this session. Existing Flutter client configuration was not read or repurposed: publishable app credentials are not an owner SQL connection. User-operated psql sessions from prior testing are not controlled by this assistant. No live Dev query was attempted. Prior owner-provided metadata fits the migration, but does not prove the current schema is unchanged.

## Manual read-only preflight

1. Open Dev in Supabase and independently confirm project reference liqlqasqyatjxayqfwpr.
2. Run supabase/dev_readonly_preflight.sql in its SQL Editor as postgres. It uses a read-only repeatable-read transaction. Return metadata/count results, not keys or connection strings. On any error stop and roll back the failed transaction.
3. Expect sellers/expenses/delivery_records present, all five business relations/types absent, no proposed RPC names/overloads, no conflicting ht_ relations or delivery constraint. Existing ht_ objects require individual review; do not delete them. Confirm sellers UUID PK, delivery seller_id UUID NOT NULL and order_id still absent. Compare original columns/constraints/grants/indexes/policies/triggers with the retained metadata using the existing 00_schema_metadata.sql if needed; no row contents are required.
4. Preserve original counts and policy/grant metadata for post-migration comparison. Unexpected functions, triggers, existing business tables, incompatible columns, absent owner privileges or schema drift are blockers requiring review. Zero rows are acceptable; RLS-filtered counts are not reliable baseline counts.

## Backup/recovery options — availability not yet established

Open Database → Backups for Dev and record plan, latest successfully completed backup timestamp, retention/expiry and available restore actions. Do not click Restore. Managed daily backups and PITR availability depend on plan/add-ons. Record PITR's actual earliest/latest restorable timestamps, not merely that it is enabled. A backup made before recent seller writes may not meet the required recovery point. If PITR/capacity/paid changes are needed, get approval first. Follow https://supabase.com/docs/guides/platform/backups.

If an adequately recent managed backup is available, verify its status and documented recovery steps, storage coverage and expected downtime. Restore overwrites database state and needs separate approval. Supabase database backups do not include Storage object file contents; secure those separately if used. Edge Function deployments, Secrets and project settings also require a separate recovery inventory without revealing values. See https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore.

If no suitable managed recovery point exists, request approval for a logical backup export. The installed Command Line Tools include pg_dump and pg_restore; no local server is necessary. A migration-scoped public-schema archive can be created with the following AFTER export approval, using only private Dev host input and a hidden password prompt:

```powershell
$devHost = Read-Host 'Verified Dev session-pooler host'
$backupFile = Read-Host 'New archive path in an existing encrypted private backup folder OUTSIDE this repository'
if (Test-Path -LiteralPath $backupFile) { throw 'Do not overwrite an existing backup' }
$env:PGSSLMODE = 'require'
$tools = 'C:\Users\Muhammad Rehan\AppData\Local\Programs\PostgreSQL\Client18\bin'
& "$tools\pg_dump.exe" -W --host=$devHost --port=5432 --username=postgres.liqlqasqyatjxayqfwpr --dbname=postgres --format=custom --schema=public --file=$backupFile
if ($LASTEXITCODE -ne 0) { throw 'Backup failed; do not deploy' }
& "$tools\pg_restore.exe" --list $backupFile > $null
if ($LASTEXITCODE -ne 0) { throw 'Archive unreadable; do not deploy' }
Get-Item -LiteralPath $backupFile | Select-Object Length,LastWriteTime
Get-FileHash -LiteralPath $backupFile -Algorithm SHA256
```

This archive includes public table data/schema/policies/grants/functions, and may contain sensitive function bodies/data. Protect it as production data, never commit/upload it to chat. It is NOT a complete Supabase project backup: auth identities, roles, storage and managed-schema dependencies are outside this scoped dump. It is not a replacement for a validated full recovery plan. For full logical migration use Supabase's supported roles/schema/data backup workflow, with separately approved tooling and protected output. Do not dump role passwords. A version mismatch or pg_dump error blocks backup rather than justifying ignored errors.

Archive listing/file hashes verify file readability/integrity, not recoverability. After separate approval, rehearse restore into a NEW disposable recovery project with the required managed-schema dependencies; do not overwrite the existing staging evidence project or Dev. Verify counts, ownership, grants, RLS, RPCs and any auth dependencies. Record exact restore procedure, recovery point and recovery time. No restore commands are authorized here.

## Readiness decision

NOT YET CLEARED for deployment: hash verified, staging passes owner-reported, but current Dev results and a confirmed suitable recovery point are missing. Any staging coverage gaps remain documented in the deployment plan. Next action: owner executes the read-only preflight and checks backup availability, then supplies metadata/results and backup status only. A further explicit approval is required before exporting data or executing the migration. No need to repeat Flutter development tests for this documentation-only work.
