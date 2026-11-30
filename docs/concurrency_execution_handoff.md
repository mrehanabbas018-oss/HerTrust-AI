# Remaining database verification — 12 November 2026

Update 13 November 2026: owner reported regression PASS, all seven rollback results TRUE, both concurrent sessions committed the same order, and 06 PASS (total 2200, advance 500; exactly one order/item/advance). Commit/retry branch is owner-reported PASSED. Rollback concurrency branch and terminal PID/blocking evidence remain unreported. The procedure below is retained for reference; do not rerun completed tests automatically. No Dev SQL or cleanup is authorized.

## First: verify rollback

After approval, run supabase/staging/04b_verify_rollback.sql as postgres in the Test SQL Editor before starting concurrency. Every boolean must be true. The helper schema and regression business/delivery rows must be absent; committed 03 fixtures remain. A PASS message alone does not independently prove rollback. If any check fails, stop and inspect; do not delete rows or rerun fixtures automatically.

## Two persistent connections

Use an existing psql installation, or an existing database GUI with two independent session-mode consoles. PostgreSQL Command Line Tools 18.7 is now installed at C:\Users\Muhammad Rehan\AppData\Local\Programs\PostgreSQL\Client18\bin\psql.exe. Use the full path; system PATH was not changed. Obtain the Test project's direct or session-pooler parameters from its Connect panel; do not use the transaction pooler. Verify project reference fpqjljndeuxnukxyvghp in the dashboard and connection configuration. Session-pooler username generally contains the project reference; use the exact supplied username. A display name alone is insufficient.

In TWO PowerShell terminals, use the following command with Test-only host, port and username substituted from that panel. The password is entered at the hidden prompt, never in a URI or command argument:

```powershell
$testHost = Read-Host 'Test session-pooler host'
$testUser = Read-Host 'Test session-pooler username'
if ($testUser -ne 'postgres.fpqjljndeuxnukxyvghp') { throw 'Expected Test session-pooler username; stop and verify' }
$env:PGSSLMODE = 'require'
& 'C:\Users\Muhammad Rehan\AppData\Local\Programs\PostgreSQL\Client18\bin\psql.exe' -X -W -v ON_ERROR_STOP=1 --host=$testHost --port=5432 --username=$testUser --dbname=postgres
```

In terminal A:

```text
\i E:/FlutterProjects/hertrust_features/supabase/staging/05a_concurrent_session_a.sql
```

Leave A open at its prompt. Expect a connection PID and complete response: order dd...003, total 2200, paid 500, one item quantity 2 / price 1000 / cost 400. In terminal B:

```text
\i E:/FlutterProjects/hertrust_features/supabase/staging/05b_concurrent_session_b.sql
```

B reports a DIFFERENT PID and waits. While it waits, run this read-only evidence query in A, replacing the integer with B's reported PID:

```sql
select pid, wait_event_type, wait_event,
       pg_backend_pid() = any(pg_blocking_pids(pid)) as blocked_by_this_session
from pg_stat_activity where pid = <B_PID>;
```

Require wait_event_type Lock and blocked_by_this_session=true. Before B's 60-second timeout, run `COMMIT;` in A. B must return the same complete JSON and commit without errors. Then on either connection:

```text
\i E:/FlutterProjects/hertrust_features/supabase/staging/06_concurrent_verify.sql
```

Require PASS: exactly one order/item/advance, total 2200 and received 500. The scripts explicitly use READ COMMITTED and validate immediate responses. Do not use one-shot psql -f for A, or assume SQL Editor tabs persist sessions. If a statement times out, ROLLBACK the failed connection and rerun the complete transaction with the same UUID after resolving the blocker.

Repeat A/B/06 using temporary copies with dd000000-0000-4000-8000-000000000003 replaced consistently by dd000000-0000-4000-8000-000000000005. This time ROLLBACK A while B waits. B must create one complete order and commit; copied 06 must PASS. Keep both response/count results and blocking evidence. Do not rerun 04b after committed concurrency orders and expect empty counts.

## Deployment checklist — conditional on concurrency PASS

- Retain owner-reported regression PASS, read-only rollback checks, both concurrency branches, PostgreSQL version and reviewed migration SHA-256.
- Compare Test baseline metadata with reference_schema_metadata.json; verify original policies/grants/triggers were preserved after migration. Run real dummy authenticated Data API checks before claiming HTTP/login integration validation.
- Obtain explicit approval for Dev deployment of the exact business migration only. Never run staging baseline/fixtures/tests/cleanup on Dev. Confirm current Dev schema still matches reviewed starting assumptions and preserve a recoverable backup using the project's approved process.
- Execute the migration once as owner within its existing transaction. Any error requires rollback/diagnosis; do not remove guards or partially rerun statements. Verify five new tables, new-table RLS/grants, restricted RPCs and VOLATILE helper, nullable delivery link/FK/index, unchanged original policies and record counts.
- Obtain approval before smoke tests that create real hosted records. Rebuild the configured debug APK for the approved app target and perform the seller workflow/device checks. Flutter mocks alone do not establish live integration.
- Separately approve Test dummy cleanup with 07_cleanup.sql after both connections close. Preserve Test schema and test evidence. Refund/proof/background-notification limitations remain outside this migration.

Next approval scope: Test-only 04b read-only verification and the described concurrency transactions (which commit dummy orders/payments). Client installation, cleanup and Dev deployment are separate approvals. No approved database connector is currently available to this assistant; owner-run terminals are the prepared route.
