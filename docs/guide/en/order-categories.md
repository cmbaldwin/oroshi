# Order categories

Order categories are color-coded labels for sorting orders by purpose. Categories attached to an order show up as colored dots, and you can use them to filter the order dashboard and to search orders.

- **Where:** Navbar › **Supply settings** › **Home** › the **Order Category** tab at the top
- **Who can use it:** Every role that can open Supply settings ([Roles and permissions](roles.md))
- **Set up first:** Nothing

## Screen layout

The **Order Category** tab has a card titled "Order Category" with an **ⓘ** (explanation) icon and an **Add** button at the top right. Below them, each saved category is listed as its own edit form, in the order they were created. Each form has two fields: **Category Name** and **Color**.

If there are none yet, the card shows "No Order Category registered. Please register Order Category first."

## How to add an order category

1. Open Navbar › **Supply settings** and click the **Order Category** tab at the top of the **Home** tab.
2. Click **Add**. The "NewOrder Category" window opens.
3. Enter a **Category Name**.
4. Click the **Color** box and pick a color in the color picker.
5. Click **Create Order Category**. The window closes and the category is added to the list.

To change an existing category, edit its name or color in the list. Changes save automatically (a green flash means it saved; a background that stays yellow means it did not).

## Fields

| Field | What it means | Required | Example |
|---|---|---|---|
| **Category Name** | The category's name. Used for the checkboxes on the order form, the tooltip on the colored dots, and the filter and search choices | ✓ | Event |
| **Color** | The category's color, shown as a dot in the order template and revenue lists | ✓ | #e4572e |

## Where order categories are used

| Place | How |
|---|---|
| [Creating and editing orders](creating-orders.md) | The order form shows **Order Category** checkboxes (name plus colored dot); you can tick several. The section is hidden when no categories exist |
| [Order templates](order-templates.md) and [Sales and revenue](sales-and-revenue.md) lists | The order's categories are shown as colored dots. Hover over a dot to see the category name |
| Filters on the [order dashboard](orders.md) | **Select Order Categories** shows only orders in the chosen categories. The filter also applies to the PDF and CSV exports |
| [Order search](order-search.md) | You can pick an order category as a search condition |

## Tips and gotchas

- **Can I delete or turn off a category?** There is no delete button or display switch on this screen. Rename a category to reuse it, or leave it as it is.
- **What happens to past orders when I rename a category?** Orders are linked to the category itself, so past orders show the new name and color too.
- **Pick colors that are easy to tell apart:** The dots are small, so avoid similar shades.

## Related pages

- [Supply settings dashboard](settings-dashboard.md)
- [Creating orders](creating-orders.md)
- [Orders dashboard](orders.md)
- [Order search](order-search.md)
- [Sales and revenue](sales-and-revenue.md)
