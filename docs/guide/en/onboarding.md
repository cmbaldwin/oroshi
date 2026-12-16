# Setup wizard

The setup wizard (onboarding) walks you through the basic data Oroshi needs, in 13 steps grouped into 4 phases. Once you have registered everything from company information to order categories, you can start entering orders and supplies. If you skip part of it, the **Setup** checklist in the navbar takes you back to where you left off.

[![▶ Video: Working through the setup wizard](../assets/oroshi-guide/posters/onboarding.en.webp)](../assets/oroshi-guide/videos/onboarding.en.mp4)

- **Where:** opens automatically when you sign in before setup is finished. To continue later: Navbar › **Setup** › **Continue setup**
- **Who can use it:** Admin, VIP user (most of the data registered here can only be edited later by these two roles; see [Roles and permissions](roles.md))
- **Set up first:** nothing

## Screen layout

![How the master data connects: company information, reception times, supplier organizations, suppliers and supply types lead to buyers, products, shipping setup and order categories](../assets/oroshi-guide/diagrams/setup-map.en.svg)

The wizard opens on its own screen, without the usual navbar.

| Area | What it shows |
|---|---|
| Top | The OROSHI logo, the current phase name (for example **Foundation**), progress such as **Step 3 / 13**, and a progress bar |
| Middle | The step title and description, the list of records already registered (each with a **Delete** button), and the form for adding a new one |
| Bottom left | **Skip for now** — skips the whole wizard |
| Bottom right | **Back** (previous step; hidden on the first step) and **Next** (saves your entry and moves on) |

### The 4 phases and 13 steps

| Phase | Step | What you register | Details |
|---|---|---|---|
| Foundation | 1. **Company information** | Your company name, address and so on. Printed on invoices and other documents. | [Settings dashboard](settings-dashboard.md) |
| | 2. **Reception times** | When raw supply is received (for example "morning", 6; "afternoon", 16) | [Suppliers](suppliers.md) |
| Supply Chain | 3. **Supplier organizations** | The cooperatives or companies producers belong to | [Suppliers](suppliers.md) |
| | 4. **Suppliers** | The producers or shippers in each organization | [Suppliers](suppliers.md) |
| | 5. **Supply types** | The kinds of raw supply you handle | [Supply types](supply-types.md) |
| | 6. **Supply type variations** | Grades or varieties of each supply type | [Supply types](supply-types.md) |
| Sales | 7. **Buyers** | The customers you sell to | [Buyers](buyers.md) |
| | 8. **Products** | The products you sell | [Products](products.md) |
| | 9. **Product variations** | Differences such as size or origin | [Products](products.md) |
| Shipping | 10. **Shipping organizations** | Carriers or logistics centers | [Shipping setup](shipping-setup.md) |
| | 11. **Shipping methods** | Delivery methods and their costs | [Shipping setup](shipping-setup.md) |
| | 12. **Shipping containers** | Boxes, cases and other containers | [Shipping setup](shipping-setup.md) |
| | 13. **Order categories** | Categories for sorting orders (for example regular, urgent, reserved) | [Order categories](order-categories.md) |

> [!NOTE]
> In Japanese, the wizard uses different names from the rest of the app (for example 仕入先組織 / 供給組織, 材料タイプ / 供給種類, 販売先 / 卸先). They refer to the same things. See the [Glossary](glossary.md).

## How to work through the wizard

1. Read the step description and fill in the form for a new record.
2. Click **Next**. Your entry is saved and the next step opens.
3. If records already exist for the step, you can click **Next** without entering anything.
4. The last step (**Order categories**) shows "Last step! Onboarding finishes once this is done." Click **Next**: "Onboarding complete!" appears and the settings dashboard opens.

> [!IMPORTANT]
> You cannot move past a step until **at least one record exists** for it (for example "At least one product variation is required to continue."). Each **Next** adds one record. To add several, fill in the form, click **Next**, then click **Back** to return to the step and add another — or add the rest later on the master data screens.

### Deleting a registered record

In the list of registered records, click **Delete** next to the record and confirm with **OK**. The record is deleted and you stay on the same step.

> [!WARNING]
> Deleting here cannot be undone. Do not delete records that other data (orders, supplies and so on) already uses.

## Fields

The main fields of each step. The linked pages explain each field in detail.

