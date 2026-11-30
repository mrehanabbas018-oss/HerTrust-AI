# Baseline comparison — 11 November 2026

Source: owner-supplied `Supabase Snippet Untitled query.csv` found in Downloads (one row, schema_metadata column). Parsed schema-only reference retained in `supabase/staging/reference_schema_metadata.json`. No hosted connection was made and neither database was modified.

| Area | Exported structure and correction |
| --- | --- |
| sellers | Added missing language text DEFAULT 'en'; retained column order and nullable created_at. UUID PK/FK to auth.users with ON DELETE CASCADE. |
| expenses | FK corrected from auth.users to public.sellers; amount > 0 constraint restored; spent_on DEFAULT CURRENT_DATE restored; removed invented created_at and note DEFAULT ''. Six columns total. |
| delivery_records | completed_steps and created_at corrected to NOT NULL, retaining defaults; no order_id before migration. Ten columns total. |
| Policies | Exact 3 seller, 4 expense and 4 delivery policy names, roles, commands and ownership predicates restored. All are permissive and authenticated-only. UPDATE checks old and new seller ownership. |
| RLS/ownership | All three: RLS enabled, FORCE RLS false, postgres owner. Baseline requires postgres. |
| Grants | Authenticated seller SELECT/INSERT/UPDATE; expense/delivery CRUD. postgres/service_role ALL; no anon/PUBLIC table grants. Exported column privilege rows align with table grants. |
| Constraints/indexes | Exact constraint names, primary keys and idx_delivery_records_seller_id reproduced; removed invented expense/created_at indexes. |
| Triggers | No custom triggers on any of the three tables; none added. |

Migration compatibility: sellers.id is a UUID primary key; expense records/policies remain untouched; delivery_records.seller_id is UUID NOT NULL and order_id is absent. Five business tables are absent in the export. The migration can therefore take its intended starting-state path. It adds only nullable order_id/FK/index to delivery metadata while preserving existing table records/policies/grants. ht_order_json remains VOLATILE / SECURITY INVOKER with empty search_path and restricted EXECUTE. This remains source/metadata review, not a hosted execution result.

Test instructions (all SQL still requires approval):

1. Owner-supplied references compared: Dev `liqlqasqyatjxayqfwpr`, Test `fpqjljndeuxnukxyvghp`; they differ. Before approved execution, verify the active target matches Test. No live connection was used to validate either reference.
2. In the verified fresh Test project, as postgres, run 01_baseline.sql. Run 00_schema_metadata.sql there and compare with reference_schema_metadata.json: same columns/defaults/constraints/policies/grants/triggers/indexes. Differences in PostgreSQL deparser formatting are not structural differences; grant capabilities such as MAINTAIN depend on server version.
3. Run the corrected ../migrations/20261109_business_integration_review.sql in full. Rerun 00 only on Test: the three original tables retain metadata, with only delivery order_id/FK/index additions expected. Five new tables now exist. No existing row count should change.
4. Run 03_fixtures.sql, then 04_regression.sql in one connection. Require its PASS row with no preceding error and final ROLLBACK. This validates immediate total 2950/two items/500 advance, retry counts, partial/final collection and seller isolation. Dummy fixtures commit; regression mutations roll back.
5. Run 05a and 05b on two persistent connections. Require different backend PIDs and observable B blocking until A commits; both assert immediate total 2200/one item/500 received. Run 06 and require PASS. Repeat with a new consistent request UUID and A rollback.
6. After separate cleanup approval, run 07 only on Test; verify dummy identities and owned rows are gone. Keep the baseline/migration installed.

No credentials or project references were extracted from the existing Flutter client configuration. No Flutter code or Git history changed. Actual SQL compilation, RLS tests and concurrent executions remain pending approval and a verified test-project connection. See staging/README.md for full session and failure-handling instructions.

Project-reference follow-up: owner confirmed separate projects on 11 November 2026. Preparation is ready for approval of baseline, migration, fixture and regression execution on Test only. No hosted operation has been approved or executed by this handoff. Owner-run SQL Editor is available as the documented route; assistant execution still requires an approved test-only connection. Concurrent tests and destructive dummy cleanup remain separate scopes.