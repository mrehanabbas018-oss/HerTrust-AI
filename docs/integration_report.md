# HerTrust AI integration — 9 November 2026

## Preservation and strategy

Main project remains `E:\FlutterProjects\hertrust_features`.
Full pre-integration backup, including uncommitted files, `.git`, local config,
and the prior APK:
`E:\FlutterProjects\hertrust_integration_20261109\main_backup`.
The initial integration used a separate reference copy at
`E:\FlutterProjects\hertrust_integration_20261109\teammate_reference\HerTrustAI`.
Treat both locations as private local copies; the backup includes local config.

The follow-up inspected the supplied extracted folder directly:
`C:\Users\Muhammad Rehan\Downloads\HerTrustAI (1)\HerTrustAI`.
All 70 relevant Dart/SQL/documentation/pubspec files match the earlier reference.
No ZIP was downloaded or extracted during this follow-up. Before further edits,
the entire current project was backed up again to
`E:\FlutterProjects\hertrust_integration_followup_20261109\main_backup`.

Follow-up fixes reuse the existing integration rather than importing duplicate
modules: Money returns to the same Home/expense-cache state; Home supports a
requested tab; Dashboard exposes cloud refresh; invoice sharing uses the teammate
ReceiptService with error handling. Customer invoices exclude seller-only direct
costs and correctly label cumulative money received. Authentication, SQL and the
private Supabase configuration were not changed by this follow-up.

The existing Expenses, Profit, Settings, AI Marketing, CSV and Safety modules
remain the foundation. Teammate Customers/Products/Orders models, screens,
security screens, risk engine, receipts, and helper widgets were reused.
Repositories were adapted because their original demo fallbacks and separate
order/item/advance writes were unsafe for live seller workflows.

One Riverpod scope and GoRouter authentication guard protect all active routes.
The original login source file remains untouched for preservation, but it is
not an alternate active authentication flow. No teammate application bootstrap,
demo Dashboard, seed data, master SQL, or backend credentials were imported.

## Integrated functionality

- Authentication: teammate signup/login, email-confirmation handling, existing
  seller profile compatibility, mandatory per-account PIN setup/unlock,
  five-attempt persisted lockout, password reset of the local PIN, optional
  biometric unlock, and a 60-second background lock.
- Security adaptation: biometric unlock cannot bypass PIN lockout; missing PIN
  storage fails closed; auth subscriptions are disposed; async PIN/biometric
  results check account identity. Android uses FragmentActivity, AppCompat
  themes, biometric permission, and disabled app backup for local security data.
- Navigation: the store icon on Home opens My business, containing Customers,
  Products, Orders/invoices, Payments, Money (existing Expenses and Profit),
  and Reminders. Existing bottom-tab navigation stays available in Home/Money.
- Customers: validated contact CRUD, duplicate-phone handling, archive/restore,
  actual order counts, history, trust score, and communication actions.
- Products: catalogue create/edit/archive, whole-rupee prices, cost and margins.
  Invalid negative/fractional money is rejected rather than silently converted.
- Orders: customer/product selection, snapshot items, history/filtering,
  status progression, risk reasons, and shareable text invoices. Draft creation
  requests carry a stable UUID across retries. Blocked customers are not offered.
- Payments: real manual received-payment entry, methods/reference, history,
  paid/outstanding amounts, overpayment validation, and a stable retry UUID.
  This is a ledger, not a bank/payment-gateway integration.
- Risk: teammate's deterministic scoring rules and bilingual advance request
  cards for unpaid orders; calculations are also enforced in the creation RPC.
  These are prototype business heuristics, not a trained or validated ML model.
- Delivery: order detail opens the existing Safety form with customer, items,
  address and scheduled date. Cloud records can link to an order through a
  same-seller FK. Standalone records retain their existing behavior. Saving a
  safety record does not automatically mark the order delivered.
- Finance: delivered orders, deduplicated by ID, feed existing Profit and
  today's Dashboard sales. Payment totals reduce outstanding balances without
  creating revenue. Missing order data is shown as unavailable, not demo sales.
- Reminders: cloud-persisted payment/delivery dates, overdue labels, order links,
  and user-initiated WhatsApp/share reminders. Settled/cancelled/completed work
  is filtered appropriately. No background notifications or automatic messages.

## Financial contract

All amounts are integer PKR. Order total = item selling totals + customer
delivery charge. Product cost comes from catalogue snapshots on the server.
Direct profit = order total - product costs - delivery cost - other direct costs.
Net profit then subtracts the existing business overhead expenses.

This corrects the teammate's original discrepancy: its total charged delivery
to the customer, but its profit omitted that delivery revenue. Example used in
tests: Rs. 3,250 total - Rs. 1,600 product cost - Rs. 250 delivery - Rs. 100 other
= Rs. 1,300 direct profit; Rs. 500 overhead yields Rs. 800 net profit.
Do not record these direct costs again as overhead expenses.

