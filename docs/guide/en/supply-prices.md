# Setting supply prices

Pick a period and set unit prices for an organization's suppliers in one go. You don't have to enter prices day by day: every matching supply in the period gets the price. These prices become the amounts (quantity × unit price) on [supplier invoices](supplier-invoices.md).

[![▶ Video: Setting unit prices in bulk](../assets/oroshi-guide/posters/supply-prices.en.webp)](../assets/oroshi-guide/videos/supply-prices.en.mp4)

- **Where:** Navbar › **Supplies** › select a period on the calendar › **Unit prices**
- **Who can use it:** Any signed-in user can open it (the screen has no role restriction). Prices drive invoice amounts, so let admins or VIP users handle this ([Roles and permissions](roles.md))
- **Set up first:** quantities entered in [Supplies](supplies.md) for the period · [Supplier organizations and suppliers](suppliers.md)

## Screen layout

Click **Unit prices** to open the **Supply tool panel**.

| Part | What it shows |
|---|---|
| Period | Start date ~ end date fields and the **Change date** button |
| Days with supply | "Days with supply in the selected range: N". Hover to see the dates. With no supply you see "No supply" and "Nothing to apply: there is no supply." |
| Organization tabs | One tab per active supplier organization, with the organization name as a heading. |
| Price group (単価区別枠) | A supplier list on the left ("No. N (company name)") and a price box per variation on the right. Only variations that were supplied in the period and that the organization's suppliers handle are shown. |
| **+→** / **←−** | **+→** adds a price group (tooltip "Add another unit price group"); **←−** removes the last group and what you typed in it ("Remove the last unit price group and its data"). You can add as many groups as the organization has suppliers. |
| **Update** | Applies the prices. |

Close the panel with **×** at the top, **Close** at the bottom, or by clicking outside it. The calendar refreshes when it closes.

## Choosing the period

- Drag across the days on the calendar, then click **Unit prices**. The selection is used when you drag across two days or more.
- If nothing is selected, the period is the month shown on the calendar (the 1st to the last day).
- You can also fix the period with the date fields at the top of the panel. When you change a date, the content is hidden and **Change date** becomes available; click it to reload with the new period (set the same start and end date for a single day; the start date cannot be after the end date).

> [!IMPORTANT]
> Always check the period at the top of the panel first. Every matching supply in the period gets the new price.

## How to set prices

1. Click **Supplies** in the navbar.
2. Drag across the period on the calendar.
3. Click **Unit prices**. The Supply tool panel opens.
4. Check the period at the top. If needed, change the dates and click **Change date**.
5. Click the tab of the organization you want to price.
6. In the first price group's list, select the suppliers who get the same price (click and drag, or hold Shift — Command on Mac — and click to pick several).
7. Type the unit price in yen per unit in the box of each variation. Leave variations you don't want to change empty.
8. If some suppliers have a different price, click **+→** to add a group and repeat steps 6–7. A supplier picked in one group can't be picked in another.
9. In the second and later groups, click a variation name to copy the price of the same variation from the first group.
10. To price other organizations, switch tabs and do the same (what you typed stays when you switch tabs).
11. Click **Update** and confirm "Apply unit price data for (start) – (end)?" with OK. The results appear.

## Reading the results

After **Update**, only organizations whose prices were written are shown as tabs.

- Use the vertical buttons on the left to switch dates.
- Each supplier card lists "variation: quantity unit @price = amount", for example "むき身原料 (大): 120kg @1,200 = 144,000".

## How prices are applied

| Situation | Rule |
|---|---|
| What gets a price | Every supply in the period for the selected suppliers and that variation with a quantity above 0 (all reception times). |
| Empty or 0 price | That variation is not changed; existing prices stay. |
| A group with no supplier, or with all prices empty | Nothing happens. |
| Supplies locked by an invoice | Not changed. The results show "N locked supplies were skipped" at the top. |
| Tidying up | **Update** also deletes empty entries (quantity and price both 0) in the period and re-orders the remaining entries from largest to smallest quantity per supplier, variation and reception time. Open supply entry sheets refresh. |

> [!WARNING]
> Supplies in a period that already has a supplier invoice are locked and the price tool does not change them. To correct a price, delete the unsent invoice in [Supplier invoices](supplier-invoices.md) to unlock the supplies, set the price, then create the invoice again. Sent invoices cannot be deleted.

## Fields

| Field | What it means | Required | Example |
|---|---|---|---|
| Period | Start and end date the prices apply to | Yes | 2026-12-01 ~ 2026-12-15 |
| Suppliers | Suppliers who get the same price (one or more), shown as "No. N (company name)" | Yes | No. 1 (〇〇水産) |
| Unit price (per variation) | Yen per unit (kg etc.). Empty = no change. | No | 1200 |

## Tips and gotchas

- **A variation has no price box.** Nothing of that variation was supplied in the period, or the organization's suppliers are not set to handle it.
- **Changing the price for a single day.** Turn on **Show prices** on the [supply entry sheet](supplies.md) and type it there.
- **Yellow boxes.** Once a price is set, the yellow "quantity without price" marks on the supply entry sheet disappear. The invoice preview's 価格が設定されていない供給があります。 ("some supplies have no price") warning is another check.

## Related pages

- [Recording supplies](supplies.md)
- [Supplier invoices](supplier-invoices.md)
- [Supplier organizations and suppliers](suppliers.md)
