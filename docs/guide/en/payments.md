# Payments

Record the money your buyers pay you and link each deposit to the orders it pays for. Orders linked to a deposit count as paid and drop out of the unpaid lists. Differences such as bank transfer fees or discounts are recorded as adjustments.

[![▶ Video: Recording a payment](../assets/oroshi-guide/posters/payments.en.webp)](../assets/oroshi-guide/videos/payments.en.mp4)

- **Where:** Navbar › **Payments**
- **Who can use it:** Admin and VIP user (the **Payments** navbar item is shown only to these two roles; see [Roles and permissions](roles.md))
- **Set up first:** [Buyers](buyers.md), payment receipt adjustment types (see [Manage adjustment types](#manage-adjustment-types) below), and the [orders](creating-orders.md) being paid

## Screen layout

The Payments screen is one card with three tabs at the top. Hover over the **ⓘ** icon at the top right for a short description of the screen.

| Tab | What it does |
|---|---|
| **Quick Entry** | Lists the buyers that have unpaid orders and lets you enter a deposit per buyer (opens first). |
| **Manual Entry** | Lets you pick the buyer yourself and enter a deposit. |
| **Payment Receipt Search & Statement Output** | Searches saved payment receipts by deposit date, buyer, or number and shows the total. |

### Quick Entry tab

- **Left: buyer list** — every active buyer with at least one order that has no payment receipt. Each row shows the buyer's color, name, and a badge with the number of unpaid orders.
- **Right: entry card** — the first buyer in the list opens automatically. Click another buyer to switch the card to that buyer.
- If no buyer has unpaid orders, the left side shows "There are no Buyer with orders that have not been registered for payment." and the right side shows "No payment receipt records".

> [!NOTE]
> The unpaid count is the number of orders that are not linked to any payment receipt, regardless of shipping date or order status. Order templates are not counted. The app does not calculate a yen balance (accounts receivable) here.

### Entry card

The card header shows the buyer's color and name and the text **Payment Entry**. After you save, a green message confirms the save, and the header turns blue and shows **Payment Receipt No. `<number>`**. The card then stays open on the saved receipt so you can correct it (see [Edit or delete a payment receipt](#edit-or-delete-a-payment-receipt)).

### Manual Entry tab

The same form as the entry card, but you choose the **Buyer** from a list of active buyers shown as "Name (handle)". When you pick a buyer, the header shows the buyer's color and name, and **Select Related Orders** loads that buyer's unpaid orders.

## How to record a payment

1. Click Navbar › **Payments**. The **Quick Entry** tab opens.
2. In the buyer list on the left, click the buyer who paid. The buyer's entry card appears on the right. (If the buyer is not listed, open the **Manual Entry** tab and choose the **Buyer**.)
3. Click **Deposit Date** and pick the day the money arrived from the calendar. It defaults to today.
4. Pick the **Issue Date**. It defaults to today.
5. Pick the **Deadline Date** (required, no default). Picking it is meant to select every order shipped on or before that date (the hint next to the field reads "(Select all orders before date)").
6. In **Select Related Orders**, select the orders this deposit pays for. Hold Ctrl (⌘ on a Mac) and click to select several. Each line reads "buyer handle, shipping date, Order number - product variation * quantity [receptacle*count]", oldest shipping date first.
7. Enter the **Total Amount**, the amount being settled (the billed amount). **Deposit Amount** is calculated automatically.
8. If anything was deducted, click **Add Adjustment** to add an adjustment row (see [Enter adjustments](#enter-adjustments)).
9. Add a **Note** if needed.
10. Click **Create Payment Receipt**. When it saves, a green "Payment receipt (No. …) recorded." message appears and the header turns blue and shows the receipt number. If something is missing, a red message and the field errors appear instead. The selected orders are now paid and no longer appear in the unpaid lists.
11. To enter the next deposit, click the next buyer in the list on the left.

> [!TIP]
> The unpaid badges in the buyer list update as soon as you save.

### Enter adjustments

Use adjustments when the deposit differs from the billed amount, for example when the buyer deducted a transfer fee or you gave a discount.

1. Click **Add Adjustment**. A row with **Payment Receipt Adjustment Type** and **Amount** is added.
2. Choose the type in **Payment Receipt Adjustment Type** (for example 値引き discount, 振込手数料 transfer fee, 相殺 offset, 返品 return, クレーム調整 claim adjustment, その他 other).
3. Enter the deducted amount in **Amount** as a positive number.
4. Repeat steps 1–3 for each additional adjustment.
5. To drop the last row you added, click **Remove Adjustment**.

**Deposit Amount** is calculated as follows and cannot be typed in:

> Deposit Amount = Total Amount − sum of adjustment amounts

Example: you billed ¥100,000 and the buyer paid after deducting a ¥440 transfer fee. Enter 100000 in **Total Amount** and add an adjustment "振込手数料, 440". **Deposit Amount** becomes 99560, which matches what reached your bank account.

> [!NOTE]
> **Remove Adjustment** removes the last row and recalculates **Deposit Amount**; on a saved receipt the removed adjustment is deleted when you click **Update Payment Receipt**. Adjustment rows with an amount of 0 are not saved. The deposit amount is recalculated on save, so the saved value always equals Total Amount minus adjustments.

## How to search payments (Payment Receipt Search & Statement Output)

1. Click the **Payment Receipt Search & Statement Output** tab. At first it shows the receipts deposited today.
2. Fill in the "Payment Receipt Search" fields:
   - **Deposit Date (from)** and **Deposit Date (to)**: pick the period from the calendars.
   - **Buyer**: select one or more (Ctrl/⌘-click). Leave empty for all buyers.
   - **Payment Receipt Number**: enter it if you know it.
3. Click **Search**. Matching receipts are listed, newest deposit date first.

### Reading the results

The results header shows the period (for example "2026年12月01日 ~ 2026年12月15日 Payment Receipts") and **Total Deposits**, the sum of the **Deposit Amount** of every receipt in the results. Each receipt is shown like this:

| Line | Shows |
|---|---|
| First line | **Deposit Date**, **Payment Receipt Number**, [Associated System ID] buyer name, **Total Amount**, and the **Edit** and **Delete** buttons |
| Adjustment lines (only if the receipt has adjustments) | **Adjustment Type Number**, **Adjustment Type Name**, **Amount** |
| Last line | **Deposit Amount** |

For receipts without adjustments, the total amount and deposit amount are the same. If nothing matches, you see "No payment receipts found matching search criteria."

### Edit or delete a payment receipt

**Edit:**

1. Find the receipt in the search results and click **Edit**. The receipt opens in the entry card with its orders already selected (**Back to search results** returns to the list).
2. Change the dates, orders, amounts, adjustments or note. Orders you deselect become unpaid again; the buyer's other unpaid orders are offered too.
3. Click **Update Payment Receipt**. A green "Payment receipt (No. …) updated." message confirms the change.

You can also correct a receipt right after saving it in **Quick Entry** or **Manual Entry**: the card stays on the saved receipt.

**Delete:** click **Delete** in the search results (or at the bottom of the entry card) and confirm. The receipt and its adjustments are deleted and its orders become unpaid again.

## Manage adjustment types

Payment receipt adjustment types are the choices you pick from when entering an adjustment. The demo data includes 値引き, 振込手数料, 相殺, 返品, クレーム調整 and その他.

- **Where:** Navbar › **Supply settings** › **Home** › **Payment Receipt Adjustment Type** tab

**Add a type:**

1. Click **Add**. The "Create New Payment Receipt Adjustment Type" window opens.
2. Enter the **Adjustment Type Name**.
3. Click **Create Payment Receipt Adjustment Type**. The type appears in the list.

**Rename a type:** each row in the list is an edit field. Change the **Adjustment Type Name** and it saves automatically.

> [!NOTE]
> Adjustment types cannot be deleted. To retire one, turn off its **Use in payment entry** switch: it is no longer offered for new adjustments, while receipts that already use it keep it.

## Fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Buyer** | The buyer who paid. Fixed (not editable) in Quick Entry. | Yes | Example Fisheries |
| **Deposit Date** | The day the money arrived. Used by the search period. Defaults to today. | Yes | 2026-12-15 |
| **Issue Date** | The date the receipt is issued. Defaults to today. | Yes | 2026-12-15 |
| **Deadline Date** | The closing date of the period being paid. Picking it selects orders shipped on or before it. | Yes | 2026-11-30 |
| **Select Related Orders** | The orders this deposit pays for (multiple allowed). You can save without any. | No | 3 orders from 2026-11-20 |
| **Total Amount** | Amount being settled, in yen. Must be greater than 0. | Yes | 100000 |
| **Payment Receipt Adjustment Type** / **Amount** | Type and yen amount of a deduction. Amount must be greater than 0. | No | 振込手数料 / 440 |
| **Deposit Amount** | Total Amount minus adjustments. Calculated, read-only. Must be greater than 0. | Yes | 99560 |
| **Note** | Free text. | No | November |

If you save with a required field empty, an error box appears above the form ("… error(s) prohibited this Payment Receipt from being saved") with one message per field, for example "Deadline Date can't be blank" or "Total Amount must be greater than 0".

## Tips and gotchas

- **What does "paid" mean?** An order is paid when it is linked to a payment receipt. Paid orders disappear from the **Quick Entry** counts and from the **Select Related Orders** choices.
- **Can I record a partial payment?** An order can be linked to only one payment receipt. The app does not match order amounts against the deposit, so take the **Total Amount** from your invoice.
- **Can I edit or delete a saved receipt?** Yes. Use **Edit** or **Delete** in the search results (see [Edit or delete a payment receipt](#edit-or-delete-a-payment-receipt)). Deleting a receipt makes its orders unpaid again.
- **Picking a Deadline Date replaces the selection.** It selects exactly the orders shipped on or before that date; Ctrl/⌘-click to adjust afterwards.
- **Amounts are in yen** in both Japanese and English mode.

## Related pages

- [Buyers](buyers.md) — buyer color, handle and associated system ID
- [Creating orders](creating-orders.md) — the orders that payments are linked to
- [Order search](order-search.md) — finding orders
- [Sales and revenue](sales-and-revenue.md) — daily sales and revenue
- [Roles and permissions](roles.md)
