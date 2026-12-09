# Orders and Payments integration handoff

No Orders or Payments module is implemented here. Keep the teammate's modules as
the source of truth; connect them through adapters after agreeing their schema.

## Existing integration points

- `lib/core/models/delivered_order.dart`: `DeliveredOrder` carries an order ID,
  delivered date, sale amount, product/delivery/other direct costs, and optional
  customer/reference labels.
- `ProfitScreen(expenses: ..., orders: ...)` already accepts delivered orders.
  `HomeScreen` currently supplies expenses only, so order revenue remains zero.
- `DashboardScreen` currently computes actual monthly expense totals, count,
  category breakdown, average, and weekly distribution. Sales and pending payment
  cards explicitly show integration pending. Connect these when the modules exist.
- `ProfitCalculator` computes sales, direct costs, gross profit, and net profit.

## Contract decisions required with the teammate

| Topic | Requirement |
| --- | --- |
| Ownership | Fetch only the authenticated seller's records; clear caches on sign-out/account changes. RLS must be reviewed independently before rollout. |
| Delivered status | The Orders adapter must include only delivered orders, once per unique order ID. Agree treatment of cancelled, returned, and partially returned orders. |
| Date | Use actual `delivered_at`, with an explicit timezone; UI periods use local calendar dates. Do not let missing dates default to today in the adapter. |
| Money | Current models use integer rupees. Agree whole rupees versus paisa before integration; the existing JSON adapter truncates fractions, so reject fractional input until a shared precision change is agreed. |
| Direct costs | `productCost + deliveryCost + otherCost`; amounts must use the same currency and unit as sales. |
| Overheads | Expenses are deducted separately. Do not also record an order's direct costs as overhead expenses or they will be deducted twice. |
| Payments | Agree a separate seller-scoped contract for amount due, collected, refunded, currency, payment status, order ID, and settlement time. No payment table/schema is assumed here. |
| Revenue | Existing profit logic recognizes delivered-order sales. Cash collected is a separate metric; repeated/partial payments must never duplicate order revenue. |
| Pending balance | Agree whether balance = collectible order total minus successful payments plus refunds, and how cancellations, COD, and advances affect it. |
| Failures | Distinguish loading, failed, unavailable, and genuinely empty data. Retain last successful data with an error indication; never substitute demo sales. |

## Wiring and acceptance checks

1. Keep repository ownership inside the teammate's modules. Map their validated
   delivered-order records to `DeliveredOrder` and pass the list to Profit.
2. Feed Dashboard from the same source, with today's sales filtered by delivered
   date, and pending balances supplied separately by Payments.
3. Refresh after order/payment mutations and pull-to-refresh; prevent stale
   responses from a previous seller replacing the current seller's data.
4. Verify month/year boundaries, loss-making orders, no orders, partial payments,
   refunds, duplicate events, offline recovery, and seller isolation.
5. Example: sale Rs. 3,000 minus direct costs Rs. 1,300 = gross Rs. 1,700;
   overhead Rs. 500 gives net Rs. 1,200. Payment collection must not change this
   calculation unless an agreed accounting rule explicitly requires it.

Do not run the existing SQL files as part of this handoff. Schema and RLS changes
require the project owner's approval.
