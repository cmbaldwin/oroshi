# Overview

The Overview page sums up one day on a single screen: order count, shipping status, revenue and raw supply intake, plus the trend over the surrounding days. Use it first thing in the morning to see the day's workload, or to look back at past days. The page is view-only; you cannot change data here.

[![▶ Video: Checking the day on the Overview page](../assets/oroshi-guide/posters/quick-look.en.webp)](../assets/oroshi-guide/videos/quick-look.en.mp4)

- **Where:** Navbar › **Overview**
- **Who can use it:** Admin, VIP user, Employee ([Roles and permissions](roles.md))
- **Set up first:** some [orders](creating-orders.md) or [supply](supplies.md) records

## Screen layout

The top shows the heading **Overview** and the date controls. Below are four stat cards, a table of orders by buyer on the lower left, and two charts on the lower right.

### Changing the date

| Button | What it does |
|---|---|
| **‹** (Previous day) | Shows the day before. |
| Date (for example December 15, 2026) | The date being shown (not clickable). |
| **›** (Next day) | Shows the day after. |
| **Today** | Appears only when another date is shown. Returns to today. |

> [!NOTE]
> The card titles say "today" (for example **Orders today**), but the figures always belong to the **date being shown**.

### Stat cards

| Card | Shows | How it is counted |
|---|---|---|
| **Orders today** | Number of orders | Orders whose shipping date is the date shown. Order templates are not counted. |
| **Shipped** | Shipped orders, a progress bar, and "…% of …" | Of those orders, how many (and what share) have the status Shipped. |
| **Revenue today** | Revenue in yen, rounded | Sum of "sale price per item × quantity" for those orders. Shipping and material costs are not subtracted. |
| **Supply received today** | Raw supply intake, with units | Quantities recorded in [Supplies](supplies.md) for the date shown, totaled per supply type. Shows up to three types, largest first (the first one large). With no records: "No intake recorded". |

### Orders by buyer

The card on the lower left. **Open orders** at its top right opens [Orders](orders.md).

- **Shipping status:** badges counting orders by status: **Estimate** (gray), **Confirmed** (blue), **Shipped** (green).
- Table columns: **Buyer** (buyer name with the buyer's color dot), **Orders** (count), **Qty** (total quantity ordered).
- Up to six buyers, most orders first. Any others are combined into one **Other buyers** row.
- With no orders: "No orders for this day yet".

> [!NOTE]
> The order form currently has no field for changing an order's status (Estimate, Confirmed, Shipped). Orders entered on screen therefore count toward no status, and **Shipped** may show 0. **Orders today** still includes orders without a status.

### Revenue chart

The upper chart, **Revenue (±1 week, including scheduled shipments)**, shows revenue as bars for the 7 days before and after the date shown (15 days in all).

- The number under each bar is the day of the month.
- The date shown is solid blue, past days are light blue, and future days (scheduled shipments) are dashed blue outlines.
- Hover over a bar to see the date and the amount.
- With no revenue in the period: "No revenue in this period".

### Supply intake chart

The lower chart, **Supply intake (last 14 days, …)**, shows the intake for the 14 days up to the date shown, as green bars.

- "…" is the supply type with the largest total over those 14 days. Supply types use different units, so the chart shows only that one type.
- The date shown is solid green. Hover over a bar to see the date and quantity with units.
- With no records: "No supply recorded in the last 14 days".
- **Open supplies** at the top right opens [Supplies](supplies.md).

### When there is no data

If the date has no orders and there is no supply in the last 14 days and no revenue within a week either side, the page shows "No data yet" instead of the cards and charts. The **Open orders** and **Open supplies** buttons take you to the screens where you enter data.

## How to check the day

1. Click **Overview** in the navbar. Today's overview appears.
2. Check the day's orders, revenue and supply intake on the stat cards.
3. Use the buyer table to see which buyers ordered most.
4. To look at another day, move with **‹** / **›**. Click **Today** to come back.
5. To see details or make changes, click **Open orders** or **Open supplies**.

## Tips and gotchas

- **Revenue differs from the Orders screen:** Overview revenue is a plain sum of sale price × quantity. It ignores shipping, materials, adjustments and buyer commission. See [Sales and revenue](sales-and-revenue.md) for revenue after costs.
- **Do order templates count?** No. Orders saved as templates are left out of the counts, revenue and charts.
- **Suppliers and Users can't open Overview:** only Admins, VIP users and Employees can. Opening it directly shows "You do not have access to that page."

## Related pages

- [Orders](orders.md)
- [Supplies](supplies.md)
- [Sales and revenue](sales-and-revenue.md)
- [Roles and permissions](roles.md)
