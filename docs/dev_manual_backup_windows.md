Update 13 November 2026: owner reports encrypted VeraCrypt backup V:\HerTrustDevBackup\HerTrust-AI-Dev-20261113-161731.dump (251131 bytes), listing/full-readability/SHA-256 checks PASS, V: dismounted. Recovery remains unvalidated until rehearsal. See docs/restore_rehearsal_plan.md. No restore or project creation is authorized.
# Manual Dev backup on Windows — preparation only

Owner reports Free plan has no project backups; observed counts: sellers 2, expenses 1, delivery_records 2. Full current compatibility results are still missing. No assistant connection, dump, restore or migration was performed.

Installed: pg_dump, pg_restore and pg_dumpall 18.7 under `C:\Users\Muhammad Rehan\AppData\Local\Programs\PostgreSQL\Client18\bin`. Supabase CLI is not on PATH. No new installation is needed for this manual export. The migration hash still matches ED56A29C2E98F81CB85F43001E9B3A8B04D559CA82C39E52FAE9AD893169DF99.

## 1. Prepare a private location

Choose an encrypted disk/folder outside E:\FlutterProjects\hertrust_features, for example E:\HerTrustPrivateBackups. Restrict its Windows permissions to your account/approved backup administrators. Do not use a public/shared/synced folder. Backups necessarily contain private records and may contain Auth password hashes/session tokens; never share them in chat or Git. Your database connection password will not be written to a file. Auth contents are sensitive backup payload, not connection configuration.

Pause application writes and new signups during backup/count recording if practical. Otherwise the archive remains transactionally consistent, but previously observed counts might legitimately differ.

## 2. Verify Dev and export

In Supabase confirm Dev project ID liqlqasqyatjxayqfwpr, then Connect → Session pooler (5432). Do not copy a password-bearing URL. Open a fresh PowerShell window without transcription. Paste this block; it asks for the host only and for the password at pg_dump's hidden prompt. No passwords or complete connection strings enter command history. This block creates a backup folder and files locally and reads Dev; run it yourself only when ready to export.

```powershell
$tools = 'C:\Users\Muhammad Rehan\AppData\Local\Programs\PostgreSQL\Client18\bin'
$devHost = Read-Host 'Dev Session Pooler host ONLY, from the verified Dev dashboard'
if ($devHost -notmatch '^[a-zA-Z0-9-]+\.pooler\.supabase\.com$') { throw 'Unexpected Session Pooler host' }
$backupRoot = 'E:\HerTrustPrivateBackups'
$backupDir = Join-Path $backupRoot ('Dev-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
if (Test-Path -LiteralPath $backupDir) { throw 'Destination exists; do not overwrite' }
New-Item -ItemType Directory -Path $backupDir -ErrorAction Stop | Out-Null
$archive = Join-Path $backupDir 'public-auth-storage.dump'
$env:PGSSLMODE = 'require'
& "$tools\pg_dump.exe" -W --host=$devHost --port=5432 --username=postgres.liqlqasqyatjxayqfwpr --dbname=postgres --format=custom --schema=public --schema=auth --schema=storage --file=$archive
if ($LASTEXITCODE -ne 0) { throw 'Backup failed or incomplete. Stop; do not deploy.' }
& "$tools\pg_restore.exe" --list $archive > $null
if ($LASTEXITCODE -ne 0) { throw 'Archive unreadable. Stop; do not deploy.' }
Get-Item -LiteralPath $archive | Select-Object Length,LastWriteTime
Get-FileHash -LiteralPath $archive -Algorithm SHA256 |
    Export-Csv -NoTypeInformation -LiteralPath (Join-Path $backupDir 'archive-checksum.csv')
Write-Host 'Archive created. Keep its contents private. Restore rehearsal is still required.'
```

Do not use verbose output, print archive SQL, export passwords to environment variables or use a pgpass file. Read any pg_dump warning privately; on permissions/version errors stop rather than excluding Auth tables to force success. Retain failure information without credentials. This is not a role-password/global-role dump; built-in Supabase roles must already exist at recovery.

## 3. Coverage and exclusions

One pg_dump invocation captures a consistent snapshot of public application schema/data, Auth schema/data (users, identities and other dumpable Auth tables), and Storage database metadata. Public includes constraints, policies, grants, triggers, functions and sequence state. Cross-schema managed dependencies/extensions remain a restore concern. Objects in other schemas, custom global roles, project settings, Edge Function deployments and Secrets are not automatically covered. Inventory custom schemas/roles separately if any exist. Never run pg_dumpall without --no-role-passwords; no global-role export is needed by the known migration.

Storage database metadata is NOT uploaded file content. If Storage is used, preserve files with a separately approved export and record bucket/policy configuration. Keep recoverable Gemini Edge Function source and a secure recovery inventory of Secrets/settings; never print secret values into this guide or SQL output.

## 4. Verify and rehearse recovery

- Require exit code 0, nonempty file, readable archive list and a recorded SHA-256. A readable list is not proof that every table can restore. Never upload the archive for review.
- Privately inspect the archive list with pg_restore --list and confirm TABLE DATA entries for public.sellers/expenses/delivery_records and auth.users/auth.identities (and other Auth tables), plus constraints/policies/functions. Empty tables still have table-data entries. Verify the archive covers all intended custom objects. Keep counts/export timestamp with it.
- Recompute SHA-256 after copying to a second encrypted private backup location; it must match.
- Before treating recovery as validated, obtain separate approval to create/use a disposable recovery project. Do not restore over Dev or the verified Test project. Existing Supabase-managed auth/storage objects mean blindly restoring this entire raw archive can fail or overwrite managed definitions. Prepare a reviewed pg_restore TOC list: restore application definitions/data and approved Auth/Storage DATA into compatible managed schemas, respecting constraints/triggers and version-specific dependencies. No blanket --clean, ignored errors or managed-schema drops.
- Verify restored public counts (expected 2/1/2 if unchanged during backup), Auth user/identity counts, UUID links, RLS/grants, and supported login using an approved test account. Backup data is real private data even in a disposable recovery project; restrict access. Auth sessions/settings/redirects/providers may need reconfiguration; restoring session rows alone does not establish usable authentication.
- Restoration requires separate explicit approval and a reviewed Supabase-aware restore procedure. If the raw archive cannot be rehearsed safely, use the supported Supabase roles/schema/data workflow with separately approved CLI tooling. Do not deploy on the assumption a file alone guarantees recovery.

Official references: https://www.postgresql.org/docs/current/app-pgdump.html and https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore.

## 5. Return preflight metadata only

Run supabase/dev_preflight_single_result.sql in the Dev SQL Editor as postgres. It is one read-only statement returning one JSON cell. Share that JSON/CSV result, not any backup archive. It includes all three table definitions/policies/grants/indexes/triggers, counts, server version, conflicting business types/relations/RPCs/constraint names and event triggers. Expected five business tables/types and proposed RPC names remain absent. Existing platform event triggers require review, not automatic removal. SQL metadata does not prove a project's identity; verify the dashboard reference first.

Next gate: complete metadata review and validate a suitable backup/recovery procedure. Migration/cleanup remain unapproved and unexecuted.
