# Supply Quantity tab (raw supply needed and stock)

The **Supply Quantity** tab shows how much raw supply you need to fill the orders for the selected shipping date, and compares ordered quantities with stock for each product variation. Use it to decide how much raw material to buy and what still has to be produced.

[![▶ Video: Check the raw supply you need on the Supply Quantity tab](../assets/oroshi-guide/posters/supply-usage.en.webp)](../assets/oroshi-guide/videos/supply-usage.en.mp4)

- **Where:** Navbar › **Orders** › pick a date › **Supply Quantity** tab
- **Who can use it:** Admin, VIP user, Employee ([Roles and permissions](roles.md))
- **Set up first:** [Supply types](supply-types.md), [Products](products.md) (each variation's Primary Content Volume, region and supply type variations; each product's Supply Loss Adjustment), and that day's [orders](creating-orders.md)

## Screen layout

The tab heading reads **Supply variations & inventory**. To its right is the export bar (paper select, **Supply** PDF button, **CSV** button). The body has two panels, side by side (stacked on narrow screens). Each shows a spinner while it loads.

| Panel | Vertical label | What it shows |
|---|---|---|
| Left | **Supply Variation Quantity** | Raw supply needed for the day's orders, by region › product › product variation |
| Right | **Product Variation Inventory** | Ordered quantity, stock and the difference, by product › product variation |

Only orders whose **shipping date** is the selected date are counted (order templates are excluded). This tab has no filters.

### Supply Variation Quantity (left panel)

1. There is one card per **region** (where the variation's raw supply comes from). Variations whose region cannot be determined are grouped under "未設定地域" (unset region).
2. Inside a card, each product has a header row with "Product name (unit) - supply type", the product's **total volume** and the supply unit (for example kg).
3. Below it is one row per product variation: the variation name (italic), its supply type variations, and the volume needed.

### Product Variation Inventory (right panel)

Each product card has the column headings **Order Quantity**, **Inventory Quantity** and **Total Quantity**. For every product variation you see three numbers in the product's unit (for example packs):

| Column | Meaning |
|---|---|
| **Order Quantity** | Sum of the item quantities ordered for the day |
| **Inventory Quantity** | Quantity of the product inventory linked to those orders |
| **Total Quantity** | Inventory − ordered. Green when positive (stock left over); red when zero or less (short) |

## How the supply needed is calculated

The volume is calculated per order and then added up per variation and per product:

```
Volume = variation's Primary Content Volume × order item quantity × product's Supply Loss Adjustment
```

- **Primary Content Volume** is the amount of raw supply in one unit of the variation ([Products](products.md)).
- **Supply Loss Adjustment** is a factor on the product; the default is 1.0. Set it to 1.1, for example, to allow 10% for processing loss.
- Values on screen are rounded to one decimal place.

Example: a variation with 0.5 kg Primary Content Volume, 40 items ordered, Supply Loss Adjustment 1.1 → 0.5 × 40 × 1.1 = **22.0 kg**.

> [!TIP]
> A red Total Quantity means you need to make stock or raise a [production request](production.md). On the Production Table tab, **Submit Request** creates production requests from the day's orders in one step.

## How to export (PDF and CSV)

1. Pick a paper size if you need one. With **Paper: auto** the PDF is A4 portrait (you can choose **A4** or **B4**; the orientation stays portrait).
2. Click **Supply** (droplet icon). The **Supply volumes** PDF opens in a new browser tab.
3. For a spreadsheet, click **CSV**. The file downloads right away (UTF-8 with BOM, so Excel opens it correctly).

| Output | Contents |
|---|---|
| PDF **Supply volumes** | Company name, date and generation time in the header. "Supply by variation" (one table per region: product variation / supply variation / volume) and "Stock by product variation" (product / product variation / ordered / stock / balance; balance shown as +green, −red or ±0). Days without orders show "No orders for this day." |
| CSV | Two tables separated by a blank line: ① region, product, supply type, product variation, supply variation, volume, unit; ② product, product variation, ordered, stock, balance, unit. The CSV column headings are always in Japanese. |

The file name is "Supply volumes_<date>".

## Tips and gotchas

- **Everything is empty:** no orders ship on that date. Check the date.
- **How does stock go up?** Enter the quantity directly in the inventory window on the Production Table tab, or enter a **Fulfilled qty** on a production request ([Production](production.md)).
- **A Total Quantity of 0 is red too.** Having nothing left over is treated as a warning.

> [!NOTE]
> When several orders for the same variation share the same manufacturing and expiration dates, the on-screen **Inventory Quantity** can count that one inventory once per order. For the true stock figure use the PDF/CSV "stock" column (each inventory counted once) or the inventory view on the Production Table tab.

## Related pages

- [Orders (calendar and date dashboard)](orders.md)
- [Production table, inventory and production requests](production.md)
- [Products and variations](products.md)
- [Supply types](supply-types.md)
- [Documents (PDF) reference](documents.md)
