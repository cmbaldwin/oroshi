# Shipping table and shipping documents

The **Shipping Table** tab shows the orders for the selected shipping date as a "buyer × product" table for each shipping organization, and prints three PDFs: the packing check chart, the combined shipping list and per-buyer shipping slips. Use it to check loads on shipping day and to prepare the papers that go out with each delivery.

[![▶ Video: Check the shipping table and print shipping documents](../assets/oroshi-guide/posters/shipping.en.webp)](../assets/oroshi-guide/videos/shipping.en.mp4)

- **Where:** Navbar › **Orders** › pick a date › **Shipping Table** tab
- **Who can use it:** Admin, VIP user, Employee ([Roles and permissions](roles.md))
- **Set up first:** [Shipping setup](shipping-setup.md) (shipping organizations and methods), [Buyers](buyers.md) (shipping methods and categories), and that day's [orders](creating-orders.md)

## Screen layout

1. At the top is the **filter** card (funnel icon, **Reset**, and a badge with the number of active filters). It works as on the [Order Table](orders.md).
2. Below it there is **one card per shipping organization**. The card title is the organization name; the export bar is on the right.
3. When there are no matching orders (including after filtering) you see "No orders or order templates registered yet."

### The shipping organization table

| Part | Contents |
|---|---|
| Columns | **Buyer**, every registered product (by name), **Total** |
| Rows | Buyers linked to the organization's shipping methods, in **Associated System ID** order, with the buyer's color and handle |
| Cells | One line per product variation: "freight units (variation handle)". Hover to see the shipping method names |
| **Total** column | The buyer's total freight units (blank when 0) |
| Last row | Freight units per product and the card's grand total |

Every number in the table is the orders' **freight quantity**.

### Showing buyers without orders

The select at the left of the export bar controls rows for buyers that have no orders:

| Option | Rows on screen |
|---|---|
| **Hide buyers without orders** (default) | Only buyers with orders |
| **Show all buyers** | Every buyer of that shipping organization |
| A buyer category name | Buyers with orders, plus buyers in that category without orders |

The same choice is used for the **Check** PDF (see below).

## How to print shipping documents

1. Pick the shipping date and open the **Shipping Table** tab.
2. If needed, narrow the orders with the filter (buyers, shipping methods, order categories).
3. On the card of the shipping organization you want, choose whether to show buyers without orders and the paper size.
4. Click **Check**, **List** or **Slips**. The PDF opens in a new browser tab.
5. Print it with your browser's print command.

A PDF contains only that shipping organization's orders. The header shows the document type, "`<organization>` Shipping sheet", any active filters, the date and your company name; the footer shows when it was generated and the page number. The file is named `<date>_<document>.pdf`.

| Button | Document | Default paper | Contents |
|---|---|---|---|
| **Check** | Packing check chart | B4 landscape | Buyer (color, handle) × product grid. Cells list freight units and handle per variation. A **Total** per buyer ("–" for 0); last row with product totals and the grand total |
| **List** | Combined shipping list | B4 landscape | One row per order: buyer, product, variation (handle), shipping method, Qty, Freight Quantity, Notes (the order note). A rule separates buyers; the **Total** row shows the order count, Qty and Freight Quantity |
| **Slips** | Per-buyer shipping slips | A4 portrait | One page per buyer with orders: "Deliver to" with the buyer name, your company contact block, shipping date, "Shipped by" (organization), a No. / product / variation / Qty / Freight Quantity table with **Total**, the line "The items above have been shipped. Please check them on arrival.", and **Shipped** / **Inspected** stamp boxes. With nothing to ship: "No matching shipments." |

- Paper can be **Paper: auto** (the defaults above), **A4** or **B4**. Orientation is fixed per document.
- In these PDFs **Qty** is the order's item quantity and **Freight Quantity** is the order's freight quantity.
- The "buyers without orders" choice only affects **Check**. **List** and **Slips** always contain only buyers with orders.
- The **buyer**, **shipping method** and **order category** filters are applied to the PDFs.

> [!NOTE]
> If you choose a buyer category for **Check**, the PDF rows become "every buyer in that category" (buyers outside the category are left out even if they have orders). This differs from the screen, so choose **Show all buyers** when you want everyone. The **Select Buyer Categories** filter is not applied to the PDFs.

## How to download the CSV

Click **CSV** on a card to download `Shipping Table_<date>.csv`. Columns: shipping organization, buyer, product, variation, shipping method, quantity, freight quantity.

The CSV holds only the orders of the card's **shipping organization**, narrowed by the active filters (buyers, buyer categories, order categories, shipping methods). The file name and column headings follow the display language.

## Tips and gotchas

- **A buyer's row is missing:** the buyer is not linked to any shipping method of that organization ([Buyers](buyers.md)).
- **Too many product columns:** every registered product gets a column; products without orders stay blank.
- **The PDF does not open:** allow pop-ups (new tabs) for the site in your browser.

## Related pages

- [Order Table](orders.md)
- [Shipping setup](shipping-setup.md)
- [Buyers](buyers.md)
- [Documents (PDF) reference](documents.md)
- [Unit price entry and revenue](sales-and-revenue.md)
