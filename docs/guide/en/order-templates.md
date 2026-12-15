# Order templates

Order templates are patterns for **standing orders** that come in every day or every week. Save the buyer, product variation, shipping receptacle, shipping method, quantities, price and so on once; a template row then appears on the Order Table, and you create that day's order by checking the quantities and clicking one button.

[![▶ Video: Using order templates](../assets/oroshi-guide/posters/order-templates.en.webp)](../assets/oroshi-guide/videos/order-templates.en.mp4)

- **Where:** Navbar › **Orders** › **table icon** at the top right (tooltip "View & Edit Order Templates")
- **Who can use it:** Admin, VIP user and Employee can view templates; only Admin and VIP user can create, edit or delete them or create orders from them ([Roles and permissions](roles.md))
- **Set up first:** everything needed for [Creating and editing orders](creating-orders.md) (buyers, products, shipping setup)

## What a template is

- A template has the same fields as an order form, but it **does not count as an order**. It is not included in the calendar counts, the Order Table's orders, or the production, shipping, unit price and revenue tabs, and it never affects money figures.
- A template is not tied to a date: it appears on **every date's** Order Table.
- An order created from a template is an ordinary order, independent of the template. Changing or deleting the template later does not change orders already created.

## Screen layout (template list tab)

The template list tab is titled **Wholesale Order Template Edit Table**.

| Part | What it means |
|---|---|
| Filter bar | The same filters as the Order Table (order categories, buyer categories, buyers, shipping methods) ([Orders](orders.md)) |
| Product cards | Templates grouped by product. Reordering (drag **⋮⋮**) and clicking the product name work as on the Order Table |
| Gray sub-header | The product variation's **Handle** |
| Template rows | Order category color tabs, buyer color and name, **Item / Box / Freight quantity** (display only), and a red **⊖** button |

With no templates, you see "No orders or order templates registered yet."

## How to create a template

1. On the order dashboard, click the green **+** to open the new-order form.
2. Fill in buyer, shipping method, product, variation, receptacle, quantities, order categories, note and so on, as for a normal order ([Creating and editing orders](creating-orders.md)).
3. Enter **Shipping Date**, **Arrival Date**, **Product Manufacturing Date** and **Product Expiration Date** with the same **gaps** as your real orders (see "What a new order copies" below).
4. At the bottom, switch on **Save this order as an order template?**. A yellow note appears ("For order templates, calculations are displayed in the form but are not executed. …"), and the shipping cost, materials cost and unit price fields are hidden.
5. Click **Create**. The template is saved and appears on the Order Table and the template list.

> [!NOTE]
> The cost fields are hidden when you switch to template, but the unit price you entered is still stored with the template. If you want the template to carry a price, enter **Sale Price Per Item** **before** turning the switch on.

> [!CAUTION]
> If you open an existing order, switch this on and click **Update**, that order itself turns into a template and no longer counts as an order. To keep the order, create the template from a new-order form with the same content instead.

## How to create an order from a template

1. On the order dashboard, pick the shipping date and open the **Order Table** tab.
2. Templates not yet used on that date appear as faded, whitish rows. Click a row to remove the fade (it comes back after 10 seconds if you change nothing).
3. Adjust quantities such as **Box quantity** if needed. The other quantities are recalculated.
4. Click the green **⊕** (tooltip "Create order"). An order is created with the displayed date as its shipping date, and the faded row turns into a normal order row.

A template's row is hidden when an order with the same buyer, product variation, shipping receptacle and order categories already exists on that date, so you don't enter it twice.

### What a new order copies

| Field | Value in the new order |
|---|---|
| Shipping Date | The date shown on the Order Table |
| Item, Receptacle and Freight Quantity | The values shown or entered in the template row |
| Arrival Date | Shipping date + (template's arrival date − template's shipping date) |
| Product Manufacturing Date | Shipping date + (template's manufacturing date − template's shipping date) |
| Product Expiration Date | New manufacturing date + (template's expiration date − template's manufacturing date) |
| Buyer, Shipping Method, Product Variation, Shipping Receptacle | Same as the template |
| Sale Price Per Item, Total Adjustment, Note, Add buyer optional cost | Same as the template |
| Order categories | Same as the template |
| Bundle with Order, shared receptacle cost | Not copied (off) |
| Shipping Cost, Materials Cost | Recalculated for the new quantities |

Example: a template with shipping date Dec 1, arrival Dec 2, manufacturing Dec 1 and expiration Dec 5, used on the Dec 15 Order Table, creates an order arriving Dec 16, manufactured Dec 15, expiring Dec 19.

## How to edit a template

1. On the template list (or a template row on the Order Table), click the buyer name. The template opens in the Order Details panel, with **Save this order as an order template?** switched on.
2. Change the fields and click **Update**.

If you switch on **Copy and Create Template** at the bottom before clicking **Update**, the open template stays as it is and a **new template** is created from the form's values. This is handy for a similar template for another buyer. The switch appears only when you open a template.

> [!WARNING]
> If you open a template, switch **Save this order as an order template?** off and click **Update**, the template is removed and its content becomes a **normal order** on the template's shipping date.

## How to delete a template

1. Open the template list tab.
2. Click the red **⊖** (tooltip "Delete order template") in the template's row.

> [!WARNING]
> You are asked "Delete this order template?" first. Once deleted, the template can't be restored. Orders already created from it are not deleted.

## Tips and gotchas

- **Standing orders**: if the same buyer takes the same product every morning, make one template per product variation, then each day check the quantities on the Order Table and click ⊕. On days off, simply do nothing and no order is created.
- **A template row doesn't appear on the Order Table.** An order with the same buyer, variation, receptacle and order categories already exists that day, or a filter is hiding it.
- **I want to change a template's quantities.** Quantities are display-only on the template list. Click the buyer name and edit in the panel.
- **Employees** can view templates but can't create, edit or delete them, or create orders from them.

## Related pages

- [Orders](orders.md)
- [Creating and editing orders](creating-orders.md)
- [Order categories](order-categories.md)
