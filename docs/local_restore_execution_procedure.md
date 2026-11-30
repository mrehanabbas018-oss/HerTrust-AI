# Local restore execution procedure — PREPARED, NOT EXECUTED

Target only: hertrust_restore_lab, hertrust_recovery, 127.0.0.1:55432. Owner reports database created and empty. No hosted use. Do not execute until separately approved. This review changed local script guards only, not database objects.

Review: all 60 allowlist entries match the original TOC. Both compatibility/grant scripts now explicitly reject the wrong database, user, address or port; they previously checked address/port only. Roles are cluster-wide even when created from this database; the fixture aborts if any named role exists instead of changing it. The three NOLOGIN roles cannot authenticate and do not receive BYPASSRLS. Restored ownership is deliberately mapped to hertrust_recovery with --no-owner; source platform ownership is not reproduced.

Dependencies: auth schema plus uid/jwt/email/role helpers; auth users/identities before final FKs; public sellers/expenses/delivery/AI usage, indexes, checks, RLS and 11 policies. FK constraints are post-data, so archived data order identities before users does not itself violate an active FK on this empty target. No sequence entries are required by the selected six tables. gen_random_uuid is built into PostgreSQL 18. Auth/Storage lifecycle/session objects and public schema creation are omitted. AI function body refers to usage table created later; pg_restore normally emits check_function_bodies=false for restore. Stop if function/dependency creation nevertheless fails, rather than ignoring the error.

Possible blockers: conflicting local roles or tables; insufficient local superuser/CREATEROLE privileges; incomplete archive/allowlist; wrong mounted source; password failure; extension/type dependencies not actually selected; disk exhaustion; connection to a wrong local database. No --clean/--create, ignored errors, service startup or migration. Keep private data and restore error logs inside W:; errors can contain failing row values, so do not paste raw logs.

## Next step: read-only readiness check

Run in the existing LOCAL psql session. No setup or restore is authorized by this check:

```sql
SELECT current_database(), current_user, inet_server_addr(), inet_server_port(),
       (SELECT rolsuper FROM pg_roles WHERE rolname=current_user) AS local_superuser,
       (SELECT rolcreaterole FROM pg_roles WHERE rolname=current_user) AS can_create_roles;
SELECT rolname, rolcanlogin, rolsuper, rolbypassrls
FROM pg_roles WHERE rolname IN ('anon','authenticated','service_role');
SELECT n.nspname,c.relname,c.relkind
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname IN ('public','auth') AND c.relkind IN ('r','p','v','m','S','f');
```

Require exact target, local_superuser=true for the planned restore/role-switch procedure, no three role conflicts, and no public/auth user relations. If false or nonempty, stop and review without escalating privileges automatically. Verify source backup hash privately before restore; source archive remains unchanged.

## Approved execution phases (future, stop after every error)

1. In the confirmed lab psql session set ON_ERROR_STOP on, then include compatibility_roles_review.sql. It is transactional. Require successful COMMIT. Existing roles cause rollback; do not alter/drop them automatically.
2. From normal PowerShell, run the following ONLY after restore approval. It uses an explicit local target and a hidden local password prompt; no password files/environment variables. Preserve all mounted vaults while PostgreSQL is using W:.

```powershell
$restore = 'C:\Users\Muhammad Rehan\AppData\Local\Programs\PostgreSQL\Server18Portable\pgsql\bin\pg_restore.exe'
$archive = 'V:\HerTrustDevBackup\HerTrust-AI-Dev-20261113-161731.dump'
$list = 'E:\FlutterProjects\hertrust_features\supabase\recovery\application_auth_subset.list'
if (!(Test-Path -LiteralPath $archive) -or !(Test-Path -LiteralPath $list)) { throw 'Required input missing' }
& $restore -W --host=127.0.0.1 --port=55432 --username=hertrust_recovery --dbname=hertrust_restore_lab --use-list=$list --no-owner --exit-on-error --single-transaction $archive
if ($LASTEXITCODE -ne 0) { throw 'Restore failed; STOP. Do not run grants or rerun blindly.' }
```

The allowlist is not a target guard itself: explicit command parameters and prior readiness checks are mandatory. No data restore attempt was made by this document preparation. Transaction failure should leave the pre-existing role fixtures but no restored application objects; inspect before any retry.

3. Return to the confirmed lab psql session and include post_restore_grants_review.sql after separate inclusion in approved scope. It reconstructs original three-table grants from supplied metadata and restricts AI execution pending missing original AI ACL evidence. It does not reproduce platform-wide superusers or service_role bypass semantics. Require COMMIT.
4. Perform local-only read-only count/integrity/metadata checks. Expected public counts 2 sellers, 1 expense, 2 deliveries. AI-usage and Auth counts are not known from TOC and must be recorded, not guessed. Require zero orphan sellers/delivery/AI UUIDs against auth.users, zero orphan expenses against sellers, zero orphan identities against auth.users, and all restored FKs validated. Compare defaults/checks/PKs/indexes with reviewed source metadata. Verify four public tables have RLS and exactly the original 11 seller/expense/delivery policies.
5. Inspect table/function privileges: authenticated seller SELECT/INSERT/UPDATE; expense/delivery CRUD; no client Auth data access; AI function client execution denied intentionally. Then use BEGIN, SET LOCAL ROLE authenticated and transaction-local dummy JWT subject settings for each recovered seller, verify no superuser/BYPASSRLS and seller-specific reads. ROLLBACK every test. Do not print private rows. Owner counts alone do not test RLS. Auth helper semantics are request-setting simulation, not JWT verification. Do not invoke AI usage function because it writes.
6. Record checksum, duration, expected/actual counts, metadata and privilege differences. Recovery scope is application data plus selected Auth records; no Supabase login/Storage-file/Gemini-service recovery claim. Later stop the local server cleanly before dismounting W:; no shutdown or cleanup is executed by this plan.

Next required action: return read-only readiness results, then explicitly approve role setup, selective transactional restore and post-restore grants on this lab. Until then do not include either script or execute pg_restore against a database.
