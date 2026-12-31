# Recording supplies

Use the supply calendar and the supply entry sheet to record how much raw material you receive from each producer (supplier) every day. The quantities and unit prices you enter here feed the daily totals on the calendar, [supply usage](supply-usage.md), the [receiving check sheets](supply-check-sheets.md) and [supplier invoices](supplier-invoices.md).

[![▶ Video: Recording supplies](../assets/oroshi-guide/posters/supplies.en.webp)](../assets/oroshi-guide/videos/supplies.en.mp4)

- **Where:** Navbar › **Supplies** (calendar) › click a date (supply entry sheet)
- **Who can use it:** Admins and VIP users enter and correct data. Employees can only view. Suppliers can only work on their own supplies ([Roles and permissions](roles.md))
- **Set up first:** [Supplier organizations, suppliers and reception times](suppliers.md) · [Supply types and variations](supply-types.md)

## Screen layout

### The supply calendar

Click **Supplies** in the navbar to open a month calendar (page title "Raw material supply").

**Toolbar (left to right)**

| Button | What it does |
|---|---|
| « / ‹ / › / » | Go to the previous year, previous month, next month, next year. The month you are viewing (for example 2026年12月) is shown on the right. |
| ↻ (reload) | Reloads the calendar data (hint: "Reload the calendar."). |
| **Supplier invoices** | Opens the list of existing supplier invoices ([Supplier invoices](supplier-invoices.md)). |
| **New supplier invoice** | Opens the **Supply tool panel** for the selected date range to create a supplier invoice. |
| **Unit prices** | Opens the **Supply tool panel** for the selected date range to set prices in bulk ([Setting supply prices](supply-prices.md)). |

**Day colors and entries**

| What you see | Meaning |
|---|---|
| Light green background | At least one supply with a quantity above 0 that day |
| Lines like "むき身原料 (大) 120kg" (supply type (variation) total + unit) | The day's total per supply variation, largest first. If they don't fit, click "Show N more" to see them all. |
| Light pink background with a holiday name | Japanese national holiday |
| Darker gray background | Closing day of the Tokyo Metropolitan Central Wholesale Market (fisheries). Not shown if the market's website could not be reached. |
| Light indigo bar "Supplier invoice … – … (organizations)" | A supplier invoice covers this period. Click it to open that invoice in the supply tool panel. |

A spinner covers the calendar while data is loading.

### The supply entry sheet (one date)

Click a day (or one of its supply lines) to open that day's **Supply entry sheet**. The first time you open a date, the app creates the record for that date.

1. **Heading and reception date:** the **Reception date** field shows the date you opened. It is display only; you cannot switch dates here. To open another day, go back to the calendar with **Supplies** in the navbar.
2. **Organization and reception-time buttons:** each active supplier organization gets one button per reception time assigned to it. The button reads "region/sea area, time qualifier (prefecture)", for example "坂越 午前 (兵庫県)".
   - Buttons for reception times before 12:00 are light; 12:00 and later are dark.
   - Buttons are ordered by prefecture, then organizations with more suppliers first, then reception times from earliest to latest.
   - If there is no organization at all, you see "No organizations or suppliers registered. …".
3. **Entry form:** until you pick a button, the area says "Please select supplier and supply date/time." Click a button to load the entry grid for that organization and reception time. The selected button is highlighted.

### Parts of the entry grid

| Part | What it shows |
|---|---|
| **Show prices** switch | Turn on to show a unit price box next to each quantity box. |
| Left header column | "Supplier no." and "Supplier", the variation handle and unit (for example むき身【kg】), and a "… total [unit]" row per supply type. Hidden on narrow screens; the variation name appears above the boxes instead. |
| Supplier columns | One column per active supplier of the organization, in supplier-number order, with a number badge and short name. Each variation has as many boxes as its "Input Count in Supply Form" setting, followed by a gray subtotal for that supplier and variation. |
| Boxes showing "／" | The supplier is set not to produce this variation (tooltip: "This supplier is set not to produce this variation"). You can't type in them. |
| Right total column | At the top, a "prefecture・time qualifier" badge with **Reception list** and **B4** links ([receiving check sheets](supply-check-sheets.md)). Below: the total of each row across all suppliers (gray), the variation total (blue) and the supply type total (light blue), shown with one decimal place. Hidden on narrow screens. |
| Small box to the right of an entry | Turns yellow when there is a quantity but no price, or a price but no quantity (an incomplete supply). |

