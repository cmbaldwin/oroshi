# Shipping organizations, methods and receptacles

Use this screen to register shipping organizations (carriers), the shipping methods they offer (chilled, frozen and so on), and the shipping receptacles (boxes) you pack products in. Shipping-method and receptacle costs feed each order's shipping and materials costs and the daily expense figures on the revenue screen.

[![▶ Video: Setting up shipping](../assets/oroshi-guide/posters/shipping-setup.en.webp)](../assets/oroshi-guide/videos/shipping-setup.en.mp4)

- **Where:** Navbar › **Supply settings** › **Shipping Organizations & Methods** (receptacles: Navbar › **Supply settings** › **Manufacturing Materials** › **Shipping containers**)
- **Who can use it:** Shipping organizations and methods: Admin and VIP user (the **Shipping Organizations & Methods** tab is shown only to these roles). Receptacles: Admin, VIP user, Employee ([Roles and permissions](roles.md))
- **Set up first:** Nothing (you assign shipping methods to buyers on the [Buyers](buyers.md) screen)

## Screen layout

The **Shipping Organizations & Methods** tab has two panels.

| Area | What it shows |
|---|---|
| Left: **Shipping Organization** list | Each organization's name and a badge with its number of active shipping methods. Hidden organizations appear faded. ↻ reloads the list. |
| Bottom: **Display All** (left), **Add** (right) | Show hidden organizations too / register a new organization. |
| Right: settings panel | Settings for the selected organization. The **Shipping organizations** tab edits the organization; the **Shipping methods** tab edits its methods. |

> [!NOTE]
> Edit forms **save automatically**. The form turns yellow while saving and flashes green on success. If it stays orange, the save failed.

## How to register a shipping organization

1. Open Navbar › **Supply settings** › **Shipping Organizations & Methods**.
2. Click **Add** below the list. The "Create New Shipping Organization" window opens.
3. Enter **Shipping Organization Name** and **Handle**, and addresses (**住所1**, **住所2**) if needed.
4. Click the submit button. The window closes and the organization is added to the list.

Afterwards, select the organization and edit it on the **Shipping organizations** tab ("Edit Shipping Organization for …"). When you stop using one, turn off **Display Shipping Organization** (organizations cannot be deleted).

| Field | What it means | Required | Example |
|---|---|---|---|
| **Shipping Organization Name** | The carrier's name. | Yes | Yamato Cool |
| **Handle** | Short identifier. Must be unique. | Yes | yamato-cold |
| Addresses (**住所1**, **住所2**) | Up to two addresses, with the same fields as [buyer](buyers.md) addresses. | | |
| **Display Shipping Organization** | Turn off to remove it from lists and choices (shown only when editing a saved organization). | | |

## How to register a shipping method

1. Select an organization in the list and open the **Shipping methods** tab. The "Edit Shipping Method for …" list appears.
2. Click **Add**. The "New Shipping Method" window opens.
3. Enter **Shipping Method Name** and **Handle**, and choose the **Shipping Organization**.
4. Enter the three costs (enter `0` for any that do not apply).
5. Click the submit button. The window closes and the method is added to the list.
6. On each [buyer](buyers.md)'s edit form, check this method under **Shipping Methods** for the buyers who use it.

Saved methods appear in the list as small forms; edit them in place and they save automatically. Turn on **Display All** to include hidden methods.

| Field | What it means | Required | Example |
|---|---|---|---|
| **Shipping Method Name** | Method name. Must be unique across all shipping methods. | Yes | Chilled freight |
| **Handle** | Short identifier. Must be unique across all shipping methods. | Yes | cold-cargo |
| **Shipping Organization** | The organization offering the method (active ones). Changing it moves the method to that organization. | Yes | Oroshi Express |
| **Daily Cost** | Cost charged once per day on days the method is used (yen, 0 or more). | Yes | 2000 |
| **Per Shipping Receptacle Cost (e.g., per box, per bundle)** | Cost per shipping receptacle, such as per box (yen, 0 or more). | Yes | 400 |
| **Per Freight Unit Cost (e.g., per bundle, per koori)** | Cost per freight bundle (yen, 0 or more). | Yes | 1000 |
| **Display Shipping Method** | Turn off to remove it from buyer and order choices (shown only when editing a saved method). | | |

