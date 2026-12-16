# Supply settings dashboard

**Supply settings** is where you register and edit the master data that Oroshi runs on: your company details, supplier organizations and suppliers, supply types, shipping, buyers, materials and products. Everything you set here is used by supplies, orders and printed documents.

[![▶ Video: Using the supply settings dashboard](../assets/oroshi-guide/posters/settings-dashboard.en.webp)](../assets/oroshi-guide/videos/settings-dashboard.en.mp4)

- **Where:** Navbar › **Supply settings** (the OROSHI logo in the top left opens it too)
- **Who can use it:** Every signed-in user, but the tabs you see depend on your role (see "Tabs and roles" below and [Roles and permissions](roles.md))
- **Set up first:** Nothing — this is where setup starts. On a fresh system, the [onboarding](onboarding.md) checklist walks you through it.

![How master data connects: company settings, supplier organizations, supply types, buyers, products and shipping feed orders and documents](../assets/oroshi-guide/diagrams/setup-map.en.svg)

## Screen layout

The screen has two parts.

- **Left: the tabs (stacked vertically).** These are the main setting groups. Clicking one replaces only the right-hand side; the page does not reload.
- **Right: the tab content.** Lists and edit forms for the selected tab. The **Home** tab is selected when you open the screen.

### Tabs and roles

| Tab | What it holds | Shown to | Details |
|---|---|---|---|
| **Home** | Company settings, statistics, and small lists such as reception times | Everyone | This page |
| **Supply Organizations & Suppliers** | Supplier organizations (co-ops, companies) and their suppliers | Everyone | [Suppliers](suppliers.md) |
| **Supply Types & Variations** | Kinds of raw material and their variations | Admin and VIP user only | [Supply types](supply-types.md) |
| **Shipping Organizations & Methods** | Carriers and shipping methods | Admin and VIP user only | [Shipping setup](shipping-setup.md) |
| **Buyers** | Your customers | Everyone except Supplier | [Buyers](buyers.md) |
| **Manufacturing Materials** | Shipping containers, packaging, production materials | Everyone except Supplier | [Materials](materials.md) |
| **Products & Product Variations** | Products and their variations | Everyone except Supplier | [Products](products.md) |

> [!NOTE]
> Employees and regular users do not see **Supply Types & Variations** or **Shipping Organizations & Methods**. Users with the Supplier role see only **Home** and **Supply Organizations & Suppliers**.

### Layout shared by most tabs

**Supply Organizations & Suppliers**, **Supply Types & Variations**, **Shipping Organizations & Methods** and **Products & Product Variations** all work the same way:

