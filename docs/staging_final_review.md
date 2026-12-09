# Staging review — 11 November 2026

Status: preparation reviewed and corrected; database tests NOT executed.

Reviewed all eight staging SQL scripts, README, and the corrected business migration. The sequence remains baseline → business migration → committed dummy fixtures → rolled-back regression → two-session concurrency → concurrency verification → approved cleanup. A metadata inspection query has been added as preparation. No working Flutter files, Git history or live database were changed.

Corrections:

- Regression assertions verify authenticated/anon roles, no superuser/BYPASSRLS, and no business-table ownership. Positive seller-B controls verify its own order/payment operations work while seller-A reads/references fail.
- Added a positive delivery-link case and negative cross-seller delivery visibility check, plus replay of an older payment after settlement.
- Concurrent sessions explicitly use READ COMMITTED, show separate backend PIDs, and assert immediate returned JSON. Verification now counts every item as well as checking its values. Instructions prohibit one-shot execution of session A, which would roll back on disconnect.
- Added one metadata-only SQL statement for schema, policy, constraint, index, grant and trigger comparison. Exact sellers/expenses parity cannot be established from the currently supplied metadata; the baseline remains an explicitly documented reconstruction.

Migration review: ht_order_json remains VOLATILE / SECURITY INVOKER with empty search_path and revoked client EXECUTE. Order creation and payment writes remain transactional and seller-checked; composite FKs constrain customer/product/order/payment/delivery relationships. Existing seller/expense/delivery records and their RLS/grants are not replaced; only the approved delivery link metadata is added. Runtime correctness is pending database execution.

Dummy fixtures use reserved UUIDs and .invalid emails; creation fails on collisions. Fixture and concurrency writes intentionally commit so independent sessions can observe them; regression data/helper schema roll back. Cleanup targets only the two dummy identities and their owned records, but is destructive and needs explicit staging-only approval. No production project reference/credential is embedded in the staging SQL. References to HerTrust-AI-Dev in comments/docs are prohibitions, not connection targets.

Access: no callable Supabase connector, staging-specific config filename, or staging environment-variable name was found. Existing app configuration contents were not read. HerTrust-AI-Test availability remains unverified; no hosted SQL was attempted. Minimum next action: owner verifies test-project reference, supplies metadata-only inspection output, and approves running setup/migration/fixtures/regression on that project through its dashboard or an approved connection. Concurrency additionally needs two independent persistent sessions.

Verification performed: source inspection, file sequence checks, dollar-quote balance, credential-pattern scan and git diff whitespace checks. These do not compile SQL or prove RLS/transaction behavior. Full pass criteria and execution steps are in supabase/staging/README.md. Prior Flutter analysis and 64 tests were not repeated because no Flutter code changed.
