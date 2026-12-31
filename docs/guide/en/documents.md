# Documents and exports

A reference of every printable document (PDF) and CSV export in Oroshi: where to create it, what it contains, and its default paper size and orientation. For how each document fits into the daily work, follow the link to its workflow page.

- **Where:** see the table below for each document
- **Who can use it:** anyone who can open the screen the document lives on ([Roles and permissions](roles.md))
- **Set up first:** your company information, printed as the issuer on every document ([Settings dashboard](settings-dashboard.md))

## Summary table

| Document (Japanese / English UI) | Created on | Button | Type | Default paper |
|---|---|---|---|---|
| 荷物確認用出荷表 / Packing check chart | Orders › Shipping Table (per shipping organization) | **Check** | PDF | B4 landscape |
| まとめた出荷明細表 / Combined shipping list | Orders › Shipping Table (per shipping organization) | **List** | PDF | B4 landscape |
| 卸先用出荷表 / Per-buyer shipping slips | Orders › Shipping Table (per shipping organization) | **Slips** | PDF | A4 portrait |
| Shipping CSV | Orders › Shipping Table | **CSV** | CSV | — |
| 供給量表 / Supply volumes | Orders › Supply Quantity | **Supply**, **CSV** | PDF, CSV | A4 portrait |
| 製造日表 / Production by manufacture date | Orders › Production Table | **By manufacture**, **CSV** | PDF, CSV | B4 landscape |
| 出荷日表 / Production by shipping date | Orders › Production Table | **By shipping**, **CSV** | PDF, CSV | B4 landscape |
| 製造依頼表 / Production requests | Orders › Production Table | **Requests**, **CSV** | PDF, CSV | A4 portrait |
| 在庫表 / Inventory sheet | Orders › Production Table | **Inventory**, **CSV** | PDF, CSV | A4 portrait |
| 単価記載表 / Price sheet | Orders › Unit Price Entry | **Prices**, **CSV** | PDF, CSV | A4 portrait |
| 収入・計算書 / Revenue statement | Orders › Revenue & Calculation | **Revenue**, **CSV** | PDF, CSV | A4 landscape |
| 注文票 / Order sheet | Order sheets | **Print order sheet**, **Print (PDF)** | PDF | A4, B4 or A3 (set in the layout) |
| 支払明細書 / Settlement statement | Supplies › supplier invoices | Preview, create | PDF (optionally password-protected) | A4 portrait |
| 供給・受入チェック表 / Supply receiving check sheet | Supplies › supply date | Check sheet | PDF | A4 portrait |

## Common controls

### Export toolbar

Each tab under **Orders** (Shipping Table, Supply Quantity, Production Table, Unit Price Entry, Revenue & Calculation) has this export toolbar at the top right:

1. Choose the paper in the **Paper** list. **Paper: auto** (the default) uses the document's default paper; **A4** or **B4** forces that size. Orientation (portrait or landscape) is fixed per document and cannot be changed.
2. Click a document button (an icon and a short name; hover to see the full name). The PDF opens in a new browser tab.
3. Click **CSV** to download the table as a CSV file ("Download this table as CSV").

- Documents contain the orders of the selected date. Order templates are never included.
- On the Shipping Table and Revenue & Calculation tabs, the filters you set on screen (order categories, buyers, shipping methods, buyer categories) also apply to the documents and are printed under the title (the Shipping Table PDFs ignore the buyer category filter).
- CSV files are UTF-8 with a BOM, so Excel opens them without garbled Japanese.

### Shared design

- The header shows the document name and date, your company information as issuer (whichever of name, postal code, address, phone, fax, email, website and registration number are set), and when it was generated.
- Documents use the language of the screen: Japanese when the app is in Japanese, English when you switch to English (🇬🇧).
- Japanese fonts are embedded in every PDF, so documents look the same on any computer or printer.

### Printing tips

- In the print dialog choose **Actual size** (100%) and turn off "Fit to page" or other scaling.
- Load B4 paper for B4 documents. If you only have an A4 printer, choose **A4** in the toolbar and create the document again (easier to read than shrinking B4).
- Set the print dialog to **Landscape** for landscape documents.

## Shipping documents

Created from the top right of each shipping organization's card on the [Shipping](shipping.md) page (**Shipping Table** tab). That card's toolbar has an extra list, before the paper list, that controls which buyers appear:

| Option | Buyers on the packing check chart |
|---|---|
| Hide buyers without orders (default) | Only buyers with orders that day |
| Show all buyers | Every buyer of that shipping organization |
| A buyer category name | Buyers in that category |

### Packing check chart

- **Contents:** a table of buyers (rows) by products (columns). Each cell shows the freight quantity per product variation, each row ends with the buyer's total, and the bottom row shows per-product totals and the grand total. Buyers are color-coded and sorted by associated system ID.
- **Paper:** B4 landscape (default)
- **File name:** `<shipping date>_Packing check chart.pdf`

### Combined shipping list