## How to enter supplies

1. Click **Supplies** in the navbar. The calendar opens.
2. Click the day you received the material. The supply entry sheet opens.
3. Click an organization and reception-time button (for example **坂越 午前 (兵庫県)**). The entry grid loads.
4. Click an empty box in a supplier's column (it shows a faint 数量 "quantity" placeholder) and type the quantity.
5. Press **Enter**. The value is saved and the cursor moves to the same row of the next supplier. The small box to the left of the entry turns green, and the subtotals and totals update when the saved value comes back.
6. If the same supplier delivered the same variation more than once (several baskets or containers), use the second and later boxes of that variation.
7. To enter prices here too, turn on **Show prices** and type the unit price in the 値段 ("price") box. To set prices for many days at once, see [Setting supply prices](supply-prices.md).
8. When you are done, click another reception time or organization button. There is no Save button.

> [!TIP]
> You can work with the keyboard only. **Enter** or **→** moves to the next supplier on the same row (from the last column it wraps to the first), **←** moves to the previous supplier, and **↑ / ↓** move up and down within the same supplier. Boxes marked "／" are skipped. If no box has focus, pressing any key selects the first box.

### How saving works

- A value is saved automatically as soon as it changes (when you move with Enter or an arrow key, or click somewhere else).
- Anyone else who has the same organization and reception time open sees the saved value right away.
- If two people type into the same empty box at the same time, the value saved second moves to the next empty box of that supplier and variation. If no empty box is left, it is discarded.
- Quantities and prices must be 0 or more. Negative values are not saved.

## Correcting or removing an entry

1. Click the box, type the correct number and press **Enter**.
2. To remove an entry, set the quantity to **0**. There is no delete button for a single entry.
3. Entries whose quantity and price are both 0 are deleted in one go when you click **Update** in [Unit prices](supply-prices.md); the remaining entries are re-ordered from largest to smallest quantity.

> [!IMPORTANT]
> When you create a [supplier invoice](supplier-invoices.md) that covers a date and organization, the quantity and price boxes of those supplies are locked. To correct them, delete the invoice if it has not been sent yet; that unlocks the supplies. Sent invoices cannot be deleted.

## Fields

| Field | What it means | Required | Example |
|---|---|---|---|
| Quantity (数量) | Amount received, in the supply type's unit (kg etc.). 0 or more. | Yes | 12.5 |
| Price (値段) | Unit price in yen per unit. Shown when **Show prices** is on. 0 or more. | No | 1200 |

The number of boxes per variation comes from the variation's "Input Count in Supply Form" setting ([Supply types and variations](supply-types.md)).

## What each role can do

| Role | Calendar | Supply entry sheet |
|---|---|---|
| Admin, VIP user | Can view | Can enter and correct all supplies |
| Employee | Can view | View only; the entry boxes are grayed out and cannot be typed in |
| Supplier | Can view | Can enter and correct their own supplies (the supplier linked to their login). Boxes already filled in for other suppliers are not shown |
| User | Cannot open | – |

## Tips and gotchas

- **The page reloads after 3 minutes of inactivity.** If there is no keyboard or mouse activity for 3 minutes, the supply entry sheet reloads to show the latest values. The grid closes, so pick the button again.
- **An organization has no button.** The organization is hidden ("Display Organization" off) or has no reception time assigned. Check [Supplier organizations and suppliers](suppliers.md).
- **"No supply type variations registered or selected for this organization's suppliers."** The organization's suppliers have no variations assigned. Pick their supply type variations in [Supplier organizations and suppliers](suppliers.md).
- **No total on the calendar.** Days with a quantity of 0 are not shown. Use **↻** to reload the calendar.
- **A yellow box remains.** The price is missing, so the invoice amount will be 0 yen. Set it in [Setting supply prices](supply-prices.md).
- Quantities are used as daily totals in [supply usage](supply-usage.md) and the [Overview](quick-look.md).

## Related pages

- [Supplier organizations and suppliers](suppliers.md)
- [Supply types and variations](supply-types.md)
- [Receiving check sheets](supply-check-sheets.md)
- [Setting supply prices](supply-prices.md)
- [Supplier invoices](supplier-invoices.md)
- [Supply usage](supply-usage.md)
