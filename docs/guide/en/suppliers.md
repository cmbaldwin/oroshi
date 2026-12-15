# Supplier organizations, suppliers and reception times

This is where you register where your raw material comes from: **supplier organizations** (co-ops, companies and so on — the party a payment statement is addressed to), the **suppliers** that belong to them (individual producers), and **supply reception times**, the times of day when you receive material. These records drive the supply entry screen, supply check sheets and supplier payment statements.

[![▶ Video: Registering supplier organizations, suppliers and reception times](../assets/oroshi-guide/posters/suppliers.en.webp)](../assets/oroshi-guide/videos/suppliers.en.mp4)

- **Where:** Navbar › **Supply settings** › **Supply Organizations & Suppliers** (reception times: Navbar › **Supply settings** › **Home** › **Supply Reception Time**)
- **Who can use it:** The tab is shown to every role. Only Admins and VIP users can add suppliers; suppliers can be edited by Admins, VIP users, and a Supplier-role user for the supplier record linked to them ([Roles and permissions](roles.md))
- **Set up first:** To assign raw materials to suppliers, register [supply types and variations](supply-types.md) first

## Screen layout

The **Supply Organizations & Suppliers** tab uses the standard [supply settings dashboard](settings-dashboard.md) layout.

- **Left: the organization list.** Organizations with the most suppliers come first. The badge shows the number of active suppliers. Inactive organizations are dimmed (and only listed when **Display All** is on). Below the list are the **Display All** switch and the **Add** button.
- **Right: settings for the selected organization**, with two tabs:
  - **Supplier organizations**: the organization's edit form (titled "Edit Supplier Organization for …")
  - **Supplier**: the suppliers in that organization, each shown as its own edit form, in supplier-number order.

### How the three records fit together

| Record | Role | Where it is used |
|---|---|---|
| Supplier organization | Groups suppliers; the addressee of payment statements and emails | Supply entry (per organization), the "area" column of supply check sheets, [supplier invoices](supplier-invoices.md) |
| Supplier | An individual producer. Always belongs to exactly one organization | Supply entry (one column per supplier), the "supplier" column of check sheets, per-supplier payment statements |
| Supply reception time | A time slot for receiving material. Can be assigned to many organizations | Supply entry (one button per organization × time), check sheet page headers |

> [!IMPORTANT]
> An organization with no reception time assigned cannot be entered on the [Supplies](supplies.md) screen. After adding an organization, always tick it under **Related Organizations** on a reception time.

## How to add a supplier organization

