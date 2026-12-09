# Final migration review — 9 November 2026

Review-only migration: `supabase/migrations/20261109_business_integration_review.sql`.
No SQL was executed and no live records or policies were modified.

- A positive advance now requires `p_advance_confirmed=true` and an explicit valid `p_advance_method`. Optional `p_advance_reference` is supported by the RPC. No cash default exists. Zero advances must have false confirmation and null payment metadata.
- The complete confirmation/method/reference forms part of the order retry payload. The same request UUID replays the existing order without creating another payment; changed payloads are rejected. One partial unique index limits advance entries to one per order. No advance trigger or separate client payment insertion exists.
- Order, items, and any confirmed advance remain one transaction. Later collections use the row-locked, idempotent payment RPC, update paid_amount once, and reject overpayment. Order advance is a component of cumulative paid_amount, never additional revenue.
- All four public write RPCs check auth.uid(), use an empty search_path, and qualify application objects. PUBLIC/anon execution is revoked; only authenticated receives explicit entry-point execute. The internal order helper has no client execute grant. New tables have seller-filtered RLS and column-specific customer/product write privileges; order/item/payment writes are RPC-only. Composite FKs enforce same-seller references, including delivery links.
- Existing sellers/expenses/delivery_records tables, records, grants and RLS policies are retained. Only a delivery order link column/FK/index is added. Existing order_id is accepted only as nullable UUID without a default and without non-null links. A non-null UUID delivery seller_id is required. Incompatibilities abort the transaction, requiring a tailored migration rather than data rewriting.

Approval concerns: owner must review the exact SQL and existing delivery column metadata/policies/triggers before execution. Existing policies are deliberately not repaired; their correctness remains a deployment prerequisite. The script expects all five business tables absent and stops otherwise. Execute through a trusted owner/migration role, never from Flutter. PostgreSQL execution, concurrent retries and two-seller RLS checks still require an approved database test/deployment; Flutter mocks cannot prove deployed SQL behavior. Refunds remain outside scope: funded orders cannot be cancelled until a reviewed refund workflow exists.

Verification: flutter analyze --no-pub passed with no issues; flutter test passed all 64 tests. git diff --check passed. SQL was reviewed as source only and was not executed.

Snapshot correction: ht_order_json is now VOLATILE, preserving SECURITY INVOKER, empty search_path, seller filtering and revoked client EXECUTE. See docs/order_creation_database_test_plan.md for immediate response, sequential/concurrent retry and isolation checks. These database tests have not been executed. No Flutter code changed in this correction; the 64-test results above refer to the prior application verification.
