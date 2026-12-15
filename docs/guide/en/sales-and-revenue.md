# Unit price entry and revenue

On the **Unit Price Entry** tab you enter the selling price for each order of the selected shipping date, buyer by buyer. The **Revenue & Calculation** tab shows the day's sales, costs and profit by product, product variation and order. Both export to PDF and CSV.

[![▶ Video: Enter unit prices and review revenue](../assets/oroshi-guide/posters/sales-and-revenue.en.webp)](../assets/oroshi-guide/videos/sales-and-revenue.en.mp4)

- **Where:** Navbar › **Orders** › pick a date › **Unit Price Entry** tab / **Revenue & Calculation** tab
- **Who can use it:** Admin, VIP user, Employee ([Roles and permissions](roles.md))
- **Set up first:** [Buyers](buyers.md) (commission percentage, handling, optional and daily costs), [Shipping setup](shipping-setup.md) (shipping method costs), [Materials and packaging](materials.md), and that day's [orders](creating-orders.md)

## Screen layout

### Unit Price Entry tab

| Part | Contents |
|---|---|
| Export bar (top) | Paper select, **Prices** PDF button (tag icon), **CSV** |
| Buyer buttons | Buyers with orders that day (active buyers only, in **Associated System ID** order). Color, buyer name and a yellow badge with the number of orders whose unit price is still 0 |
| Buyer card | The selected buyer's orders, grouped in one card per product |

Each order line shows:

- The product variation ("name - volume - region"). Click it to open the order details.
- 🚚 **Freight Quantity**, 📦 **Box Quantity**, 🏷 **Item Quantity** "@"
- The unit price box (yen) and the **¥** button

A price box showing 0 is yellow; the yellow clears as soon as you type a non-zero price. When the tab opens, the first buyer that still has unpriced orders is opened for you. Days without orders show "No orders or order templates registered yet."

### Revenue & Calculation tab

