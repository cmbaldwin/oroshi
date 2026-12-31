# Creating and editing orders

You create, edit and delete single orders in the **Order Details** panel of the order dashboard. As you pick the buyer, shipping method, product variation and shipping receptacle, the related fields appear one after another, and quantities, shipping cost and materials cost are calculated for you. This is also where you bundle orders to the same buyer into one shipment.

[![▶ Video: Creating an order](../assets/oroshi-guide/posters/creating-orders.en.webp)](../assets/oroshi-guide/videos/creating-orders.en.mp4)

- **Where:** Navbar › **Orders** › pick a date › green **+** (new), or click the buyer name in an Order Table row (edit)
- **Who can use it:** Admin and VIP user. Employees can open an order to look at it but can't save or delete ([Roles and permissions](roles.md))
- **Set up first:** [Buyers](buyers.md) (with shipping methods assigned), [Products](products.md) (with product variations), [Shipping setup](shipping-setup.md); optionally [Order categories](order-categories.md)

## Screen layout

The Order Details panel opens in the middle of the screen. Its header reads **Order Details**, and the form below it is titled **New Order** (or **Edit Order** when you open an existing order). From top to bottom the form has these parts:

1. **Status flow**: "**Entry** → Estimate → Confirmed → Shipped". Choose **Estimate**, **Confirmed** or **Shipped** in the **Status** box next to it (a new order starts as **Estimate**).
2. **Basics**: shipping date, arrival date, buyer, shipping method, product, product variation, shipping receptacle
3. **Manufacturing and expiration dates**: appear once you pick a product variation
4. **Quantities**: appear once a shipping receptacle is selected
5. **Costs and price**: shipping cost and materials cost (calculated) and the unit price
6. **Order categories**: shown only if at least one order category exists
7. **Adjustment, note and switches**: total adjustment, note, bundling, optional cost, save as template

A red **\*** after a field name marks a required field (hover to see "必要", required).

Buttons at the bottom of the panel:

| Button | When it appears | What it does |
|---|---|---|
| **Delete** | When you open an existing order | Deletes the order after you confirm |
| **Create** | For a new order | Saves the order |
| **Update** | When you open an existing order | Saves your changes |
| **Close** | Always | Closes without saving (so does the × at the top right, or clicking outside the panel) |

### The full-page entry screen

Click **Enter order** above the order list to open the full-page form (admins and VIP users). The **⤢** button on an order row (**Edit order in full page**) opens it too.

- **Create** or **Update** saves and returns to the order list.
- **Cancel** or **Back to orders** returns without saving.
- The **Copy and Create Template** switch starts from a template.
- There is no **Delete** here; delete from the order panel.

## How to create an order

1. On the order dashboard, pick the shipping date and click the green **+**. The Order Details panel opens. **Shipping Date** is set to the displayed date and **Arrival Date** to the next day.
2. Change **Shipping Date** or **Arrival Date** if needed. Clicking the field opens a date picker.
3. Choose the **Buyer**. The dot on the right takes the buyer's color, and **Shipping Method** lists only the methods assigned to that buyer, with the first one selected.
4. Change the **Shipping Method** if needed.
5. Choose the **Product**. **Product Variation** lists only that product's variations, with the first one selected.
6. Change the **Product Variation** if needed. **Shipping Receptacle** is filled with the variation's **Default Shipping Receptacle**, and below it you see guide values for "Product Variation / Shipping Container" and "Shipping Container / Freight Bundle". The **Product Manufacturing Date** and **Product Expiration Date** fields appear.
7. Check **Product Manufacturing Date** and **Product Expiration Date**.
8. Enter the **Receptacle Quantity** (boxes). With **Link quantity input to default** on, **Item Quantity** and **Freight Quantity** are calculated for you.
9. Check that **Shipping Cost** and **Materials Cost** fill in, then enter the **Sale Price Per Item**. (You can also enter prices later on the [Unit Price Entry](sales-and-revenue.md) tab.)
10. If needed, tick **Order Category** boxes, fill in **Total Adjustment** and **Note**, and set the switches (see below).
11. Click **Create**. The panel closes, the Order Table reloads, and the new order appears.

If something is wrong, the panel stays open and shows "N error(s) prohibited this Order from being saved" with a list of problems above the form. Fix them and click **Create** again.

## Fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Shipping Date** | The day the order ships. The dashboard and calendar group orders by this date. Defaults to the displayed date | Yes | 2026-12-15 |
| **Arrival Date** | The day it reaches the buyer. Defaults to the day after the displayed date | Yes | 2026-12-16 |
| **Buyer** | Who placed the order. Active buyers are listed by **Handle**. Buyers with no shipping method are marked "（発送方法はない）" (no shipping method) and can't be chosen | Yes | Tsukiji A |
| **Shipping Method** | Locked until you choose a buyer. Lists only active methods assigned to that buyer | Yes | Yamato chilled |
| **Product** | Narrows down the variations (the order stores the variation). Products without variations are marked "（商品変種はない）" (no variations) and can't be chosen | Must be chosen | Shucked |
| **Product Variation** | Active variations of the chosen product, shown as "handle (name)" | Yes | 500g (Shucked 500g pack) |
| **Shipping Receptacle** | The box or container. The variation's default receptacle is selected for you; you can change it. Below it you see items per box and boxes per freight bundle | Yes | Large foam box |
| **Link quantity input to default** | On (default): type one quantity and the other two are calculated. Off: type all three freely | — | On |
| **Product Manufacturing Date** | Defaults to the day after the displayed date | Yes | 2026-12-16 |
| **Product Expiration Date** | Defaults to the displayed date + the variation's **Default Shelf Life (Manufacturing Date + D)** (3 days if not set) + 1 day | Yes | 2026-12-20 |
| **Item Quantity** | Number of items (packs, etc.). A whole number above 0 | Yes | 120 |
| **Receptacle Quantity** | Number of boxes. A whole number above 0 | Yes | 6 |
| **Freight Quantity** | Number of freight bundles. A whole number above 0 | Yes | 3 |
| **Shipping Cost** | Calculated, read-only. See the formula below | Auto | 4,200 |
| **Materials Cost** | Calculated, read-only. See the formula below | Auto | 1,850 |
| **Sale Price Per Item** | Selling price per item, in yen. 0 or more | Yes (default 0) | 650 |
| **Order Category** | Tick any number. Shown as color tabs on the Order Table and usable in filters | No | Urgent |
| **Total Adjustment** | Yen subtracted from expenses. 0 or more. Expenses = materials cost + shipping cost − total adjustment | Yes (default 0) | 500 |
| **Note (Adjustment Explanation, etc.)** | Free text, up to 255 characters | No | Discount |
| **Bundle with Order** | Ships this order together with another order for the same buyer and date (see below) | No | Off |
| **Select Bundled Order** | The order to bundle with. Appears when "Bundle with Order" is on | When bundling | — |
| **Share shipping receptacle cost with bundled order?** | On: this order's box cost becomes 0 (it is counted on the other order). Appears when "Bundle with Order" is on | No | Off |
| **Add buyer optional cost** | On: adds the buyer's **Optional Cost (per bundle)** to the shipping cost | No | Off |
| **Save this order as an order template?** | On: saves an order template instead of an order ([Order templates](order-templates.md)) | No | Off |

> [!NOTE]
> You can pick dates in the date picker or type them as "2026-12-15".

## How the automatic calculations work

### Linked quantities

With **Link quantity input to default** on, only **Receptacle Quantity** is editable at first; **Item Quantity** and **Freight Quantity** are gray. Click a gray field to make it the one you type in. When you enter one quantity, the others are calculated:

| You enter | These change automatically |
|---|---|
| Item Quantity | Receptacles = items ÷ items per box (rounded up); Freight = receptacles ÷ boxes per bundle |
| Receptacle Quantity | Items = receptacles × items per box; Freight = receptacles ÷ boxes per bundle (rounded up) |
| Freight Quantity | Items = freight × boxes per bundle × items per box; Receptacles = freight × boxes per bundle |

- **Items per box**: the variation's **Default Items Per Shipping Receptacle** if set. Otherwise it is estimated from the receptacle's inner size and the product's outer size (using **Shipping Receptacle Space Adjustment**, rounded down to a multiple of 5, at least 1).
- **Boxes per bundle**: the receptacle's **Default Freight Bundle Quantity**.

### Shipping cost

