# Production table, inventory and production requests

The **Production Table** tab uses three days of orders, starting with the selected date, to show how many freight units of each product variation you need to make and how much raw supply that takes. From the same screen you enter product inventory and create and track production requests.

[![▶ Video: Read the production table and manage inventory and production requests](../assets/oroshi-guide/posters/production.en.webp)](../assets/oroshi-guide/videos/production.en.mp4)

- **Where:** Navbar › **Orders** › pick a date › **Production Table** tab
- **Who can use it:** Admin, VIP user, Employee ([Roles and permissions](roles.md))
- **Set up first:** [Products](products.md) (each variation's production zones, default shipping receptacle, Primary Content Volume and Default Shelf Life), [production zones](products.md), [shipping receptacles](shipping-setup.md), and [orders](creating-orders.md) from that date on

## Screen layout

The Production Table tab has four sub-tabs and a **Submit Request** link at the far right.

| Sub-tab | What it shows |
|---|---|
| **Manufacturing Date Table** (opens first) | Rows are **manufacturing dates** (selected day, next day, day after); columns are product variations |
| **Shipping Date Table** | Rows are **shipping dates** (selected day, next day, day after); columns are product variations |
| **Production Request** | Production requests for inventory made in that window (editable in place) |
| **Inventory Table** | Inventory made in that window with its related orders and production requests |

Each sub-tab loads the first time you open it, and each has its own export bar (paper, PDF, **CSV**) at the top.

### Production zones and product groups

Tables are grouped under headings such as "Zone A, Zone B Zone": the heading joins the names of the production zones set on the product's variations. Only products with at least one variation are listed, products with more variations first, then by name.

### Reading the manufacturing and shipping date tables

Each product has a card: product name on the left, the table in the middle, required supply totals on the right.

- **Header row:** the top-left cell reads "Manufacturing Date/Product Variation" or "Shipping Date/Product Variation". Then come region names (vertical) and the **handles** of that region's variations. Hover a handle to see the variation details and its default shipping receptacle.
- **Date rows:** the selected day, the next day and the day after (shown as "12月15日").
- **Cells with orders:** one line per inventory (manufacturing date + expiration combination): "inventory label: freight units".
  - The label is "+3日" (days until expiration) on the manufacturing date table, and "12月16日 +3日" (manufacturing date and days until expiration) on the shipping date table.
  - The number is the total **freight quantity** of the orders. Hover it to see "items | shipping containers | freight units".
  - If that inventory holds at least one freight unit of stock, the number turns red and is followed by "- stock freight units (green) = freight units to make".
  - Click it to open the **Product Inventory management** window for that inventory.
- **Cells without orders:** a grey blank. Click it to open the **Product Inventory management** window and enter stock for that date. The manufacturing date is the row date on the manufacturing date table, and the **day after** the row date on the shipping date table; the expiration date is the manufacturing date plus the variation's Default Shelf Life. For a variation without a Default Shelf Life you enter the expiration date in the window. If stock already exists, its freight units (and production request numbers) appear in faint text.

> [!IMPORTANT]
> Opening a cell without orders needs the variation's **Default Shelf Life**. If a variation has no shelf life set, the table may fail to display.

### Required supply totals (right side of the card)

Under **Total**, each raw supply ("region - supply type (supply variations)") shows the volume still to produce over the three days:

```
Volume = Σ (ordered items − inventory quantity) × Primary Content Volume × product's Supply Loss Adjustment (rounded up)
```

Stock that exceeds orders is subtracted. Supplies with a total of zero or less are not shown.

## How to create production requests in one step (Submit Request)

1. Pick the date and open the **Production Table** tab.
2. Click **Submit Request** (⏩) at the top right. The confirmation "Create production request for this day?" appears.
3. Click **OK**. The Production Table tab reloads.

For every inventory used by **orders shipping on the selected date**, one production request is created for the missing quantity:

```
Requested qty = items of unshipped orders using that inventory − inventory quantity − sum of what open (not completed) requests still have to make (requested − fulfilled)
```

- Nothing is created when nothing is missing (no negative requests), so clicking again only adds what is still missing.
- Fulfilled quantities are already in the inventory quantity, so they are not counted twice.
- The production zone is the variation's first production zone; the container is its default shipping receptacle.

## How to enter product inventory

1. Click a cell on the manufacturing or shipping date table. The **Product Inventory management** window opens.
2. The top shows "variation - manufacturing date +days" and the manufacturing and expiration dates.
3. Enter the stock quantity and click **Update**. The button changes to "更新中..." while it saves.
4. Close the window with **Close** or the × button.

| Field | What it means | Required | Example |
|---|---|---|---|
| **Quantity** (new) / **Inventory quantity** (existing) | Number of finished items, in the product's unit | Yes | 120 |

- The quantity must be a whole number of 0 or more.
- Manufacturing date, expiration date and variation cannot change after the inventory is created (you get an error). The expiration date must be after the manufacturing date. There is only one inventory per variation + manufacturing date + expiration date.
- Inventories are also created automatically when an order is saved (one per variation + manufacturing date + expiration date).

The lower part of the window shows:

- **Related orders**: the orders using this inventory (buyer, shipping date, items, boxes, freight units) and a **Total** row.
- **Production requests**: existing requests and a form for a new one.

## How to create and update production requests

1. In the **Production requests** section of the **Product Inventory management** window, choose a **Production zone** and **Shipping container** (prefilled with the variation's first production zone and default receptacle).
2. Enter the **Requested qty** and click **Create**. The window refreshes and the request is listed.
3. As work is done, enter the finished amount in **Fulfilled qty**, choose the **Status** (Pending, In progress, Completed) and click **Update**.
4. To remove a request, click **Delete** and confirm "Are you sure you want to delete this?".

| Field | What it means | Required | Example |
|---|---|---|---|
| **Production zone** | Where the work happens (chosen only when creating) | Yes | Plant 1 |
| **Shipping container** | Container to pack into (chosen only when creating; shown in 【】 afterwards) | Yes | Large foam box |
| **Requested qty** | Quantity to make (whole number, product unit) | Yes | 60 |
| **Fulfilled qty** | Quantity finished (shown after creating) | Yes | 40 |
| **Status** | Pending, In progress or Completed (shown after creating). Completed requests are left out of **Submit Request** | Yes | In progress |

> [!IMPORTANT]
> Changing **Fulfilled qty** changes the inventory quantity by the same difference. Example: 0 → 40 adds 40 to stock. Do not also add the same items by hand in the inventory quantity, or they are counted twice.

The container shown in 【】 on a saved request is the one chosen for that request.

## Production Request and Inventory Table sub-tabs

- **Production Request:** for inventory with a manufacturing date from the selected day to two days later, request forms are listed by product › variation › inventory ("12月16日 +3日"). You can update **Requested qty** / **Fulfilled qty** / **Status** or delete in place. With no requests you see "No production requests for (date)."
- **Inventory Table:** for the same window, each inventory with its related orders, production requests and a new-request form.

The Inventory Table sub-tab lists every inventory in the window, with or without production requests. Days without inventory show "No inventory for (date)."

## How to export (PDF and CSV)

Each sub-tab's button opens a PDF in a new browser tab; **CSV** downloads right away. With **Paper: auto** the defaults below apply (you can switch to **A4** or **B4**; orientation is fixed).

| Sub-tab | Button | Document | Default paper | Contents |
|---|---|---|---|---|
| Manufacturing Date Table | **By manufacture** | Production by manufacture date | B4 landscape | Per zone and product, a date × variation grid. Cells show "inventory label: freight units to make" (with "freight − stock n" when there is stock). Per-product **Required supply** box and a final **Required supply total** table (supply, volume, unit) |
| Shipping Date Table | **By shipping** | Production by shipping date | B4 landscape | Same, with shipping dates as rows |
| Production Request | **Requests** | Production requests | A4 portrait | Summary boxes **Requests**, **Open**, **Total requested**, **Total fulfilled**; then variation, inventory, Req., Done, Left, Status, Zone, Container per request |
| Inventory Table | **Inventory** | Inventory sheet | A4 portrait | Per inventory: variation, Mfg. date, Best before, Stock, Boxes, Ordered, Balance (stock − ordered), Open req. |

- PDFs cover the selected day through two days later. Products with neither orders nor stock are left out of the production grids.
- **Status** on the requests sheet is Pending, In progress or Completed. There is no status field on screen, so requests normally show Pending.
- **Boxes** on the inventory sheet is the stock converted to freight units.
- File names are "<document>_<date>". CSV column headings are in Japanese.

## Tips and gotchas

- **No numbers in the table:** no orders have a shipping date (shipping date table) or manufacturing date (manufacturing date table) in those three days.
- **Stock is not subtracted:** stock is converted to freight units as quantity ÷ items per box ÷ boxes per freight unit of the receptacle. When those settings are whole numbers the result is rounded down, so stock smaller than one freight unit is not subtracted.
- **Submit Request adds nothing:** requests already cover the ordered quantity.

## Related pages

- [Supply Quantity tab](supply-usage.md)
- [Products, variations and production zones](products.md)
- [Shipping setup (receptacles)](shipping-setup.md)
- [Orders](orders.md)
- [Documents (PDF) reference](documents.md)
