# Buyers and buyer categories

Use this screen to register and edit buyers (the customers who place orders) and the buyer categories that group them. The costs and commission rate you set on a buyer feed straight into each order's shipping cost and the profit figures on the revenue screen.

[![▶ Video: Registering buyers](../assets/oroshi-guide/posters/buyers.en.webp)](../assets/oroshi-guide/videos/buyers.en.mp4)

- **Where:** Navbar › **Supply settings** › **Buyers** (buyer categories: Navbar › **Supply settings** › **Home** › **Buyer Category**)
- **Who can use it:** Admin, VIP user, Employee (the **Buyers** tab is hidden for Supplier users; see [Roles and permissions](roles.md))
- **Set up first:** [Shipping methods](shipping-setup.md) (so you can assign them to buyers)

## Screen layout

The **Buyers** tab has two panels.

| Area | What it shows |
|---|---|
| Left: **Buyer** list | Each buyer's name with a colored dot, sorted by **Associated System ID**. Hidden buyers appear faded. The ↻ button reloads the list. |
| Bottom left: **Display All** switch | Turn it on to include buyers whose display is switched off. |
| Bottom right: **Add** button | Opens a window for registering a new buyer. |
| Right: edit form | Settings for the buyer selected in the list. The first buyer opens by default. |

Hover over the ⓘ icon at the top right for a short explanation of buyers.

> [!NOTE]
> The edit form **saves automatically**. When you change a field and move on, the form turns yellow while saving and flashes green when the save succeeds. If it stays orange, the save failed (a required field is empty, a value is already used, and so on). Fix the input and try again.

## How to register a buyer

1. Open Navbar › **Supply settings** and click **Buyers** on the left. The buyer list appears.
2. Click **Add** below the list. The "Create New Buyer" window opens.
3. Enter **Name** and **Handle**, and choose a **Buyer Type**.
4. Under **Shipping Methods**, check the shipping methods this buyer uses.
5. Enter **Commission Percentage**, **Handling Cost (per bundle)**, **Daily Cost** and **Optional Cost (per bundle)**. Enter `0` for any cost that does not apply (blank values are rejected).
6. If needed, fill in the addresses (**住所1**, **住所2**) and **Buyer Category**.
7. Click the submit button at the bottom of the window. On success the window closes and the buyer is added to the list. If something is wrong, the window shows a list of errors.

## How to edit or hide a buyer

1. Click a buyer's name in the list. Its edit form opens on the right.
2. Change any field. Changes save automatically.
3. When you stop trading with a buyer, turn off the **Display Buyer** switch at the bottom right of the form. The buyer appears faded and is only listed while **Display All** is on.

> [!IMPORTANT]
> Buyers cannot be deleted, because every order registered to them would be left orphaned. Turn off **Display Buyer** instead.

## Fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Name** | The buyer's full name. Must be unique. | Yes | Toyosu Market |
| **Handle** | A short identifier used for the buyer on the order screens, shipping charts and templates. Must be unique. | Yes | toyosu-market |
| **Buyer Type** | One of **Wholesale Market**, **Retailer**, **Company**, **Individual**, **Other**. Also used when searching orders. | Yes | Wholesale Market |
| **Representative Phone** | Main phone number. Must be unique (may be blank). | | 03-0000-0000 |
| **Fax Number** | Fax number. Must be unique (may be blank). | | 03-0000-0001 |
| **Associated System ID** | The buyer's code in another system. The list is sorted by this value. Must be unique (may be blank). | | 1001 |
| **Color** | Pick from the color chooser. Shown as the colored dot next to the buyer's name in the list, the shipping chart, and the sales and revenue screens. Must be a hex color (e.g. `#ff6b6b`). | Yes | #ff6b6b |
| **Shipping Methods** | Shipping methods used for this buyer (checkboxes, several allowed). Only active methods are listed; hover over one to see "shipping organization - method" and its costs. | | Chilled freight |
| **Commission Percentage** | The commission (%) this buyer deducts from sales. See "How costs are calculated" below. | Yes | 5 |
| Addresses (**住所1**, **住所2**) | See "Addresses" below. | | |
| **Buyer Category** | Categories for this buyer (checkboxes, several allowed). Shown only when at least one category exists. | | Markets |
| **Handling Cost (per bundle)** | Cost in yen for each package (one shipping receptacle) sent to this buyer. | Yes | 150 |
| **Handling Cost Notes** | Notes on the handling cost. | | Admin fee |
| **Daily Cost** | Cost in yen charged once per day on days this buyer has orders, such as fax or average bank-transfer fees. | Yes | 800 |
| **Daily Cost Notes** | Notes on the daily cost. | | Avg. transfer fee |
| **Optional Cost (per bundle)** | A per-package cost (yen) you can choose to add order by order. | Yes | 100 |
| **Optional Cost Notes** | Notes on the optional cost. | | Ice |
| **Broker/Supermarket, etc.** | A switch that marks the buyer type (on by default). | | |
| **Display Buyer** | Turn off to remove the buyer from lists and choices (on for new buyers). | | |

