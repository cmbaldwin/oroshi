# Roles and permissions

Every Oroshi account has one of five roles: Admin, VIP user, Employee, Supplier or User. The role decides which navbar items you see and which screens and actions you can use. This page lists what each role can actually do and explains how roles are assigned.

- **Where:** this is a reference page (there is no screen for changing roles).
- **Who can use it:** every role
- **Set up first:** nothing

## Screen layout

### The five roles

| Role | Typical person | Summary |
|---|---|---|
| **Admin** | Owner, system manager | Uses every screen and action. |
| **VIP user** | Manager, lead office staff | Same screens and actions as Admin (see "About the VIP user role"). |
| **Employee** | Office and floor staff | Views the overview, orders, supplies and more. Cannot create, change or delete orders. |
| **Supplier** | A producer who delivers raw supply | Works with their own supplier record and their own supply entries. Cannot see orders. |
| **User** | Someone who has just signed up | Can view part of the master data. No orders, supplies or overview. |

Every account created through sign-up starts as a **User**.

### Permission matrix

Legend: ✅ full use · 👁 view only · 🔒 own data only · — not available (hidden from the menu, or an error if opened)

| Screen or action | Admin | VIP user | Employee | Supplier | User |
|---|---|---|---|---|---|
| [Overview](quick-look.md) | ✅ | ✅ | ✅ | — | — |
| [Supply settings](settings-dashboard.md): **Home** and **Supply Organizations & Suppliers** tabs | ✅ | ✅ | ✅ | ✅ | ✅ |
| Supply settings: **Supply Types & Variations** and **Shipping Organizations & Methods** tabs | ✅ | ✅ | — | — | — |
| Supply settings: **Buyers**, **Manufacturing Materials** and **Products & Product Variations** tabs | ✅ | ✅ | ✅ | — | ✅ |
| [Suppliers](suppliers.md) list | ✅ | ✅ | 👁 | 🔒 | — |
| Adding a supplier | ✅ | ✅ | — | — | — |
| Editing a supplier | ✅ | ✅ | — | 🔒 | — |
| [Supplies](supplies.md) calendar | ✅ | ✅ | 👁 | ✅ | — |
| Entering supply quantities and prices | ✅ | ✅ | — | 🔒 | — |
| Viewing [Orders](orders.md) and [Order search](order-search.md) | ✅ | ✅ | 👁 | — | — |
| [Creating](creating-orders.md), editing and deleting orders; creating orders from [templates](order-templates.md) and deleting templates | ✅ | ✅ | — | — | — |
| Viewing and printing [order sheets](order-sheet-layouts.md) | ✅ | ✅ | 👁 | — | — |
| Editing order sheet layouts and rules; [scanning and confirming](order-sheet-scanning.md) sheets | ✅ | ✅ | — | — | — |
| [Payments](payments.md) (navbar menu) | ✅ | ✅ | — | — | — |
| [Editing your profile](getting-started.md), signing out | ✅ | ✅ | ✅ | ✅ | ✅ |

> [!NOTE]
> Of the "—" screens, **Orders** and **Order search** still appear in the navbar but open an error page. Opening **Overview** directly shows "You do not have access to that page." and returns you to the settings dashboard.

## Role details

### Admin

Uses every screen and action: first-time setup ([Setup wizard](onboarding.md)), master data, orders, supplies, producer invoices and payments.

### About the VIP user role

In the current version of Oroshi, a VIP user has **exactly the same permissions as an Admin**: creating, changing and deleting orders, every settings tab, and the Payments menu. There are no VIP-only features such as "priority orders", "special pricing" or "dedicated support". Use it for the managers you trust with daily operations.

### Employee

- Views **Overview**, **Orders** (all tabs) and **Order search**.
- Cannot create, edit or delete orders, or create orders from templates. Ask an Admin or VIP user.
- Views the **Supplies** calendar and the suppliers list, but cannot save supply quantities.
- Does not see the **Supply Types & Variations** and **Shipping Organizations & Methods** settings tabs.

### Supplier

- An administrator links a Supplier account to one **supplier** (producer) record.
- **Supplies:** opens the calendar; can enter and change quantities only for the linked supplier's supply.
- **Suppliers list:** shows only the linked supplier, whose details the Supplier can edit.
- **Supply settings:** only the **Home** and **Supply Organizations & Suppliers** tabs, showing the Supplier's own organization.
- No orders, overview or payments.

### User

- Views the **Home**, **Supply Organizations & Suppliers**, **Buyers**, **Manufacturing Materials** and **Products & Product Variations** settings tabs.
- No orders, supplies, overview or payments.
- New sign-ups start here. To work in Oroshi, ask an administrator to give you a suitable role.

### Accounts waiting for approval

New accounts start **unapproved**. While a User or Employee account is unapproved, the work screens do not open, and the message "Please wait until this account has been approved." appears.

## How roles are assigned

- Roles and approval are set by your system administrator. Oroshi's screens have no user list, approval or role controls.
- To bring a new person on board:
  1. They [sign up](getting-started.md) and open the link in the confirmation email.
  2. They send their **Username** and **Email** to the administrator.
  3. The administrator approves the account and sets the role (for a Supplier, also links the matching supplier record).
  4. They sign in again.

> [!TIP]
> Match the role to the person's daily work: people who enter orders need VIP user or Admin; people who mostly view and print can be Employees.

## Tips and gotchas

- **A menu item opens an error page:** your role cannot use that screen. Check the matrix above and ask an administrator to change your role if needed.
- **I'm an Employee and can't save an order:** Employees can only view orders. Admins and VIP users create and change them.
- **The demo site describes roles differently:** the role cards on the public demo's role picker may not match this page. This page describes how the app actually behaves.

## Related pages

- [Accounts and screen basics](getting-started.md)
- [Setup wizard](onboarding.md)
- [FAQ](faq.md)
