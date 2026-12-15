# Order search

**Order search** finds orders by date range and by buyer, product, shipping method and other conditions, and lists them grouped by buyer. Use it to review one buyer's orders for a month, or to check when and where a product was shipped.

[![▶ Video: Searching orders](../assets/oroshi-guide/posters/order-search.en.webp)](../assets/oroshi-guide/videos/order-search.en.mp4)

- **Where:** Navbar › **Order search**
- **Who can use it:** Admin, VIP user and Employee ([Roles and permissions](roles.md))
- **Set up first:** some orders to search ([Creating and editing orders](creating-orders.md))

## Screen layout

The screen has two panels.

| Panel | Contents |
|---|---|
| **Order Search** (top) | The search conditions and the **Search** button |
| **Order Search Results** (bottom) | Matching orders, grouped by buyer. With no matches you see "No orders found matching search criteria." |

When you first open the screen, **Shipping Date (from)** and **Shipping Date (to)** are set to today, so today's shipments are listed.

## How to search for orders

1. Click **Order search** in the navbar.
2. Click **Shipping Date (from)** and **Shipping Date (to)** and pick the range in the date picker. To search by arrival instead, use **Arrival Date (from)** and **Arrival Date (to)**.
3. If needed, choose conditions in the lists below. To pick several entries in one list, hold Ctrl (⌘ on a Mac) while clicking; hold Shift to pick a range.
4. Click **Search**. The page reloads and the matching orders appear under **Order Search Results**.

> [!TIP]
> You can combine every condition. Several entries in one list match **any** of them; different lists must **all** match. A list with nothing selected is not used as a condition.

## Search conditions

| Field | What it means | Required | Example |
|---|---|---|---|
| **Shipping Date (from)** | Orders shipping on or after this day. Defaults to today | — | 2026-12-01 |
| **Shipping Date (to)** | Orders shipping on or before this day. Defaults to today | — | 2026-12-31 |
| **Arrival Date (from)** | Orders arriving on or after this day. Empty (no condition) by default | No | 2026-12-02 |
| **Arrival Date (to)** | Orders arriving on or before this day. Empty by default | No | 2026-12-31 |
| **Order Category** | Orders that have the selected order categories (multiple allowed) | No | Urgent |
| **Buyer Category** | Orders of buyers in the selected categories (multiple allowed) | No | Market |
| **Buyer** | Orders of the selected buyers. Active buyers are listed by full name in Associated System ID order (multiple allowed) | No | Tsukiji Market A |
| **Shipping Organization** | Orders using a shipping method of the selected organization (a carrier, for example). Active ones, in name order | No | Yamato Transport |
| **Shipping Method** | Orders using the selected shipping methods (active ones) | No | Chilled |
| **Product** | Orders for the selected products | No | Shucked |
| **Product Variation** | Orders for the selected variations (active ones, listed by name) | No | Shucked 500g pack |
| **Shipping Receptacle** | Orders using the selected receptacles (active ones) | No | Large foam box |

You can pick dates in the date picker or type them as "2026-12-01".

## Reading the results

Results are shown on **one card per buyer**.

- Card header: the buyer's color dot and **Handle** (short name); the badge on the right is the buyer's **Associated System ID**.
- Each row in the card is one order.

| Column | Contents |
|---|---|
| **Order Number** | The order's number (a running number assigned by the system) |
| **Product** | Product name |
| **Product Variation** | Variation name |
| **Shipping Organization** | The organization the shipping method belongs to |
| **Shipping Method** | Shipping method name |
| **Shipping Date** | Shipping date (for example 2026-12-15) |
| **Arrival Date** | Arrival date |
| **Item Quantity** | Number of items |
| **Receptacle Quantity** | Number of receptacles, with the receptacle name in small text below |
| **Freight Quantity** | Number of freight bundles |
| **Sale Price Per Item** | Selling price per item in yen. Orders without a price show 0.0 |

> [!NOTE]
> The results are for checking only. You can't open an order from a row, and there are no totals or CSV/PDF exports here. To fix an order, open its shipping date on [Orders](orders.md). Daily documents and CSV files come from tabs such as [Shipping](shipping.md) and [Sales and revenue](sales-and-revenue.md).

## Tips and gotchas

- **Wide ranges are slow.** A long period or no conditions can return many orders and take a while to show. Narrow it down by buyer or product.
- **Some orders show a price of 0.0.** Their unit price hasn't been entered yet. Enter it on the [Unit Price Entry](sales-and-revenue.md) tab.
- **I want to search by a hidden buyer or variation.** The lists only include active (shown) entries.

## Related pages

- [Orders](orders.md)
- [Creating and editing orders](creating-orders.md)
- [Sales and revenue](sales-and-revenue.md)
- [Payments](payments.md)
