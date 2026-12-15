# Supply types and variations

This is where you register the kinds of raw material you buy. A **supply type** (for example "shucked" or "in-shell") sets the unit and whether the material is liquid; under it you create **supply type variations** (finer grades such as large, small or for processing). Variations are assigned to suppliers and become the rows of the supply entry screen, supply check sheets and payment statements.

[![▶ Video: Registering supply types and variations](../assets/oroshi-guide/posters/supply-types.en.webp)](../assets/oroshi-guide/videos/supply-types.en.mp4)

- **Where:** Navbar › **Supply settings** › **Supply Types & Variations**
- **Who can use it:** Admin and VIP user (other roles do not see the tab; see [Roles and permissions](roles.md))
- **Set up first:** Nothing. Afterwards, assign variations to [suppliers](suppliers.md)

## Screen layout

This tab uses the standard [supply settings dashboard](settings-dashboard.md) layout.

- **Left: the supply type list**, in **Position (List Order)** order, shown as "name（unit）". The badge is the number of variations of that type (inactive ones included). Below the list are the **Display All** switch and the **Add** button.
- **Right: settings for the selected type**, with two tabs:
  - **Supply types**: the type's edit form (titled "Edit Supply Type for …")
  - **Supply type variations**: the type's variations (titled "Edit Supply Type Variation for …"), each shown as its own edit form. You can drag them to reorder.

## How to add a supply type

1. Open Navbar › **Supply settings** › **Supply Types & Variations**.
2. Click **Add** under the list. The "Create New Supply Type" window opens.
3. Enter **Supply Type Name**, **Handle** and **Units**. **Position (List Order)** is pre-filled with the next number at the end of the list.
4. Turn on **Liquid** if the material needs temperature, pH and salinity checks (for example, it arrives in water).
5. Click **Create Supply Type**. The window closes and the type is added to the list.

To edit a type, click it in the list and change the fields on the **Supply types** tab. Changes save automatically.

### Supply type fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Supply Type Name (e.g., Shucked Raw Material)** | The type's name. Used in the list, in the total rows on the supply entry screen, and in variation names ("type name (variation name)") | ✓ | Shucked |
| **Handle (e.g., Shucked)** | A short name for the type | ✓ | Shucked |
| **Units (e.g., kg)** | The unit of quantity. Shown in the row labels of the supply entry screen (【kg】), the unit column of payment statements and the check sheet totals. Prices are per this unit | ✓ | kg |
| **Position (List Order)** | Display order (1 comes first). Sets the order of types on the supply entry screen, payment statements and check sheets. When you type a number, the other types are renumbered automatically | ✓ | 1 |
| **Liquid** | When on, the temperature (℃), pH and salinity (%) cells on the supply check sheet are fill-in cells for this material. For suppliers with no liquid supplies that day, those cells are struck through with "/" | | Off |
| **Display Supply Type** | Active/inactive switch (edit form only) | | On |

> [!WARNING]
> Turning **Display Supply Type** off also makes **all of its variations inactive**. Turning the type back on does not reactivate them: open the **Supply type variations** tab, turn on **Display All** and switch the variations you need back on.

## How to add a variation

1. Click a supply type in the list, then click the **Supply type variations** tab on the right.
2. Click **Add**. The "NewSupply Type Variation" window opens.
3. Pick the parent type in **Supply Type**.

   > [!IMPORTANT]
   > **Supply Type** does not default to the type you have open — it shows the first active type. Always check it and pick the right one.

4. Enter **Variation Name**, **Handle** and **Input Count in Supply Form**.
5. Click **Create Supply Type Variation**. The window closes and the list refreshes.
6. Tick the new variation under **Supply Type Variations** on each [supplier](suppliers.md) who delivers it.

### Variation fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Supply Type** | The parent type (active types, shown as "name (unit)") | ✓ | Shucked (kg) |
| **Variation Name** | The variation's full name. Documents show it as "type name (variation name)" — for example the item name on payment statements and the check sheet | ✓ | Large |
| **Handle** | A short name shown as the row label "handle【unit】" on the supply entry screen | | Shucked L |
| **Input Count in Supply Form** | How many input boxes each supplier gets for this variation on the supply entry screen (for example, the number of buckets or baskets). Use 1 if it always comes in one container | ✓ | 3 |
| **Position (List Order)** | Display order (read-only here; change it by dragging) | ✓ | 2 |
| **Display Supply Type Variation** | Active/inactive switch (edit form only) | | On |

> [!TIP]
> If **Handle** is blank, the row label on the supply entry screen shows only the unit (【kg】). Give every variation a short, clear handle so data entry staff know which row is which.

## How to reorder variations (drag and drop)

1. Open the **Supply type variations** tab.
2. Grab a variation card and drag it up or down to where you want it, then release.
3. The new order is saved right away and the **Position (List Order)** boxes update.

This order is used for the rows on the supply entry screen, the checkboxes on supplier forms, and the rows on payment statements and check sheets.

## Where variations appear

| Place | Which variations |
|---|---|
| **Supply Type Variations** checkboxes on [suppliers](suppliers.md) | All active variations, grouped by type |
| The [Supplies](supplies.md) entry screen | Variations ticked for at least one supplier in the organization, ordered by type position then variation position, with a total row per type |
| [Supply check sheets](supply-check-sheets.md) | Variations with a quantity entered that day ("type name (variation name)" and the quantities) |
| [Supplier invoices](supplier-invoices.md) (payment statements) | Variations with quantities in the period, with unit, unit price and amount |

Prices are not stored on supply types or variations. Daily unit prices are set under [Supply prices](supply-prices.md).

## Tips and gotchas

- **Can I delete these?** No. Turn off types and variations you no longer use. Past supply data is kept.
- **I can't find the tab:** **Supply Types & Variations** is only shown to Admins and VIP users.
- **A new variation is missing on the Supplies screen:** Make sure it is ticked under **Supply Type Variations** on a supplier.
- **The background stays yellow:** A required field (**\***) is empty and the change was not saved.

## Related pages

- [Supply settings dashboard](settings-dashboard.md)
- [Suppliers](suppliers.md)
- [Supplies](supplies.md)
- [Supply check sheets](supply-check-sheets.md)
- [Supply prices](supply-prices.md)
- [Supplier invoices](supplier-invoices.md)
