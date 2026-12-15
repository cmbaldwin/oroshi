# Products, product variations and production zones

Use this screen to register the products you sell, their product variations (each size, packaging and shipping-receptacle combination), and the production zones that make them. Every order is placed for a product variation, so these settings underpin orders, production, shipping documents and cost calculations.

[![▶ Video: Registering products and variations](../assets/oroshi-guide/posters/products.en.webp)](../assets/oroshi-guide/videos/products.en.mp4)

- **Where:** Navbar › **Supply settings** › **Products & Product Variations** (production zones: Navbar › **Supply settings** › **Home** › **Production Zone**)
- **Who can use it:** Admin, VIP user, Employee (the tab is hidden for Supplier users; see [Roles and permissions](roles.md))
- **Set up first:** [Supply types](supply-types.md), [shipping receptacles](shipping-setup.md), production zones (this page) and, if needed, [materials and packaging](materials.md)

## Screen layout

| Area | What it shows |
|---|---|
| Left: **Products & variations** list | "Product name (units)" and a badge with the number of active variations, in list order (position). Hidden products appear faded. The ↻ button reloads the whole tab. |
| Bottom left: **Display All**, **Add** | Show hidden products too / register a new product. |
| Right: settings panel | Settings for the selected product. The **Products** tab edits the product; the **Product variations** tab edits its variations. |

> [!NOTE]
> All edit forms **save automatically**. The form turns yellow while saving and flashes green on success. If it stays orange, the save failed.

You can also edit products and variations from the [Orders](orders.md) screen: click a product name on a product card, or a variation heading, to open the same edit form in a window.

## How to register a product

1. Open Navbar › **Supply settings** › **Products & Product Variations**.
2. Click **Add** below the list. The "New Product" window opens.
3. Enter **Name** and **Units**, and choose a **Supply Type**.
4. Enter the outside size of one item in **Exterior Height (mm)**, **Exterior Width (mm)** and **Exterior Depth (mm)** (enter a number even if it is approximate).
5. Check any **Materials** that apply.
6. Click the submit button. The window closes and the product is added to the list.

### Product fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Name** | Product name. | Yes | Salmon pack |
| **Units** | The unit you sell and order in. Used for variation quantities and cost display. | Yes | pack |
| **Supply Type** | The supply type (raw material) this product is made from (active ones only). Drives the raw-material calculations for production and which supply type variations a variation can use. | Yes | Salmon |
| **Tax Rate** | The product's tax rate. Not currently used in calculations or documents. | | 0.08 |
| **Position (List Order)** | Display order. Read-only here (see "Changing the order" below). | | 3 |
| **Supply Loss Adjustment (loss of supply to make product)** | Multiplier applied to the raw material needed for production. Default 1.0. Use 1.1 if you need 10% more raw material because of yield loss. | | 1.1 |
| **Exterior Height (mm)**, **Exterior Width (mm)**, **Exterior Depth (mm)** | Outside size of one item, used to estimate how many fit in a shipping receptacle. Must be numbers of 0 or more. | Yes | 50 / 250 / 150 |
| **Materials** | Production materials shared by every variation of this product (checkboxes grouped by category). Hover to see "cost / unit"; images of the checked materials appear below. | | Ice pack |
| **Display Product** | Turn off to remove the product from lists and order choices. | | |

> [!TIP]
> Click the box around the **Materials** heading to flip every material checkbox at once.

### Changing the order

The product order (**Position (List Order)**) is updated on the [Orders](orders.md) screen: drag a product card by the grip (⋮⋮) at its top right. This order is used in the product list and on the order screens.

## How to register a product variation

1. Click a product in the list and open the **Product variations** tab in the settings panel. The variation list and the first variation's edit form appear.
2. Click **Add** below the list. The "New Product Variation" window opens.
3. Under **Product**, choose the product this variation belongs to (it defaults to the first product in the list, not the one you have open, so always check it).
4. Enter or choose **Name**, **Handle**, **Default Shipping Receptacle**, **Primary Content Volume**, **Primary Content Country** and **Primary Content Prefecture**.
5. Check at least one **Production Zones** entry.
6. If needed, set **Packaging**, **Supply Type Variations**, **Default Items Per Shipping Receptacle**, shelf life and an image.
7. Click the submit button. The window closes and the variation list updates.

### Duplicating a variation

Click **Duplicate** at the top right of the edit form to open a "New Product Variation" window pre-filled with the name, volume and other values. Checked **Packaging**, **Production Zones** and **Supply Type Variations** and the image are not copied, so choose them again before you submit.

