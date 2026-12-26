# Orders (order dashboard)

**Orders** is where you see and enter your buyers' orders for one shipping date. Pick a date on the calendar, check that day's orders on one card per product, fix quantities in place, or create an order from an order template with one click. The production, shipping, unit-price and revenue tabs use the same date.

[![▶ Video: Using the Orders screen](../assets/oroshi-guide/posters/orders.en.webp)](../assets/oroshi-guide/videos/orders.en.mp4)

- **Where:** Navbar › **Orders** (opens today's dashboard)
- **Who can use it:** Admin, VIP user and Employee can view it; only Admin and VIP user can create, edit or delete orders ([Roles and permissions](roles.md))
- **Set up first:** [Buyers](buyers.md), [Products](products.md), [Shipping setup](shipping-setup.md) (shipping organizations, shipping methods, shipping receptacles), and [Order categories](order-categories.md) if you want color tags

![How an order flows into production, shipping documents, sales, invoices and payments](../assets/oroshi-guide/diagrams/order-flow.en.svg)

## Screen layout

At the top, the **Enter order** button (admins and VIP users) opens the [full-page entry screen](creating-orders.md#the-full-page-entry-screen). The **⤢** button on an order row (**Edit order in full page**) opens it too.

The card header at the top holds the date, the action buttons and the tabs.

| Position | What you see | What it does |
|---|---|---|
| Far left | Green **calendar** button (tooltip "Change date") | Opens the order calendar so you can jump to another date. |
| Next to it | The date (for example 2026年12月15日) | The **shipping date** you are looking at. |
| Middle | Tabs **Order Table**, **Supply Quantity**, **Production Table**, **Shipping Table**, **Unit Price Entry**, **Revenue & Calculation** | Switch the view while keeping the same date (see below). |
| Far right | **Table icon** (tooltip "View & Edit Order Templates") | Opens the [Order templates](order-templates.md) tab. |
| Far right | Green **+** button (tooltip "Add new order") | Opens the new-order form ([Creating and editing orders](creating-orders.md)). |

On narrow screens (a tablet in portrait, a phone), the tabs and buttons fold into a **Menu** button. Tap **Menu** to open them.

### What each tab is for

| Tab | Use it to | Explained on |
|---|---|---|
| **Order Table** | List the day's orders, fix quantities, create orders from templates | this page |
| **Supply Quantity** | See how much raw supply the orders need, and product inventory | [Supply usage](supply-usage.md) |
| **Production Table** | Production counts by manufacture/shipping date, inventory, production requests | [Production](production.md) |
| **Shipping Table** | Shipments by shipping organization and buyer, and shipping PDFs | [Shipping](shipping.md) |
| **Unit Price Entry** | Enter unit prices per buyer | [Sales and revenue](sales-and-revenue.md) |
| **Revenue & Calculation** | Revenue, expenses and totals | [Sales and revenue](sales-and-revenue.md) |

Switching tabs reloads only the lower part of the screen (a spinner shows while it loads). To change the date, use the calendar.

## How to pick a date (order calendar)

1. Click the green **calendar** button. The **Order Details** panel opens with a month calendar.
2. Use the buttons at the top left to move: **previous year**, **previous month**, **next month**, **next year**. The month and year show at the top right.
3. Days that have orders show the **number of orders** for that shipping date. Order templates are not counted.
4. Click a day, or the number on it. The panel closes and that date's dashboard opens.

Shading on the calendar:

| Shading | Meaning |
|---|---|
| Light pink, with a holiday name | Japanese national holiday |
| Slightly darker gray, no name | Closed day of the Tokyo Metropolitan Central Wholesale Market (seafood division), imported automatically from the market's published calendar |

> [!NOTE]
> The calendar is always shown in Japanese. If the market calendar can't be downloaded (for example, a network problem), only national holidays are shaded.

> [!TIP]
> The order counts make busy days, and days you forgot to enter, easy to spot. Clicking a day with no count opens an empty dashboard for that day, where you can enter new orders.

## Reading the Order Table tab

The **Order Table** tab groups the day's orders into **one card per product**. If there are no orders and no unused order templates, you see "No orders or order templates registered yet."

### Product cards

| Part | What it means |
|---|---|
| Faint number at the top left | The card's position in the sort order |
| Product name in the header | Click it to view and edit the product's settings in the Order Details panel ([Products](products.md)) |
| **⋮⋮** grip at the top right | Drag it to move the card |
| Gray sub-header | The product variation, shown as "handle (@content volume unit/unit)", for example "Shucked (@500g/pack)". Click it to open the variation's settings |
| Rows under the sub-header | Orders for that variation (plus unused templates), sorted by the buyer's **Associated System ID** |

> [!IMPORTANT]
> When you drag a card to a new place, the new order is saved immediately for **every user**, and for other screens that use the product sort order.

### Order rows

Each order is one row. From left to right:

| Part | What it means |
|---|---|
| Thin colored tabs | The [order categories](order-categories.md) on the order. Hover to see the category name. Several categories give several tabs |
| Colored dot and buyer name | The buyer's color and **Handle** (short name). Long names scroll sideways. Click it to view and edit every field of the order in the **Order Details** panel ([Creating and editing orders](creating-orders.md)) |
| Number box with a tag icon | **Item quantity** |
| Number box with a box icon | **Box quantity** (number of shipping receptacles) |
| Number box with a truck icon | **Freight quantity** (number of freight bundles) |
| Button with a box icon | Saves your quantity change (tooltip "Update order") |

White boxes can be edited; gray boxes are display-only. At first only **Box quantity** is editable.

## How to fix quantities on the Order Table

1. In the order's row, click the quantity you want to change. Clicking a gray box makes it the editable (white) one and grays out the other two. The number is selected, so you can type straight away.
2. Type the new number, then press Tab or click outside the box. The other two quantities are recalculated from the product variation and receptacle defaults (see "How quantities are linked").
3. Click the box-icon button. It turns yellow while saving, turns green when saved, and the row reloads.
4. If the order can't be saved, a message tells you why and the button turns orange. Fix the quantity and save again.

When you save, the system recalculates:

- **Shipping Cost** (from the buyer's handling cost and optional cost, and the shipping method's per-receptacle and per-freight costs)
- **Materials Cost** (from the shipping receptacle, the product's materials and the packaging costs)
- The figures on [Production](production.md) and [Supply usage](supply-usage.md), because the item count changed

### How quantities are linked

| You enter | These change automatically |
|---|---|
| Item quantity | Boxes = items ÷ items per box (rounded up). Freight = boxes ÷ boxes per freight bundle |
| Box quantity | Items = boxes × items per box. Freight = boxes ÷ boxes per freight bundle (rounded up) |
| Freight quantity | Items = freight × boxes per bundle × items per box. Boxes = freight × boxes per bundle |

- **Items per box** is the product variation's **Default Items Per Shipping Receptacle** setting when it is filled in. Otherwise it is estimated from the receptacle's inner size and the product's outer size (using the variation's **Shipping Receptacle Space Adjustment**, rounded down to a multiple of 5, at least 1).
- **Boxes per freight bundle** is the shipping receptacle's **Default Freight Bundle Quantity**.
- The results are a guide. Correct them by hand before saving if needed.

> [!WARNING]
> A quantity can't be 0. A 0 turns the box yellow, and saving gives the error "Quantities cannot be 0". If an order is no longer needed, open it and **Delete** it instead ([Creating and editing orders](creating-orders.md)).

## How to create an order from a template row

If you have [order templates](order-templates.md), the Order Table also shows each template **not yet used on this date** as a faded, whitish row. A template's row is hidden once an order with the same buyer, product variation, shipping receptacle and order categories exists on that date.

1. Click the faded row (tooltip "クリックして注文を作成する", click to create an order). The fade disappears and you can edit the quantities.
2. Change the quantities if needed. Editing and linked calculation work as in a normal order row.
3. Click the green **⊕** button (tooltip "Create order"). An order is created with the displayed date as its shipping date, and the row turns into a normal order row.

> [!NOTE]
> If you change nothing for 10 seconds after clicking the faded row, the fade comes back so you don't create an order by accident. Click again to continue.

For what a new order copies from the template, see [Order templates](order-templates.md).

## How to filter the view

The filter bar above the Order Table narrows down which orders you see. The same filter bar appears on the **Shipping Table** and **Revenue & Calculation** tabs and on the template list.

### Using the filter form

1. Click the **funnel icon** button. The filter form opens.
2. Choose what to filter by. To pick several entries, hold Ctrl (⌘ on a Mac) while clicking.

   | Field | Choices |
   |---|---|
   | **Select Order Categories** | All order categories |
   | **Select Buyer Categories** | All buyer categories |
   | **Select Buyers** | Buyers that appear in the day's orders and templates |
   | **Select Shipping Methods** | Shipping methods that appear in the day's orders and templates |

3. Use the switches below to choose which **rows of buttons** stay visible in the filter bar ("Show Order Category Buttons", "Show Buyer Category Buttons", "Show Buyer Buttons", "Show Shipping Method Buttons").
4. Click **Filter**. Only matching orders are shown.

How matching works:

- Several entries in the same field: orders matching **any** of them are shown.
- Different fields: orders must match **all** of them (for example, buyer A **and** order category "Urgent").
- For order categories and buyer categories, an order matches if it has at least one of the selected categories.

While a filter is active, the filter bar turns blue and shows a badge such as "2 filters active".

### Filtering with the button rows

Each field you switched on appears as a row of buttons. The first button, **All …** (for example **All Buyer**), clears that filter. Every other button (a buyer's name, with its color dot if one is set) filters to **that one entry only**. The active button is highlighted.

### Clearing filters

- Click **Reset** in the filter bar or in the filter form to clear every filter.

> [!NOTE]
> The "Show … Buttons" switches are **saved per user** and come back next time. The filter selection itself is not saved: it clears when you go to another tab or date.

## Live updates

While the Order Table is open, rows update automatically when another user creates, updates or deletes an order. You don't need to reload the page.

## Tips and gotchas

- **Does the Order Table show totals?** No. Use **Supply Quantity** for supply amounts, **Production Table** for production counts, **Shipping Table** for box and freight counts, and **Revenue & Calculation** for money totals.
- **I need to change the buyer, date or price, not just quantities.** Click the buyer name in the row to open the Order Details panel and edit there ([Creating and editing orders](creating-orders.md)).
- **Employees** can open the calendar and every tab, but can't create, edit or delete orders. Their Order Table rows show the quantities read-only, without the update button.
- **The navbar shows Orders but I can't open it.** Viewing orders is limited to Admin, VIP user and Employee. User and Supplier accounts can't use it.
- **A buyer, variation or receptacle is missing from the choices.** Inactive (hidden) buyers, product variations and shipping receptacles can't be used for new orders. Check their settings in master data.

## Related pages

- [Scanning and confirming order sheets](order-sheet-scanning.md)
- [Creating and editing orders](creating-orders.md)
- [Order templates](order-templates.md)
- [Supply usage](supply-usage.md), [Production](production.md), [Shipping](shipping.md), [Sales and revenue](sales-and-revenue.md)
- [Order search](order-search.md)
- [Order categories](order-categories.md), [Buyers](buyers.md), [Products](products.md)