| Step | Main fields (required in bold) | Notes |
|---|---|---|
| Company information | **Company name**, **Postal code**, **Address**, Phone, Fax, Email, Website, Qualified invoice issuer number | Missing required fields are listed in a red box. |
| Reception times | **Time slot name**, **Hour** (24-hour clock, 0–23) | Example: "afternoon", 16 |
| Supplier organizations | **Organization Name**, Organization Type (Union, Company, Individual, Other), Organization Country and Prefecture, Organization Region/Sea Area, Invoice ID, Fax Number, Free Entry in Supply Checklist, reception times | |
| Suppliers | **Company Name**, Organization, Supplier Number, Representatives, Invoice ID, Supply Type Variations | Supply type variations do not exist yet at this point; set them in a later step. |
| Supply types | **Supply Type Name**, Units (e.g., kg), Handle, Liquid | |
| Supply type variations | **Variation Name**, Supply Type, Input Count in Supply Form, suppliers | |
| Buyers | **Name**, Handle, Buyer Type (Wholesale Market, Retailer, Company, Individual, Other), Handling Cost, Daily Cost, Optional Cost, Commission Percentage, Color | |
| Products | **Name**, Units, Supply Type, exterior dimensions (mm) | |
| Product variations | **Name**, Product, Handle, Primary Content Volume, Default Shipping Receptacle, Primary Content Country and Prefecture, Default Shelf Life (Manufacturing Date + D), Production Zones, Supply Type Variations | See the tip below. |
| Shipping organizations | **Shipping Organization Name**, Handle | |
| Shipping methods | **Shipping Method Name**, Shipping Organization, Handle, Daily Cost, Per Shipping Receptacle Cost, Per Freight Unit Cost, buyers | |
| Shipping containers | **Name**, Handle, Cost, Default Freight Bundle Quantity, interior and exterior dimensions | |
| Order categories | **Category Name**, Color | |

> [!NOTE]
> **Handle** is a short name used where space is tight, such as shipping documents.

> [!TIP]
> **Product variations** need shipping containers and production zones. Shipping containers come later, in step 12, and production zones are not part of the wizard. If either is missing, you can click **Next** without adding a product variation. After the wizard, add them under [Products](products.md) and [Shipping setup](shipping-setup.md).

## Skipping, resuming and the checklist

### How to skip the wizard

1. Click **Skip for now** at the bottom left.
2. Confirm "Skip onboarding? You can resume later from the dashboard." with **OK**.
3. "Onboarding skipped. You can resume at any time." appears and the settings dashboard opens. From then on the wizard no longer opens automatically when you sign in.

### The setup checklist (navbar)

While setup is unfinished, a **Setup** button appears on the right of the navbar.

- The yellow badge shows how many steps are still unfinished.
- Click the button to open the **Setup checklist**, which lists the steps by phase. Finished steps have a green check; unfinished ones an empty circle.
- Click an unfinished step to open it.
- Click **Continue setup** to open the step you last reached.
- Close the checklist with **×** at the top right, or by clicking outside it.

> [!NOTE]
> After you skip the wizard, the checklist marks a step finished when the data **actually exists**. For example, if you register a buyer on the Buyers screen instead of in the wizard, **Buyers** shows as finished.

### Hiding the checklist

Click **Dismiss** at the bottom of the checklist. "Onboarding checklist has been hidden" appears and the **Setup** button disappears from the navbar.

> [!CAUTION]
> There is no way on screen to bring a hidden checklist back. If setup is unfinished, complete the steps you need before dismissing it.

### After setup is complete

Once all 13 steps are done, the **Setup** button disappears and the wizard no longer opens automatically. Add or change master data from then on in the [settings dashboard](settings-dashboard.md) and the master data pages.

## Tips and gotchas

- **Next does nothing:** the step has no records yet, or your entry has an error. With no records, a yellow warning (for example "At least one product variation is required to continue.") appears at the bottom of the step. Fill in the required fields and click **Next** again. On the company information step, missing required fields are listed in a red box.
- **Whose progress is it?** Progress (which step you reached, skipped, dismissed) is stored per user. The data you register is shared by everyone.
- **On the demo site:** demo accounts on oroshi.moab.jp come with demo data and finished setup, so the wizard does not open automatically.

## Related pages

- [Settings dashboard](settings-dashboard.md)
- [Suppliers](suppliers.md)
- [Buyers](buyers.md)
- [Products](products.md)
- [Shipping setup](shipping-setup.md)
- [Glossary](glossary.md)