Shipping cost = receptacle quantity × (buyer's **Handling Cost (per bundle)** + optional cost\* + shipping method's **Per Shipping Receptacle Cost**) + freight quantity × shipping method's **Per Freight Unit Cost**

\* The buyer's **Optional Cost (per bundle)** is added only when **Add buyer optional cost** is on.
An order with **Bundle with Order** on and a bundled order selected has a shipping cost of 0.

### Materials cost

Materials cost = receptacle cost × receptacle quantity (0 if **Share shipping receptacle cost with bundled order?** is on) + the cost of the materials registered on the product (scaled by the quantities) + the variation's packaging cost × item quantity

> [!IMPORTANT]
> The costs shown in the form are a preview. Every time the order is saved, the system recalculates them with the formulas above and stores the result. If you later change a buyer's, shipping method's or material's costs, existing orders keep their old amounts **until they are saved again**.

### Link to inventory

When you save, the order is linked to the **product inventory** with the same product variation, manufacturing date and expiration date (created if it doesn't exist). Changing the dates moves the link, and inventory left without orders is deleted automatically. See [Production](production.md).

## How to edit an order

1. On the **Order Table** tab, click the buyer name in the order's row. The Order Details panel opens with the order's values.
2. Change the fields. Entry works the same way as for a new order.
3. Click **Update**. The panel closes and the Order Table reloads.

To change only quantities, you can edit them right in the Order Table row without opening the panel ([Orders](orders.md)).

> [!WARNING]
> Changing **Shipping Date** moves the order to another day's dashboard. It disappears from the date you are looking at, so open the new date on the calendar to check it.

> [!CAUTION]
> If you switch on **Save this order as an order template?** on an existing order and save, that order **becomes a template and no longer counts as an order** (it disappears from the Order Table, shipping and sales). To make a template while keeping the order, see [Order templates](order-templates.md).

## How to bundle orders (ship together)

Use this when several orders for the same buyer on the same day go out as one shipment.

1. Open the order to be bundled (for example, an order added later). Make sure its **Buyer** and **Shipping Date** match the other order.
2. Switch on **Bundle with Order**. **Select Bundled Order** and **Share shipping receptacle cost with bundled order?** appear.
3. In **Select Bundled Order**, choose the order to ship with. The list shows that buyer's orders on the same shipping date as "buyer date Order number - variation * quantity [receptacle*boxes]" (the open order itself is left out).
4. If the orders also share boxes, switch on **Share shipping receptacle cost with bundled order?**.
5. Click **Create** or **Update**.

A bundled order's shipping cost becomes 0 (the shipping is counted on the other order). With shared boxes, its receptacle cost becomes 0 too.

## How to delete an order

1. Click the buyer name in the Order Table row to open the Order Details panel.
2. Click **Delete** at the bottom left. You are asked "Delete this order?".
3. Click **OK**. The order is deleted and disappears from the Order Table.

> [!WARNING]
> Deleting can't be undone. The linked product inventory is deleted too if no other order uses it.

If an order template exists with the same buyer, product variation, shipping receptacle and order categories, its faded template row shows up again on that day's Order Table.

## Copying an order

There is no button to copy an order. For orders you enter again and again, create an [order template](order-templates.md) and create orders from its row on the Order Table.

## Tips and gotchas

- **New or editing?** When the title reads **Edit Order** and the bottom button reads **Update**, you are editing an existing order.
- **I can't choose a shipping method.** Choose the buyer first. If the buyer has no shipping methods, assign some in [Buyers](buyers.md).
- **I can't choose a variation or receptacle.** Choose the product first. Inactive (hidden) variations and receptacles are not listed.
- **I want a quantity of 0.** Quantities must be above 0. Delete the order if it isn't needed.
- **I want to change the status (Estimate, Confirmed, Shipped).** Open the order, choose it in **Status** at the top, and click **Update**.
- **Common errors**: "… can't be blank" (a required field is empty), "… must be greater than 0" (quantity of 0 or less), "… must be greater than or equal to 0" (negative price or adjustment), "… is too long" (note over 255 characters).

## Related pages

- [Orders](orders.md)
- [Order templates](order-templates.md)
- [Buyers](buyers.md), [Products](products.md), [Shipping setup](shipping-setup.md), [Materials](materials.md)
- [Production](production.md), [Sales and revenue](sales-and-revenue.md)