Required fields have a red **\*** next to the label.

### Addresses

You can enter up to two addresses (a new buyer gets two blank slots, **住所1** and **住所2**). Click a slot's button to open or close its fields.

| Field | What it means |
|---|---|
| **Default** | The address switched on is the main address. Turning one on turns the other off. |
| **Name**, **Company Name**, **Phone Number** | Addressee, company and phone. |
| **Country**, **Prefecture** | Country defaults to Japan. Changing the country reloads the prefecture choices. |
| **Postal Code**, **City**, **Address Line 1**, **Address Line 2 (Building/Room)** | The parts of the address. |

## How costs are calculated

Buyer costs are used when an order is saved and on the revenue screen:

| Calculation | Formula |
|---|---|
| Order shipping cost | Receptacle quantity × (**Handling Cost** + optional cost* + the shipping method's per-receptacle cost) + freight quantity × the shipping method's per-freight-unit cost |
| Revenue after commission | Sales (sale price per item × item quantity) × (1 − **Commission Percentage** ÷ 100) |
| Extra costs for the day | Sum of the **Daily Cost** of every buyer with orders that day + sum of the **Daily Cost** of every shipping method used |

\* The optional cost is added only to orders where **Add buyer optional cost** is checked on the order form. An order bundled with another order has a shipping cost of 0.

> [!TIP]
> Enter **Commission Percentage** as a percent (0–100): `5` for a 5% commission, `0` for none. An order with ¥10,000 of sales and a commission of 5 has an income of ¥9,500.

Changing a cost does not recalculate orders that are already saved. The new values are used the next time an order is saved (including quantity updates). See [Sales and revenue](sales-and-revenue.md).

## Buyer categories

Buyer categories group buyers so you can filter orders and separate them for financial and analytics purposes.

1. Open Navbar › **Supply settings** › **Home** and click **Buyer Category** at the top. The category list appears.
2. Click **Add**. The "Create New Buyer Category" window opens.
3. Enter **Category Name**, **Symbol Character** and **Color**, then click the submit button.
4. Saved categories appear in the list as small forms; edit them in place and they save automatically.

| Field | What it means | Required | Example |
|---|---|---|---|
| **Category Name** | The category's name. | Yes | Markets |
| **Symbol Character** | A short symbol for the category. | Yes | M |
| **Color** | The category's color, shown next to its name on the buyer form. | Yes | #1e90ff |

Categories are listed in the order they were created. Assign them to buyers with **Buyer Category** on the buyer's edit form.

Where categories are used:

- The buyer-category filter on the Orders screen and the buyer filter on the shipping tab ([Shipping](shipping.md))
- The **Buyer Category** condition in [Order search](order-search.md)
- The **Buyer Category** condition in [Payments](payments.md)

## Tips and gotchas

- **A buyer is missing from the order form:** check that **Display Buyer** is on.
- **A shipping method is missing from the choices:** the method or its shipping organization is switched off. See [Shipping organizations, methods and receptacles](shipping-setup.md).
- **Checking unpaid orders:** each buyer's unpaid orders appear in Quick Entry on [Payments](payments.md).
- **Cannot save:** Name, Handle, Representative Phone, Fax Number and Associated System ID must not match another buyer's.

## Related pages

- [Shipping organizations, methods and receptacles](shipping-setup.md)
- [Creating orders](creating-orders.md)
- [Sales and revenue](sales-and-revenue.md)
- [Payments](payments.md)
- [Supply settings dashboard](settings-dashboard.md)