| Part | Contents |
|---|---|
| Filter card | Filter by buyer, buyer category, shipping method and order category (works as on the [Order Table](orders.md)). Filters also apply to the amounts and the exports |
| Export bar | Paper select, **Revenue** PDF button (calculator icon), **CSV** |
| Left menu | **Grand Total**, each product, **Extra Expenses Total**, ↑ (back to top). Click to scroll there; the section in view is highlighted (scrollspy) |
| **Grand Total** card | **Revenue Subtotal**, **Expense Subtotal** (−), **Extra Expenses Subtotal** (−), **Grand Total** |
| Product cards | Per product variation, the order lines and the variation's **Revenue Subtotal**, **Expense Subtotal** and **Total**; the product's three figures at the bottom of the card |
| **Buyer & Shipping Method Extra Expenses Total** card | **Buyer Daily Cost** (each buyer's **Daily Cost Subtotal** and the **Buyer Daily Cost Subtotal**) and **Shipping Method Daily Cost** (per method; hidden when its total is 0). **Extra Expenses Total** appears when both exist |

Each order line shows the order category colors, the buyer (click to open the order), then the calculation:

```
freight  boxes  items @ price ¥  = sales ¥  x commission =  income ¥
🚚 - shipping ¥   🏷 - materials ¥   (Adjustment ¥)   Total ¥
```

The shipping tooltip reads "(Calculated when order updated) Shipping Cost Total"; the adjustment tooltip shows the order note. The adjustment is hidden when it is 0. In English, amounts are shown with a leading "¥" (for example "¥1,200").

## How to enter unit prices (Unit Price Entry)

1. Pick the shipping date and open the **Unit Price Entry** tab. A buyer with unpriced orders opens.
2. Type the selling price per item (yen) in a yellow box.
3. Press Enter or click elsewhere (or click **¥**). The price saves automatically.
4. While saving, **¥** turns yellow; when saved it turns green and the buyer badges (unpriced counts) refresh.
5. Click another buyer button and repeat.

| Field | What it means | Required | Example |
|---|---|---|---|
| Unit price (**Sale Price Per Item**) | Selling price for one item, in yen. 0 or more | Yes | 1200 |

- If the price cannot be saved, the error appears in a browser dialog and the button turns orange.
- Saving a price also recalculates the order's shipping and materials costs with the current buyer, shipping method and material settings.

> [!TIP]
> A buyer's badge disappears once every price is entered. Check that no badges remain before moving on to [payments](payments.md) and invoicing.

## How revenue and profit are calculated

Each order is calculated as follows (values are computed when the order is saved and shown rounded to whole yen).

| Item | Formula |
|---|---|
| Sales | unit price × item quantity |
| Income | sales × buyer's **Commission Percentage** |
| Shipping | box quantity × (buyer's **Handling Cost (per bundle)** + **Optional Cost (per bundle)**\* + method's **Per Shipping Receptacle Cost**) + freight quantity × method's **Per Freight Unit Cost** |
| Materials | receptacle **Cost** × box quantity + the product's material costs + the variation's packaging cost × item quantity |
| Expenses | materials + shipping − adjustment |
| Total (profit) | sales − expenses |

\* The optional cost is added only when **Add buyer optional cost** is checked on the order.

- An order bundled with another order (**Select Bundled Order**) has 0 shipping. When **Share shipping receptacle cost with bundled order?** is checked, the receptacle cost is 0.
- Material costs depend on each material's unit (per item, per receptacle, per freight unit, and so on) ([Materials and packaging](materials.md)).
- The **adjustment** is subtracted from expenses, so it raises the total.
- Variation and product **Revenue Subtotal**, **Expense Subtotal** and **Total** are the sums of the values above.

The page-level figures are:

```
Revenue Subtotal        = Σ income
Expense Subtotal        = Σ expenses
Extra Expenses Subtotal = "Daily Cost" of the buyers with (filtered) orders that day + "Daily Cost" of their shipping methods
Grand Total             = Σ total − Extra Expenses Subtotal
```

> [!NOTE]
> The commission is applied only to **Income**. An order's **Total** and the **Grand Total** use sales before commission. So if any buyer's commission is not 1, "Revenue Subtotal − Expense Subtotal − Extra Expenses Subtotal" does not equal the **Grand Total**. The commission is used as a decimal multiplier (1 = 100%, 0.95 = 95%).

The third figure at the bottom of a product card (dark background) is the product's **Total** (profit), labeled "<product> Total".

## How to export (PDF and CSV)

| Tab | Button | Document | Default paper | Contents |
|---|---|---|---|---|
| Unit Price Entry | **Prices** | Price sheet | A4 portrait | Summary boxes **Buyers**, **Orders**, **Unpriced** (red when 1 or more), **Total sales**. Per buyer: product, variation, Qty, Unit price ("Not set" in red when 0), Subtotal, and a **Subtotal** row |
| Revenue & Calculation | **Revenue** | Revenue statement | A4 landscape | Summary boxes **Income**, **Expenses**, **Other costs**, **Net total**. Per product: variation, buyer, Qty, unit price, Income, Materials, Shipping, Adjustment, Profit (variation subtotals, product total). Ends with "Buyer and shipping method costs" |

1. Pick a paper size if needed (**Paper: auto**, **A4** or **B4**). Orientation is fixed.
2. Click the PDF button. It opens in a new browser tab.
3. Click **CSV** to download right away.

- Price sheet CSV ("Price sheet_<date>.csv"): buyer, product, variation, Qty, unit price, subtotal. The price sheet has no filters and covers all of the day's orders.
- Revenue CSV ("Revenue statement_<date>.csv"): buyer, product, variation, Qty, unit price, sales, materials, shipping, adjustment, expenses, profit, plus a **Total** row. Filters are applied.
- CSV column headings follow the display language. In the revenue PDF, "Income" is after commission; in the CSV, "Sales" is before commission.

## Tips and gotchas

- **A buyer button is missing:** the buyer has no orders that day. Inactive (hidden) buyers still get a button when they have orders that day, so their prices can be entered.
- **No decimals in the price box:** unit prices are shown as whole numbers.
- **Shipping or materials use old settings:** these costs are calculated when the order is saved. After changing settings, re-save the price or update the order to recalculate.

## Related pages

- [Order Table](orders.md)
- [Creating orders](creating-orders.md)
- [Buyers](buyers.md)
- [Materials and packaging](materials.md)
- [Payments](payments.md)
- [Documents (PDF) reference](documents.md)
