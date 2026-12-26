# Scanning and confirming order sheets

Upload a photo or PDF of a handwritten [order sheet](order-sheet-layouts.md) and the buyers, products and quantities are read for you. Check and fix them, then **Confirm orders** to create the orders. No order changes until you confirm.

[![▶ Video: Turning a scanned sheet into orders](../assets/oroshi-guide/posters/order-sheet-scanning.en.webp)](../assets/oroshi-guide/videos/order-sheet-scanning.en.mp4)

- **Where:** Navbar › **Order sheets** › **Scan a sheet**
- **Who can use it:** Admins and VIP users scan and confirm; employees can view ([Roles and permissions](roles.md))
- **Set up first:** [A layout in use](order-sheet-layouts.md), and a Gemini API key set by your system administrator

> [!IMPORTANT]
> Uploaded sheets are sent to Google's Gemini API to be read. They contain customer names, so your system administrator should use an API key with billing enabled. On the free tier, Google may use what is sent to improve its products.

## Screen layout

The **Scanned sheets** list has the tabs **To review** (including sheets still being read), **Confirmed**, **Failed** and **Archived**. A sheet with rows to look at is marked **N to check**.

The **Review sheet** screen has these parts.

| Part | Contents |
|---|---|
| Top card | **Shipping date** and where it came from (**Entered by hand**, **Date on the sheet**, **Date in the file name**), and **Sections to leave out** |
| **Uploaded sheet** | The original. **Zoom in**, **Zoom out**, **Fit width**, **Open in a new tab** |
| **Rows on the sheet** | The reading, arranged like the layout |
| **Orders to create** | The orders that confirming will make |

A row is **Needs fixing** (you cannot confirm until it is fixed), **Needs a look** (please check it), **Checked** or **Left out**.

## How to upload

1. Open **Order sheets** › **Scan a sheet**.
2. Choose files under **Files**, or click **Take a photo**.
3. Click **Read**. With one file, the review screen opens and fills in when reading is done.

You can use a one-page PDF, JPEG, PNG or WebP, up to 14 MB per file and 10 files at once. Each file becomes one sheet. HEIC photos and password-protected PDFs do not work. Each person can read or chat up to 30 times an hour.

Take the whole sheet straight on, with the version stamp at the top right readable.

## How to check and fix

1. Check the **Shipping date**. Enter it if it is missing.
2. Tick any sections under **Sections to leave out**.
3. Click **Needs a look** to filter, and **Next** to step through.
4. Click a cell to open its row. Compare it with the original, fix it, and click **Save**. Saving clears the "needs a look" mark.
5. Add anything missed with the **+** on an empty cell, or **Add a row**.

A row needs a look when, for example: the reading is unsure; the buyer, product or quantity is missing; the quantity is over three times the largest in the last 90 days; the written name differs from the cell's buyer; or the variation was guessed from past orders.

## How to confirm the orders

1. Under **Orders to create**, check buyer, quantity, receptacle, shipping method, dates and unit price. **Settings from** shows whether they came from a template, the last order or the defaults.
2. If an order for the same buyer and variation already exists that day, check **Action**: **Update the existing quantities**, **Add a separate order** or **Leave out**. Orders already shipped or billed cannot be updated.
3. Click **Confirm orders** and confirm.

New orders are created as **Confirmed**. A sheet can be confirmed only once. Afterwards you see **Orders confirmed from this sheet** and **Open the orders of this day**.

## Fields

| Field | What it means |
|---|---|
| **Quantity**, **Pack size** | Enter quantities in the layout's unit (boxes or items). A pack size picks the matching variation, unless you chose one yourself |
| **Buyer**, **Product variation** | Who and what to order. If the variation does not exist, **Create a product variation**, then **Refresh the lists** |
| **Bundled** | Ships with another order |
| **Leave out** | This row does not become an order |
| **Shipping method**, **Receptacle**, **Expiration date**, **Unit price** | Empty fields come from the template, then the last order, then the product settings |
| **Back to the reading** | Undo your changes |

## Tips and gotchas

- **Reading failed** — Read the message, then click **Read again** or enter the rows by hand.
- **I want to read it again** — Choose a layout and click **Read again**. The current rows and corrections are removed. A confirmed sheet cannot be read again.
- **"There are other sheets with the same file."** — Make sure you do not order twice.
- **"Orders or rows changed after this page was shown…"** — Nothing was saved. Check the plan and confirm again.
- **Deleting a sheet** — **Delete** removes the sheet and its file. Orders already made stay.
- **"Scanning is not available here."** — Scanning is switched off or no key is set. Ask your system administrator. Demo accounts cannot scan.

## Related pages

- [Order sheet layouts and printing](order-sheet-layouts.md)
- [Reading rules](order-sheet-rules.md)
- [Orders dashboard](orders.md)