Orders without a delivered timestamp do not enter revenue. Duplicate payment
events and partial collections must not create duplicate sales. Catalogue price
changes do not rewrite past order snapshots.

## Exact database approval boundary

Review `supabase/integration_preflight.sql` first. It only inspects metadata,
policies, grants and triggers; it has NOT been executed.

The exact proposed migration is:
`supabase/migrations/20261109_business_integration_review.sql`.
It has NOT been executed or validated against a live database.

It adds customers, products, orders, order_items and payments, plus an optional
order link on delivery_records. Existing sellers/expenses/delivery RLS and data
are not replaced. No seeds, storage buckets or automatic notifications are added.
Reminder dates are stored on orders, so no duplicate reminder ledger is needed.

The migration deliberately aborts if any of the five business tables already
exists. If the teammate has deployed part of the schema, compare the preflight
results and prepare a tailored delta instead of applying either project's master
SQL. Review the new policies, grants, functions and ownership as a single unit.

Server-side guarantees proposed by the migration:

- Same-seller composite foreign keys for customer/order/product/payment and
  delivery links; authenticated ownership policies on every new table.
- Restricted column writes for Customers/Products. Orders, items and payments
  are read-only to clients except through specifically granted RPCs.
- Atomic order/items/advance creation, without a competing advance trigger.
  A partial unique index permits only one initial advance row per order.
- Idempotent retries with payload conflict detection; row locks serialize
  payments and prevent concurrent overpayment.
- Restricted SECURITY DEFINER entry points use explicit auth checks, qualified
  objects and an empty search path. PUBLIC/anon execution is revoked. The helper
  order JSON function is not granted to authenticated API callers.
- Status changes are sequential/idempotent; delivered timestamps and trust
  recomputation happen in one transaction. Trust is not incremented both in the
  client and a trigger. Cancelled orders with recorded payments are blocked.

Until approval/deployment, the new cloud modules will show backend setup errors;
they do not silently write partial data or switch to demo mode. Existing modules
remain usable against their existing tables.

## Verification

- `flutter analyze --no-pub`: passed, no issues.
- `flutter test --reporter expanded`: all 63 tests passed.
- Includes existing 50 regressions and new money parsing, route guard, financial
  adapter, risk, mocked RPC, failed cloud read, persistent PIN lockout, Payments
  error state, and reminder rendering tests.
- Follow-up regressions cover retained root state on Money navigation, Dashboard
  refresh, and invoice totals/privacy (seller costs must not become customer fees).
- RPC tests use local mock transports. They do not prove deployed SQL/RLS
  correctness. No live schema, policies, accounts or customer records were changed.
- Configured Android debug build: passed using `scripts/build-debug.ps1`.
  APK: `E:\FlutterProjects\hertrust_features\build\app\outputs\flutter-apk\app-debug.apk`.
  Latest verified size: 189,123,638 bytes (180.36 MiB). Required APK archive entries and
  the configured Supabase values in the compiled debug artifact were verified
  without printing the values. The APK has not been installed/device-tested.
- Non-blocking Java native-access and SDK XML metadata-version warnings remain.
- `git diff --check`: passed; Git printed Windows line-ending notices only.
- `config/supabase.local.json` remains private/ignored; values are not printed.

See [integration_files_changed.md](integration_files_changed.md) for the source
file inventory compared with the pre-integration backup. Flutter also regenerated
desktop plugin registrants to reflect the newly required security dependencies.
See [integration_followup_files_changed.md](integration_followup_files_changed.md)
for the smaller change list from the direct extracted-folder follow-up.
The existing AI Marketing, Settings, Expenses and Profit sources were confirmed
byte-for-byte unchanged from that backup, as was the local configuration.

## Remaining work before the demo

1. Review metadata preflight and approve/reconcile/apply the exact migration.
2. With approved test accounts/records, verify seller isolation and RPC retries,
   rollback, concurrent payments, sequential statuses and actual Profit totals.
3. Approve APK installation and test signup/email confirmation, PIN/biometrics,
   background locking, session switching, CSV, WhatsApp/native sharing and AI on
   an Android device. Native biometric behavior is not proven by Flutter tests.
4. Confirm production `ai-marketing` remains deployed with Gemini only in Secrets.
5. Deferred: payment proof uploads/storage policies, refunds/returns and related
   cancellation adjustments, scheduled background notifications, and PDF/print
   invoices. Existing text invoice sharing and manual payments are implemented.
6. This remains a debug university prototype; release signing and application-ID
   changes were intentionally not started.

No commits, pushes, pulls, merges, resets or branch changes were performed.
