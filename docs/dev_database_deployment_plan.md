Update 13 November 2026: owner reports encrypted VeraCrypt backup V:\HerTrustDevBackup\HerTrust-AI-Dev-20261113-161731.dump (251131 bytes), listing/full-readability/SHA-256 checks PASS, V: dismounted. Recovery remains unvalidated until rehearsal. See docs/restore_rehearsal_plan.md. No restore or project creation is authorized.
# Dev deployment preparation — 13 November 2026

Update: Dev read-only preflight is now authorized; migration, data export, restore and cleanup remain unapproved. Hash rechecked and matched. No approved SQL connection was available; manual queries and backup verification steps are in docs/dev_preflight_report.md and supabase/dev_readonly_preflight.sql. Current Dev readiness remains pending returned results and a suitable recovery point.

Review only. Neither project was accessed or changed during this review. No cleanup or migration has been executed by the assistant. No Flutter source or Git history changed.

## Evidence and remaining gaps

Owner reports Test fpqjljndeuxnukxyvghp regression PASS, rollback checks all TRUE, session A/B commit with identical order ID, and 06 PASS with total 2200 / advance 500 / one order / one item / one advance. Keep the terminal results with the migration version. Backend PID/blocking evidence and the A-rollback/B-creates branch were not supplied; do not mark them verified. Real authenticated Data API/device tests and concurrent payment race tests remain unreported. These are additional coverage gaps, not evidence that the reported commit/retry test failed.

## Exact cleanup scope

07_cleanup.sql uses one transaction, deleting in dependency order from delivery_records, payments, order_items, orders, customers, products, expenses, sellers, then auth.users. Every predicate restricts ownership/identity to:

- aa000000-0000-4000-8000-000000000001
- aa000000-0000-4000-8000-000000000002

It deletes ALL records belonging to these identities in those tables, not just the known concurrency order or initial fixture IDs. Deleting auth.users can also cascade to dependent rows in other tables and invoke any auth deletion triggers. The baseline metadata showed no custom triggers on the three original public tables, but auth dependencies were not inventoried. Inspect counts/dependencies on Test before approving cleanup. No tables, policies, RPCs, indexes, migration definitions or other sellers are explicitly deleted. There is no project-reference guard in this script: verified Test targeting is mandatory. Run only after both sessions have ended. Any constraint/error should roll back the transaction; never disable constraints to force cleanup. Cleanup is optional for Dev deployment and currently prohibited.

## Exact migration proposed for Dev

supabase/migrations/20261109_business_integration_review.sql

Reviewed SHA-256: ED56A29C2E98F81CB85F43001E9B3A8B04D559CA82C39E52FAE9AD893169DF99.

The file creates customers/products/orders/order_items/payments, their indexes/RLS/restricted grants and transactional seller-checked RPCs. ht_order_json is VOLATILE / SECURITY INVOKER with empty search_path and client EXECUTE revoked. Confirmed advances require explicit actual receipt and method; one advance writer and a partial unique index prevent duplicate advance entries. Retry payload checks and payment row locks preserve idempotency and balances.

Existing sellers/expenses/delivery_records are not replaced and existing policies/grants are not rewritten. Only nullable delivery order_id plus same-seller FK/index are added. Existing delivery records retain null order links. DDL may briefly lock delivery_records; schedule when seller writes are quiet. The script deliberately aborts if any new business table exists or required delivery metadata is incompatible. No seeds/backfills/cleanup are included.

## Approval and deployment sequence

1. Retain staging evidence and review the remaining coverage gaps. Obtain the owner's decision on completing the rollback concurrency branch before deployment. Compare the exact tested migration hash with the hash above; if the tested file differs, review and test that difference first.
2. Obtain explicit approval for Dev liqlqasqyatjxayqfwpr: read-only preflight/metadata/count checks and a recoverable backup through the owner's approved process. No Dev access is currently authorized. Confirm five business tables remain absent and the original schema still matches the supplied metadata. Record original table counts and policy/grant/trigger definitions without exporting customer data into logs.
3. Obtain explicit approval to execute ONLY this exact migration on Dev. Verify project reference and owner role. Never run 01_baseline, fixtures, staging tests or cleanup on Dev.
4. Execute the complete file once, honoring its BEGIN/COMMIT and stopping on errors. On failure roll back the failed transaction and diagnose; do not partially apply statements, remove guards or rerun after an uncertain commit. On success verify five tables, RLS, RPC grants/volatility, delivery FK/index, and unchanged original records/policies/grants/triggers. Refresh PostgREST schema visibility (the migration already sends NOTIFY).
5. After separate approval for test-account writes on the chosen target, verify authenticated HTTP access with two sellers: own customer/product/order/payment succeeds; cross-seller reads/references fail; a payment retry changes no balances twice. Do not use the service-role key to represent seller RLS tests.
6. Perform Flutter end-to-end testing using the existing private client configuration for the explicitly chosen project. Keep Test/Dev configs distinct and ignored; verify the configured target privately before build. SQL fixture identities have no usable login passwords, so provision real dummy login accounts through the supported auth flow. No keys need to be shared in chat.
7. Rebuild the configured debug APK if SQL/client changes occurred after the existing artifact. Test real login/PIN/biometrics, customer → product → order → partial/final payment → delivery → dashboard/profit, reminders, existing expenses, Gemini, CSV and sharing. Device connection/install approval and permitted cloud test-data writes remain necessary.

A committed migration is not safely undone by dropping its tables once business records exist. Recovery requires an approved forward fix or backup/restore plan; do not use staging cleanup as rollback. Refunds, payment proof uploads and background notifications remain outside this migration.

Recommended next action: retain the reported concurrency evidence, decide whether to complete the unreported rollback branch, then approve the specific Dev preflight/backup/deployment scope. Test cleanup is not a prerequisite and remains deferred.