1. **Left card (the list).** Your saved records. The badge on the right is a count (for example, active suppliers for an organization, or variations for a supply type). The first item is selected when the tab opens.
2. **Right card (the settings).** The edit form for the selected record, plus tabs for the records that belong to it (for example, an organization's suppliers).
3. The **↻** (reload) button at the top right of the list reloads it.
4. Under the list are the **Display All** switch and the **Add** button.

The **Buyers** tab shows the buyer list on the left and the first buyer's edit form on the right. The **Manufacturing Materials** tab has three inner tabs: **Shipping containers**, **Packaging** and **Production materials**.

Hover over the **ⓘ** icon next to a card title to read a short explanation of that setting.

## The Home tab

The Home tab has its own row of tabs at the top:

| Tab | What it holds | Details |
|---|---|---|
| **Home** | Company settings and current statistics | This page |
| **Supply Reception Time** | The times of day when raw material is received | [Suppliers](suppliers.md) |
| **Production Zone** | Where (or on which line) products are made | [Products](products.md) |
| **Order Category** | Color-coded categories for orders | [Order categories](order-categories.md) |
| **Buyer Category** | Groups for buyers | [Buyers](buyers.md) |
| **Payment Receipt Adjustment Type** | Kinds of payment adjustments, such as transfer fees or discounts | [Payments](payments.md) |

> [!NOTE]
> If there are no supplier organizations yet, the **Supply Reception Time** tab shows "No supplier organizations registered yet" and "Please create a supplier organization first." Add a [supplier organization](suppliers.md) first.

### Company Settings

The **Company Settings** card holds your own company's details. They are printed on documents such as payment statements and used in emails.

| Field | What it means | Required | Example |
|---|---|---|---|
| **Company Name** | Your legal company name. Also shown at the top right of every PDF document | No (strongly recommended) | Example Seafood Co., Ltd. |
| **Postal Code** | Entered after the "〒" mark | No | 100-0001 |
| **Company Address** | The full address on one line | No | 1-1 Chiyoda, Chiyoda-ku, Tokyo |
| **Company Phone** | Printed as "TEL" on documents | No | 03-0000-0000 |
| **Company Fax** | Printed as "FAX" on documents | No | 03-0000-0001 |
| **Company Email** | Your company email. Used as CC on payment statement emails (or as the recipient when the organization has no email) and as the sender | No | info@example.com |
| **Website** | Your website | No | www.example.com |
| **Invoice Registration Number** | Your qualified invoice issuer number (T + 13 digits). Printed as "registration number" on documents | No | T1234567890123 |

**How saving works:** There is no Save button. When you change a field and leave it (or press Enter), the whole card is saved automatically. No confirmation appears, so reload the page if you want to check that a value was kept.

**Where these values appear:**

- At the top right of every PDF document (shipping charts, shipping lists, payment statements, supply check sheets and more): **Company Name**
- In the "issuer" block of payment statements and at the top right of buyer shipping slips: name, postal code, address, TEL, FAX, email and registration number (**Website** is not printed)
- In payment statement emails: the company name at the start of the subject, the company details in the body, and the recipient/CC addresses (see [Supplier invoices](supplier-invoices.md))

> [!IMPORTANT]
> Company settings affect every document. We recommend that an administrator owns these values. Anything entered during [onboarding](onboarding.md) appears here too.

### Current Wholesale Statistics

The **Current Wholesale Statistics** card shows counts of your data (read-only).

| Label | What it counts |
|---|---|
| **Organizations** | Active supplier organizations |
| **Suppliers** | Active suppliers |
| **Supply types** | Active supply types |
| **Supply type variations** | Active supply type variations |
| **Shipping organizations** | Active shipping organizations |
| **Shipping methods** | Active shipping methods |
| **Buyers** | Active buyers |
| **Shipping containers** | Active shipping containers |
| **Packaging** | Active packaging |
| **Production materials** | Active production materials |
| **Products** | Active products |
| **Product variations** | Product variations (including inactive ones) |
| **Supply records** | Supply entries with a quantity |
| **Supply days** | Days that have supplies |
| **Order templates** | Order templates |

"Active" means the record's display switch is on (see "Common actions" below).

## Common actions

These work the same way on every master-data screen under Supply settings.

### Add a new record

1. Click **Add** under the list. A pop-up window opens.
2. Fill in the fields. Fields with a **\*** next to the label are required (hovering over the **\*** shows "必要", meaning required).
3. Click the create button (for example **Create Supplier Organization**). When the record saves, the window closes and the list reloads with the new record.
4. If something is missing, the window stays open with a heading such as "1 error(s) prohibited this Supplier Organization from being saved" and a list of problems. Fix them and click the button again.

Close the window with the **×** at the top right or by clicking outside it. Closing it discards what you typed.

### Edit a record (autosave)

The edit form for the selected record has no Save button. Every change is saved automatically.

- While saving, the form background turns yellow. When the save succeeds, it flashes green and returns to normal.
- If the save fails (for example, you emptied a required field), the background stays yellow (warning color). That change was **not** saved — enter a valid value.

> [!TIP]
> Autosave sends the whole form, not just the field you changed. If the background stays yellow, look for an empty required field (marked **\***).

### Turn records on and off (display switch)

Most master records have a "Display …" switch (for example **Display Organization**, **Display Supplier**, **Display Supply Type**) at the bottom right of the edit form. It does not appear in the pop-up for new records — new records start out active.

- Turning the switch off makes the record inactive. It is dimmed in the list, and the list and counts refresh a moment later.
- Inactive records disappear from the choices on supply and order entry screens and from the statistics. Past data is kept.
- Turn on **Display All** under a list to include inactive records. Turn it off to show active records only.
- To use an inactive record again, show it with **Display All**, select it and turn its switch back on.

> [!NOTE]
> Master records generally cannot be deleted, because past supplies and orders point to them. Turn off records you no longer use instead.

### Display order (position)

Some records, such as supply type variations and products, have a **Position (List Order)** that sets their order on entry screens and documents. Depending on the screen you either drag items or type a number. See the individual pages, for example [Supply types](supply-types.md).

### Entering addresses

Supplier organizations, suppliers, shipping organizations and buyers have address blocks. Two empty address blocks are prepared when you create a record.

1. Click the **住所1** / **住所2** (Address 1 / Address 2) button to open or close that block. The button text is always in Japanese.
2. The address whose **Default** switch is on is the main address for that party (hovering shows "Default address is displayed on invoices."). Turning one on turns the others off; if you try to turn them all off, another address is switched on automatically.
3. Fill in the fields:

| Field | What it means | Example |
|---|---|---|
| **Name** | A contact person's name | Taro Yamada |
| **Company Name** | Company name for this address | Example Co., Ltd. |
| **Phone Number** | Phone number | 000-0000-0000 |
| **Country** | The country. Japan (日本) is selected by default | 日本 |
| Prefecture | The prefecture (the label above this list also reads **Country**) | 兵庫県 |
| **Postal Code** | Postal code | 678-0000 |
| **City** | City, ward, town or village | 赤穂市 |
| **Address Line 1** | Street and number (the second box with the same label is for building and room) | 中広1-1 |

All address fields are optional. Country and prefecture names are always shown in Japanese, and the placeholder text inside the boxes is Japanese too.

## Tips and gotchas

- **A tab is missing:** The tabs you see depend on your role (see "Tabs and roles"). Ask an administrator if you need a different role.
- **A new record does not show up in the list:** Click **↻** above the list or reload the page. Inactive records only appear with **Display All** turned on.
- **Changed company settings are not on a document:** Documents use the company settings at the moment they are created. Create the document again.
- **Not sure whether something saved:** Watch the form background (yellow then a flash of green = saved, stays yellow = failed). The Company Settings card does not change color, so reload the page to check.

## Related pages

- [Onboarding](onboarding.md)
- [Suppliers](suppliers.md)
- [Supply types](supply-types.md)
- [Buyers](buyers.md), [Products](products.md), [Shipping setup](shipping-setup.md), [Materials](materials.md)
- [Order categories](order-categories.md)
- [Documents (PDF)](documents.md)
- [Roles and permissions](roles.md)