## How to register a shipping receptacle

1. Open Navbar › **Supply settings** › **Manufacturing Materials**. The **Shipping containers** tab opens first.
2. Click **Add** below the list on the left. The "New Shipping Receptacle" window opens.
3. Enter **Name**, **Handle**, **Cost** and the dimensions.
4. Click the submit button. The window closes and the receptacle is added to the list.

The list (headed **出荷容器**) shows each receptacle's **Handle**, sorted by name. Click one to open its edit form on the right; its image, if any, appears to the left.

| Field | What it means | Required | Example |
|---|---|---|---|
| **Name** | Receptacle name, shown in variation and order choices. | Yes | Cold box M |
| **Handle** | Short identifier, shown in the list, shipping documents and the cost calculator. | Yes | cold-box-m |
| **Default Freight Bundle Quantity** | How many receptacles make up one freight bundle (koori). 1 or more (default 1). | Yes | 20 |
| **Cost** | Price of one receptacle (yen). | Yes | 1200 |
| **Interior Height (mm)**, **Interior Width (mm)**, **Interior Depth (mm)** | Inside dimensions, used to estimate how many items fit. Numbers of 0 or more. | Yes | 300 / 400 / 300 |
| **Exterior Height (mm)**, **Exterior Width (mm)**, **Exterior Depth (mm)** | Outside dimensions. Numbers of 0 or more. | Yes | 350 / 450 / 350 |
| **Image** | A photo of the receptacle, shown next to the default receptacle on the product variation form. | | |
| **Display Shipping Receptacle** | Turn off to remove it from variation and order choices. | | |

> [!TIP]
> Choosing an image saves it automatically. To see the new image, click the receptacle in the list again.

## How costs are calculated

| Cost | Formula | Where it is used |
|---|---|---|
| Order shipping cost | Receptacle quantity × (buyer's **Handling Cost** + optional cost* + **Per Shipping Receptacle Cost**) + freight quantity × **Per Freight Unit Cost** | When an order is saved |
| Receptacle part of an order's materials cost | Receptacle **Cost** × receptacle quantity | When an order is saved |
| Daily expenses | Sum of the **Daily Cost** of shipping methods used that day (+ buyers' daily costs) | [Sales and revenue](sales-and-revenue.md) |

\* The buyer's optional cost is added only when **Add buyer optional cost** is checked on the order. An order bundled with another order has a shipping cost of 0, and checking **Share shipping receptacle cost with bundled order?** also makes its receptacle cost 0.

For the items-per-receptacle estimate and per-freight-bundle materials, see [Products, product variations and production zones](products.md).

## How this connects to shipping

- The [Shipping](shipping.md) screen groups orders by shipping organization and buyer.
- The packing check chart, combined shipping list and per-buyer shipping slips are built from your organizations, methods and receptacles ([Documents](documents.md)).
- The shipping methods offered on an order are the active methods assigned to that buyer ([Creating orders](creating-orders.md)).

## Tips and gotchas

- **Cannot find the tab:** **Shipping Organizations & Methods** is shown only to Admin and VIP users.
- **A method is missing from a buyer's choices:** check that the method is switched on.
- **A shipping method will not save:** its name and handle must be unique, including methods of other organizations.
- **Want to delete something:** organizations, methods and receptacles cannot be deleted. Turn their display switch off.
- **Order amounts did not change after editing costs:** saved orders are not recalculated automatically.

## Related pages

- [Buyers and buyer categories](buyers.md)
- [Products, product variations and production zones](products.md)
- [Materials and packaging](materials.md)
- [Shipping](shipping.md)
- [Documents](documents.md)
