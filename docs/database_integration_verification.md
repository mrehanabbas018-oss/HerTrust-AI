# Database verification status — 13 November 2026

Current status: owner-reported staging regression and commit/retry concurrency tests PASSED on HerTrust-AI-Test (fpqjljndeuxnukxyvghp). No assistant-hosted execution or Dev deployment has occurred.

- 04_regression.sql: owner reported PASS.
- Read-only rollback checks: owner reported all seven results TRUE. Retained as reported; the full result set was not independently inspected here.
- Session A COMMIT and session B concurrent retry COMMIT: owner reported successful, both returned the same order ID.
- Verified values reported: total 2200, advance 500.
- 06_concurrent_verify.sql: owner reported "PASS: one order, one item and one advance after concurrent retry".
- Different backend PID/blocking evidence was part of the procedure but not included in the latest report; retain terminal evidence before claiming it independently verified. A-ROLLBACK/B-creates branch remains unreported, as do concurrent payment-settlement races and real authenticated HTTP/device tests.

The stale local-tool blocker below is historical: psql 18.7 was installed and testing used the separate hosted Test project. See docs/dev_database_deployment_plan.md for current deployment gates and exact cleanup scope. Cleanup and Dev migration remain unapproved and unexecuted.

---
## Historical review (superseded by the current status above)
# Database integration verification � 9 November 2026

Status: BLOCKED � actual PostgreSQL/Supabase integration tests have not run.

## Compatibility supplied by the project owner

The live read-only check confirmed delivery_records.seller_id is UUID NOT NULL, order_id is absent, four authenticated seller-specific delivery policies exist (SELECT/INSERT/UPDATE/DELETE), no custom delivery triggers exist, and all five new business tables are absent. These findings match the migration guards. They were supplied by the owner; this verification did not connect to the live project.

## Local environment checks

- psql, postgres, pg_ctl, initdb, Supabase CLI, Docker and Podman were not found on PATH.
- Common Windows installation directories and uninstall registry entries did not reveal PostgreSQL, Supabase, Docker or Podman installations.
- Process/service checks did not detect a running PostgreSQL/Supabase/Docker environment; standard local ports 5432, 54321 and 54322 had no detected listeners.
- wsl --list --verbose reported Windows Subsystem for Linux is not installed.
- The repository has SQL migration/review files but no detected local Supabase config.toml or container configuration.

These checks found no usable existing local database. They do not exclude an installation in an unknown custom path. No tools were installed, services started, credentials read, live connections made, or SQL executed.

## Source review

Reviewed supabase/migrations/20261109_business_integration_review.sql and docs/order_creation_database_test_plan.md. No additional SQL correction was identified by source inspection. ht_order_json remains VOLATILE, SECURITY INVOKER with empty search_path, seller ownership filtering and revoked client EXECUTE. Order creation invokes it after all inserts. Confirmed advances require explicit payment method/confirmation, are written once by order creation, and are constrained to one advance per order. Order retries validate their original payload; subsequent payments retain row locking, request UUID checks and transactional aggregate updates. New-table RLS, restricted grants and composite seller references remain in place; existing delivery policies are not replaced.

Source review is not PostgreSQL compilation or execution. Order creation, immediate item visibility, advances, retries, payment settlement and two-seller isolation are NOT database-tested. The existing test plan covers creation and isolation, but must also be exercised for later payment RPCs: record a 250-rupee collection after a 500-rupee advance, assert paid_amount=750 and two ledger rows; retry the same payment UUID and assert unchanged counts/totals; change its payload and assert rejection; settle the remaining balance and assert paid status; reject overpayment and other-seller order references without writes.

## Next approval needed

Provide the path/connection details for an already running isolated local test database, or approve installation and startup of a local testing environment. Do not provide live credentials in chat. A plain PostgreSQL harness must emulate Supabase auth.uid(), roles and grants and reproduce the existing tables/policies with synthetic records; a Supabase local stack permits additional real authenticated Data API checks. Neither approach should import customer data or live secrets.

Do not treat the migration as database-tested or approved for live execution. Deployment instructions should be finalized after the isolated tests pass. No Flutter source changed in this review, so Flutter tests were not repeated.