1. Open Navbar › **Supply settings** › **Supply Organizations & Suppliers**.
2. Click **Add** under the list. The "Create New Supplier Organization" window opens.
3. Fill in the fields marked **\***, such as **Organization Name**, **Organization Type**, **Organization Prefecture**, **Invoice ID** and **Fax Number** (see the table below).
4. Enter addresses if needed (see [Supply settings dashboard](settings-dashboard.md) for how address blocks work).
5. Click **Create Supplier Organization**. The window closes and the new organization appears in the list.
6. [Assign a reception time](#how-to-add-and-assign-supply-reception-times).

To edit an organization, click it in the list and change the fields on the **Supplier organizations** tab on the right. Changes save automatically (a green flash means the save worked).

### Supplier organization fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Organization Name** | The name used inside the app: lists, entry screens and payment statement titles | ✓ | Example Fishery Co-op |
| **Organization Type** | Choose **Union**, **Company**, **Individual** or **Other** | ✓ | Union |
| **Invoice Name (for invoices)** | The addressee name on organization payment statements. If blank, the organization name is used | | Example Fishery Co-op |
| **Honorific Title (for invoices)** | Honorific printed after the addressee name. If blank, Japanese documents print "様"; English documents print nothing | | 御中 |
| **Organization Country** | The country. Japan (日本) is selected | ✓ | 日本 |
| **Organization Prefecture** | The prefecture. Supply check sheets get one page per prefecture | ✓ | 兵庫県 |
| **Organization Region/Sea Area** | A local area or sea-area name. Printed vertically in the "area" column of check sheets and used in the subject and body of payment statement emails | | Sakoshi |
| **Invoice ID** | The organization's qualified invoice registration number. Printed as the registration number on simple-layout payment statements | ✓ | T1234567890123 |
| **Fax Number** | Printed as "FAX" in the payee block of payment statements | ✓ | 0791-00-0000 |
| **Email** | Where payment statement emails are sent. If blank, the email goes to your company email ([company settings](settings-dashboard.md)) instead | | coop@example.jp |
| **Free Entry in Supply Checklist** | When on, this organization and its suppliers are printed on the supply check sheet even on days with no supplies recorded, so staff can fill rows in by hand (normally, suppliers without supplies are greyed out). The organization appears on its prefecture's sheet even on days it has no supplies | | Off |
| Addresses (**住所1** / **住所2**) | The **Default** address supplies the postal code and address in the payee block of payment statements | | |
| **Display Organization** | Active/inactive switch (edit form only) | | On |

> [!WARNING]
> Turning **Display Organization** off also makes **every supplier in that organization inactive**. Turning the organization back on does not reactivate them: open the **Supplier** tab, turn on **Display All**, and switch the suppliers you need back on one by one.

## How to add a supplier

1. Click the organization in the list.
2. Click the **Supplier** tab on the right. Its title is "Edit Supplier for …".
3. Click **Add**. The "NewSupplier" window opens.
4. Pick the organization in the **Organization** list.

   > [!IMPORTANT]
   > **Organization** does not default to the organization you have open — it shows the first active organization. Always check it and pick the right one.

5. Fill in **Company Name**, **Supplier Number**, **Representatives** and **Invoice ID**.
6. Under **Supply Type Variations**, tick the raw materials this supplier delivers.
7. Click **Create Supplier**. The window closes and the list refreshes.

Saved suppliers appear as edit forms on the **Supplier** tab. Changes save automatically.

### Supplier fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Company Name** | The name used to identify the supplier in the app. Also the title of per-supplier payment statements | ✓ | Yamada Suisan |
| **Short Name (for checklist)** | A short name shown in the column headers of the supply entry screen and in the "supplier" column of check sheets. Check sheets fall back to the company name if it is blank | | Yamada |
| **Supplier Number** | The supplier's number within the organization (digits). Entry screens, check sheets and statements are sorted by it. Numbers 1–19 print as circled numbers (① to ⑲) on documents | ✓ | 3 |
| **Organization** | The supplier organization it belongs to (active organizations only) | ✓ | Example Fishery Co-op |
| **Invoice Name (for invoices)** | Addressee name on per-supplier payment statements. If blank, the company name is used | | Taro Yamada |
| **Honorific Title (for invoices)** | Honorific after the name. If blank, Japanese documents print "様" | | 様 |
| **Representatives** | Representative names. **+** adds a box, **−** removes the last box (nothing happens when only one is left) | ✓ | Taro Yamada |
| **Invoice ID** | The supplier's registration number, printed on simple-layout per-supplier statements | ✓ | T9876543210987 |
| **Supply Type Variations** | The raw materials this supplier delivers. Active variations are grouped by supply type. Clicking the **Supply Type Variations** label on the left flips every checkbox | | Shucked (large) |
| Addresses (**住所1** / **住所2**) | The supplier's addresses | | |
| **Display Supplier** | Active/inactive switch (edit form only). The badge in the organization list updates after you switch it | | On |

> [!TIP]
> Adding or removing a representative box with **+** / **−** does not trigger autosave by itself. Type a name in a box to save.

### Suppliers on the supply entry screen

On the [Supplies](supplies.md) entry screen, the organization's **active suppliers** appear as columns in supplier-number order, headed by their number and short name. The rows are the **supply type variations** ticked for any supplier in the organization; a supplier's cells are disabled for variations not ticked for that supplier. If no supplier in the organization has a variation ticked, the screen shows "No supply type variations registered or selected for this organization's suppliers."

## How to add and assign supply reception times

1. Open Navbar › **Supply settings** › **Home** and click the **Supply Reception Time** tab at the top. Existing reception times are listed as edit forms.
2. To create one, click **Add**. The "NewSupply Reception Time" window opens.
3. Enter **Time Qualifier** and **Loading/Weighing Hour**, and under **Related Organizations** tick the organizations that deliver at this time.
4. Click **Create Supply Reception Time**.
5. To add or remove organizations later, change the **Related Organizations** ticks in the list. Changes save automatically.

### Supply reception time fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Time Qualifier (e.g., 'PM' if twice a day)** | The name of the time slot, shown on the supply screen buttons and in check sheet headers | ✓ | AM |
| **Loading/Weighing Hour (e.g., 16 = 4:00 PM)** | The hour of reception (0–23). On the supply screen, each organization's buttons are ordered by this hour | ✓ | 16 |
| **Related Organizations** | The organizations received at this time (inactive organizations are listed too). Clicking the **Related Organizations** label flips every checkbox | | Example Fishery Co-op |

## Tips and gotchas

- **Can I delete these?** No. Organizations and suppliers are turned off with their display switch. Reception times have no switch: when you stop using one, untick all of its **Related Organizations**.
- **An organization is missing on the Supplies screen:** Check that it is active and ticked under **Related Organizations** on a reception time.
- **The form background stays yellow:** A required field (**\***) is empty, so the change was not saved. Enter a value.
- **Employees cannot edit suppliers:** The Employee role can see the supplier list but cannot add or edit suppliers.
- **What prints on payment statements?** Organization statements use the invoice name + honorific, the Invoice ID, the default address and the fax number. Per-supplier statements use the supplier's invoice name + honorific and Invoice ID. See [Supplier invoices](supplier-invoices.md).
- Country and prefecture names are always shown in Japanese.

## Related pages

- [Supply settings dashboard](settings-dashboard.md)
- [Supply types](supply-types.md)
- [Supplies](supplies.md)
- [Supply check sheets](supply-check-sheets.md)
- [Supplier invoices](supplier-invoices.md)
- [Roles and permissions](roles.md)