- **Contents:** every order of the shipping organization in one table: buyer (handle), product, product variation, shipping method, item quantity, freight quantity, note. The last row totals the quantities.
- **Paper:** B4 landscape (default)

### Per-buyer shipping slips

- **Contents:** one page per buyer with product, product variation, item quantity, freight quantity and totals. Meant to hand to the buyer or pack with the shipment.
- **Paper:** A4 portrait (default)

### Shipping CSV

- **Columns:** shipping organization, buyer, product, variation, shipping method, quantity, freight quantity (only the clicked card's shipping organization, with the active filters applied)
- Contains every order of the date for all shipping organizations. The file is named `出荷表_<date>.csv`.

## Supply volumes

Created on the [Supply usage](supply-usage.md) page (**Supply Quantity** tab).

- **Contents:** the raw supply needed for the day's shipments, grouped by region › product › product variation (supply type, supply variations, volume, unit, product totals), followed by stock per product variation (ordered, in stock, difference).
- **CSV columns:** region, product, supply type, product variation, supply variation, supply volume, unit / product, product variation, ordered, stock, balance, unit, two tables separated by a blank line
- **Paper:** A4 portrait (default)

## Production documents

Created above each table on the [Production](production.md) page (**Production Table** tab). The manufacture-date and shipping-date sheets cover three days: the selected date and the two days after it.

### Production by manufacture date / by shipping date

- **Contents:** per production zone, a products × dates (manufacture or shipping date) table showing, per product variation, the boxes needed, the stock, and what is still needed after stock.
- **CSV columns:** zone, product, date, product variation, name, stock, freight quantity, freight in stock, freight needed
- **Paper:** B4 landscape (default)

### Production requests

- **Contents:** the list of production requests.
- **CSV columns:** zone, product, product variation, stock, requested, fulfilled, remaining, status (Pending / In progress / Completed), production zone, receptacle
- **Paper:** A4 portrait (default)

### Inventory sheet

- **Contents:** the list of product inventories.
- **CSV columns:** zone, product, product variation, manufacture date, expiration date, stock, freight quantity, ordered, balance, open requests, unit
- **Paper:** A4 portrait (default)

## Price sheet

Created on the Unit Price Entry tab ([Sales and revenue](sales-and-revenue.md)).

- **Contents:** per buyer, the order count and product, variation, quantity, unit price and subtotal. Orders without a price show "Not set". Ends with the sales total.
- **Paper:** A4 portrait (default)

## Revenue statement

Created on the Revenue & Calculation tab ([Sales and revenue](sales-and-revenue.md)). The on-screen filters apply.

- **Contents:** per product and variation: buyer, quantity, unit price, income, materials, shipping, adjustment, profit, with subtotals and totals; income and expense subtotals; extra per-buyer and per-shipping-method costs (such as daily costs) with their subtotal; and the grand total.
- **Paper:** A4 landscape (default)

## Settlement statement

Created on the [Supplier invoices](supplier-invoices.md) screen after choosing the period and supplier organization.

- **Contents:** payee (supplier organization or supplier) and issuer, purchase amount, consumption tax and amount paid this time; per-day lines with item, quantity, unit, unit price and amount; subtotals, daily totals and the total payment including tax. Tax uses the 8% reduced rate. Your registration number (from company information) is printed.
- **Variants:** one statement for the organization or one per supplier. Layout **標準版** (standard: daily breakdown with subtotals, optionally with a year-to-date summary) or **簡易版** (simple).
- **Paper:** A4 portrait (default; B4 can be chosen)
- **Password:** when supplier invoices are created and sent, each PDF gets its own random password (AES-256 encryption). Preview PDFs have no password.

## Supply receiving check sheet

Created from the supply date screen by choosing a region and reception times, as described on [Supply check sheets](supply-check-sheets.md).

- **Contents:** a receiving record per area and supplier (fields for sensory check, temperature (℃), salinity (%), final judgement, time and signature; acceptable / unacceptable), the acceptance criteria, recording frequency, a remarks area and sign-off boxes for the president and quality control. If there was no supply that day it prints "No supply for this day".
- **Paper:** A4 portrait (default; B4 can be chosen)
- **File name:** `Supply check sheet <date>.pdf`

## Tips and gotchas

- **The PDF does not open.** Documents open in a new tab; check your browser's pop-up blocker.
- **The document is empty.** There may be no orders (other than templates) on the selected date, or none that match the filters.
- **I want an English document.** Switch the app to English with 🇬🇧 first. CSV file names and column headings follow the display language too.
- **I'm told a password-protected PDF can't be created.** Password encryption needs the qpdf tool on the server. Contact your administrator.

## Related pages

- [Shipping](shipping.md)
- [Supply usage](supply-usage.md)
- [Production](production.md)
- [Sales and revenue](sales-and-revenue.md)
- [Supply check sheets](supply-check-sheets.md)
- [Supplier invoices](supplier-invoices.md)
