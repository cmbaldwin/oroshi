# Order sheet layouts and printing

An **order sheet** is the paper you write on when orders come in by phone or in person. You set up the buyers and products as a "layout" and print it as a PDF. Later you can [scan the handwritten sheet and turn it into orders](order-sheet-scanning.md).

[![▶ Video: Order sheet layouts and printing](../assets/oroshi-guide/posters/order-sheet-layouts.en.webp)](../assets/oroshi-guide/videos/order-sheet-layouts.en.mp4)

- **Where:** Navbar › **Order sheets** › **Layouts**
- **Who can use it:** Admins and VIP users create and edit; employees view and print ([Roles and permissions](roles.md))
- **Set up first:** [Buyers](buyers.md) and [Products](products.md)

## Screen layout

The **Order sheets** home screen shows how many sheets are **To review** and **Failed**, the version of the **Active layout**, and these cards.

| Card | What you can do |
|---|---|
| **Scan a sheet** | Upload a PDF or photo (admins and VIP users) |
| **Print order sheet** | Open the active layout as a PDF. Shown only when a layout is in use |
| **Layouts** | Create and edit the grid of the order sheet |
| **Reading rules** | Record [how you write your sheets](order-sheet-rules.md) |

Layouts are kept as versions (v1, v2, …). Each has one of four states.

| State | Meaning |
|---|---|
| **Draft** | Not used yet |
| **In use** | Used for printing and reading (only one) |
| **Used by scans** | A scanned sheet was read with it |
| **Archived** | Removed from the list |

## How to create a layout

1. Open **Order sheets** › **Layouts**.
2. Click **Build from my data**. You get an A4 landscape draft based on products ordered in the last 90 days and products with a template. To start from nothing, click **Blank draft**, choose **Name**, **Rows**, **Columns**, **Paper** and **Orientation**, then click **Create and edit**.
3. Adjust it in the editor and click **Save**.
4. Click **Back**, then **Publish**.

> [!NOTE]
> If some variations do not fit when you build from your data, you are told how many. You need at least one active product variation.

## How to edit a layout

1. On the version screen, click **Edit grid**.
2. Select a cell and type to make it a **Buyer** cell. Enter confirms and moves down, arrow keys move, Delete clears.
3. A **Heading** cell is a product section. The buyer and blank cells below it belong to that section until the next heading.
4. Move a whole section by dragging its heading, with the move buttons, or with Alt and an arrow key.
5. Click **Save**. Changes are not saved automatically.

A layout that is **In use** or **Used by scans** cannot be edited. Click **Copy to new version**, edit the copy, then publish it.

## Fields

| Field | What it means |
|---|---|
| **Name** | The layout's name (up to 80 characters) |
| **Rows**, **Columns** | Size of the grid (4–44 rows, 1–7 columns) |
| **Paper**, **Orientation** | A4, B4 or A3; landscape or portrait |
| **Cell type** | **Empty**, **Blank row**, **Buyer** or **Heading** |
| **Buyer**, **Printed name** | A registered buyer and the name printed on paper. Leave **(not registered)** for anyone else |
| **Marks (separated by spaces)** | Marks printed next to the buyer (up to 6, 12 characters each) |
| **Section name**, **Product** | The heading's name and its product. If you choose only the product, the variation is decided by the marks |
| **Quantity unit** | **Boxes are written** or **Items are written** |
| **Width (columns)**, **Rows below** | Size of the section |
| **Leave out when reading** | This section never becomes orders |

## How to print

1. Click **Order sheets** › **Print order sheet**, or **Print (PDF)** on a version screen.
2. Print the PDF. Write the ship date and notes by hand.

The version stamp at the top right (for example OROSHI-SHEET:v1) is used to pick the right layout when the sheet is read. Do not cut it off or cover it. A draft prints with "DRAFT".

## Tips and gotchas

- **"This layout needs an update"** — A buyer or product variation it uses is no longer active. Fix it with **Copy to new version**.
- **It cannot be published** — It has no heading, or red cells remain.
- **I want to delete a version** — Only a version that was never used can be deleted. Type its number (for example v2) and click **Delete**. Use **Archive** for the others.

## Related pages

- [Scanning and confirming order sheets](order-sheet-scanning.md)
- [Reading rules](order-sheet-rules.md)