### Product variation fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Name** | Variation name. | Yes | Salmon fillet 1kg |
| **Handle** | Short identifier, used in headings on the order screens such as "handle (@volume supply-unit/product-unit)". | Yes | salmon-1kg |
| **Product** | The product this variation belongs to (active products). | Yes | Salmon pack |
| **Default Shipping Receptacle** | The receptacle selected first on new orders (active ones). Its image, if any, appears to the left. | Yes | Cold box M |
| **Default Items Per Shipping Receptacle** | How many items fit in one receptacle. If blank (or 0), the estimate from the dimensions is used. | | 20 |
| **Primary Content Country**, **Primary Content Prefecture** | Where the contents come from. Country defaults to Japan. | Yes | Japan / Hokkaido |
| **Primary Content Volume** | Amount of contents per unit, in the supply type's unit. Must be greater than 0. Used to calculate raw material needed for production. | Yes | 1.0 |
| **Default Shelf Life (Manufacturing Date + D)** | Days from manufacture to expiry. At least 1 if entered. | | 7 |
| **Shipping Receptacle Space Adjustment (for automatic calculation of items per receptacle)** | Multiplier applied to the receptacle's interior volume when estimating items per receptacle (default 1.0). Use 0.9 to leave room for ice or padding. | | 0.9 |
| **Packaging** | Packaging for this variation (checkboxes). Only packaging for all products, or for the product chosen in **Product**, is shown. Hover to see "cost円 /unit". | | Tray |
| **Production Zones** | Zones that produce this variation (active ones, at least one). | Yes | Hokkaido Zone A |
| **Supply Type Variations** | Raw-material variations used. Only variations of the product's **Supply Type** are shown. | | Salmon fillet |
| **Image** | A photo of the variation, shown at the top right of the form after saving. | | |
| **Display Product Variation** | Turn off to remove the variation from lists and order choices. | | |

> [!NOTE]
> Products and variations cannot be deleted. Turn their display switch off instead.

## Estimating items per receptacle

When **Default Items Per Shipping Receptacle** is blank, the number per receptacle is estimated as:

Items = receptacle interior height × width × depth × **Shipping Receptacle Space Adjustment** ÷ (product exterior height × width × depth)

The result is rounded down to a multiple of 5; if that gives 0, it becomes 1. Enter receptacle and product dimensions in the same unit (mm).

## Production cost estimate (cost calculator)

Below a variation's edit form is the **Production Cost Estimate** panel, where you can try different receptacles and quantities.

1. Choose a shipping receptacle (shown as "handle 【@cost】"; defaults to the default receptacle).
2. Enter a quantity next to **with** (defaults to the items per receptacle).
3. Click **Calculate**. The total cost in yen and "¥… per unit" appear.
4. Click **Show cost breakdown** to see the formula for the receptacle, packaging and each material.

Formulas:

| Part | Formula |
|---|---|
| Shipping receptacle | Round up (quantity ÷ items per receptacle) × the receptacle's **Cost** |
| Packaging | Sum of the checked **Packaging** costs × quantity |
| Materials (each of the product's **Materials**) | Per **Item**: cost × quantity / per **Shipping Receptacle**: cost × round up (quantity ÷ items per receptacle) / per **Freight Bundle**: cost × bundles (quantity ÷ items per receptacle ÷ the receptacle's **Default Freight Bundle Quantity**, at least 1) / per **Supply Type Unit (e.g., kg)**: cost ÷ primary content volume × quantity |

This estimate is for checking your settings. The actual cost of an order is calculated from that order's receptacle and freight quantities each time the order is saved or its quantity is updated ([Creating orders](creating-orders.md)).

## Production zones

A production zone is a place or line that makes product variations. Every variation needs at least one. The [Production](production.md) screen groups products by zone, and production requests record their zone.

1. Open Navbar › **Supply settings** › **Home** and click **Production Zone** at the top.
2. Click **Add**. The "New Production Zone" window opens.
3. Enter a **Name** and click the submit button.
4. Saved zones appear in the list as small forms; renaming and the **Display Production Zone** switch save automatically.

| Field | What it means | Required | Example |
|---|---|---|---|
| **Name** | Zone name. | Yes | Hokkaido Zone A |
| **Display Production Zone** | Turn off to remove the zone from variation choices. | | |

Production zones cannot be deleted. Turn a zone's display off when you no longer use it.

## Tips and gotchas

- **A variation will not save:** usually no **Production Zones** is checked, **Primary Content Volume** is 0 or less, or the origin is not chosen.
- **A packaging is missing:** it is set for a different product or is switched off. See [Materials and packaging](materials.md).
- **No supply type variations appear:** the product's **Supply Type** has no variations. See [Supply types](supply-types.md).
- **Order amounts did not change after editing costs:** saved orders are not recalculated automatically; saving an order again uses the new values.

## Related pages

- [Materials and packaging](materials.md)
- [Shipping organizations, methods and receptacles](shipping-setup.md)
- [Supply types](supply-types.md)
- [Production](production.md)
- [Creating orders](creating-orders.md)
