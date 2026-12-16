# Materials and packaging

Use this screen to register production materials (ice packs, labels and so on) and the packaging used on each product variation (film, trays and so on). The costs you set here are built into each variation's production cost estimate and into every order's materials cost.

[![▶ Video: Registering materials and packaging](../assets/oroshi-guide/posters/materials.en.webp)](../assets/oroshi-guide/videos/materials.en.mp4)

- **Where:** Navbar › **Supply settings** › **Manufacturing Materials**
- **Who can use it:** Admin, VIP user, Employee (the tab is hidden for Supplier users; see [Roles and permissions](roles.md))
- **Set up first:** [Products](products.md), if you register packaging for a specific product

## Screen layout

The **Manufacturing Materials** tab has three tabs across the top.

| Tab | What it holds |
|---|---|
| **Shipping containers** | Shipping receptacles (boxes). Opens first. For its fields and use, see [Shipping organizations, methods and receptacles](shipping-setup.md). |
| **Packaging** | Packaging attached to product variations. |
| **Production materials** | Material categories and the materials in each category. |

Each tab shows a list on the left (with a **Display All** switch and an **Add** button) and the edit form for the selected item on the right. Clicking a tab reloads its contents. Hover over the ⓘ icon at the top right for an explanation.

> [!NOTE]
> Edit forms **save automatically**. The form turns yellow while saving and flashes green on success. If it stays orange, the save failed.

## Materials versus packaging

| | Production materials | Packaging |
|---|---|---|
| Attached to | A **product** (shared by all its variations) | Each **product variation** |
| Where you assign it | **Materials** on the product's edit form | **Packaging** on the variation's edit form |
| How cost is counted | Per a unit you choose (item, shipping receptacle, freight bundle, supply type unit) | Per product unit |
| Examples | Ice packs, shipping labels, cable ties | Film, trays, an inserted sheet of paper |

## How to register a production material

Every material belongs to a category, so create a category first.

1. Open Navbar › **Supply settings** › **Manufacturing Materials** and click the **Production materials** tab at the top. The **Production material categories** list appears on the left.
2. If there are no categories, click **Add** below the list. In the "New Material Category" window, enter a **Name** and click **保存**.
3. Click a category in the list. Its materials list (headed **製造材料**) appears on the right.
4. Click **Add** below the materials list. The "New Material" window opens.
5. Enter **Name** and **Cost**, choose **Per Unit (calculated by this)** and **Category**, and choose an **Image** if you like.
6. Click **Save**. The window closes and the materials list updates.
7. On the [product](products.md) edit form, check this material under **Materials** for each product that uses it.

Click a material in the list to open its edit form on the right. Above the form is the category panel, where you can also change the category's **Name** and **Display Category**.

### Material fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Name** | Material name, shown as a checkbox on the product form. | Yes | Ice pack |
| **Cost** | Price per unit chosen below (yen, a number). | Yes | 30 |
| **Per Unit (calculated by this)** | How the cost is counted: **Item**, **Shipping Receptacle**, **Freight Bundle** or **Supply Type Unit (e.g., kg)**. | Yes | Shipping Receptacle |
| **Category** | The category the material belongs to. | Yes | Packing supplies |
| **Image** | A photo, shown on the product form when the material is checked. | | |
| **Display Material** | Turn off to remove it from the product form's choices. | | |

### Material category fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Name** | Category name; used as the group heading for materials on the product form. | Yes | Packing supplies |
| **Display Category** | When off, the category appears faded and is listed only while **Display All** is on. | | |

## How to register packaging

1. On the **Manufacturing Materials** tab, click the **Packaging** tab at the top. The packaging list appears, sorted by name.
2. Click **Add**. The "New Packaging" window opens.
3. Enter **Name** and **Cost**, and under **Product** choose the product it is for. For packaging used by all products, leave **全ての商品の材料** (all products) selected.
4. Choose an **Image** if you like and click **Save**.
5. On the [product variation](products.md) edit form, check this packaging under **Packaging**.

| Field | What it means | Required | Example |
|---|---|---|---|
| **Name** | Packaging name. | Yes | Tray (large) |
| **Cost** | Packaging price per product unit (yen, a number). | Yes | 12 |
| **Product** | The product this packaging can be used with. **全ての商品の材料** makes it available to every variation; a specific product shows it only on that product's variations. | | Salmon pack |
| **Image** | A photo, shown on the variation form when the packaging is checked. | | |
| **Display Package** | Turn off to remove it from variation choices. | | |

## How costs are calculated

Material and packaging costs are included in a variation's **Production Cost Estimate** and in the materials cost calculated when an order is saved.

| Type | Calculation |
|---|---|
| Material (per **Item**) | Cost × item quantity |
| Material (per **Shipping Receptacle**) | Cost × round up (item quantity ÷ items per receptacle) |
| Material (per **Freight Bundle**) | Cost × freight quantity (the order's freight quantity; in the estimate, item quantity ÷ items per receptacle ÷ the receptacle's **Default Freight Bundle Quantity**, at least 1) |
| Material (per **Supply Type Unit (e.g., kg)**) | Cost ÷ primary content volume × item quantity |
| Packaging | Sum of the variation's packaging costs × item quantity |

An order's materials cost = receptacle cost × receptacle quantity + all materials + all packaging. For a step-by-step estimate, see "Production cost estimate" in [Products, product variations and production zones](products.md).

## Tips and gotchas

- **A material is missing from the product form:** check that **Display Material** is on.
- **Packaging is missing from the variation form:** it is set for a different product, or **Display Package** is off.
- **Want to delete something:** materials, categories and packaging cannot be deleted. Turn their display switch off.
- **Want to rename a category:** the category panel appears when you select one of its materials. For an empty category, add a material first.
- **Order amounts did not change after editing prices:** saved orders are not recalculated automatically; saving an order again uses the new values.

## Related pages

- [Products, product variations and production zones](products.md)
- [Shipping organizations, methods and receptacles](shipping-setup.md)
- [Creating orders](creating-orders.md)
- [Supply settings dashboard](settings-dashboard.md)
