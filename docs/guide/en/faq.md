# FAQ

Common questions about signing in, the display, finding data, deleting, and printing PDFs, with what to do. Each answer links to the page with the full steps.

- **Where:** Help Center › Reference › **FAQ**
- **Who can use it:** every role
- **Set up first:** nothing

## Signing in and accounts

### I can't sign in

Check the following:

1. Your **username or email address** and **password** are correct. Username and email ignore upper/lower case; the password does not.
2. You opened the link in the confirmation email sent after sign-up. You cannot sign in until your address is confirmed.
3. If you still can't sign in, reset your password with **パスワードを忘れた場合** (forgot password).

See [Accounts and screen basics](getting-started.md).

### The confirmation email never arrived

Check your spam folder. If it isn't there, resend it with **確認メールが届けなった場合** on the sign-in screen. The link expires (after 3 days with the standard settings); resend it if it has expired.

### After signing in I see "Please wait until this account has been approved." and can't use anything

An administrator has not approved your account yet. Send your **Username** and **Email** to the administrator and ask them to approve it and set your role. Approval and roles cannot be changed on screen ([Roles and permissions](roles.md)).

### Can my account get locked?

No. Wrong passwords never lock an account. If you have forgotten it, reset your password.

### I want to change my username

The profile screen only changes your email and password. Ask an administrator to change your username.

## Display and language

### How do I switch to English, or back to Japanese?

Click 🇬🇧 (English) or 🇯🇵 (Japanese) on the right of the navbar. Your browser remembers the choice; on another browser or device, choose again ([Accounts and screen basics](getting-started.md)).

### Some text is still Japanese in the English interface

Some screens and labels, such as the sign-in screen, are not translated yet and appear in Japanese. The English guide always names the text you actually see.

### A screen in the menu opens an error page

Your role cannot use that screen. For example, **Orders** and **Order search** appear in every role's navbar, but Suppliers and Users cannot open them. Check the matrix in [Roles and permissions](roles.md) and ask an administrator to change your role if needed.

### I saw "You do not have access to that page."

You don't have permission for that page, and you are returned to the settings dashboard. See [Roles and permissions](roles.md).

### **Payments** or **Overview** is missing from my navbar

**Payments** is shown only to Admins and VIP users; **Overview** only to Admins, VIP users and Employees ([Roles and permissions](roles.md)).

### The **Setup** button disappeared from the navbar

Either all 13 setup steps are finished, or someone clicked **Dismiss** on the checklist. A dismissed checklist cannot be brought back on screen ([Setup wizard](onboarding.md)).

### Notifications disappear too quickly

Notifications at the top right close on their own: success (green) after about 3 seconds, errors (red) after about 4 seconds ([Accounts and screen basics](getting-started.md)).

## Finding data

### Where do I register …?

| To register | Open |
|---|---|
| Company information | Navbar › **Supply settings** › **Home** ([Settings dashboard](settings-dashboard.md)) |
| Supplier organizations, suppliers, reception times | **Supply settings** › **Supply Organizations & Suppliers** ([Suppliers](suppliers.md)) |
| Supply types and variations | **Supply settings** › **Supply Types & Variations** ([Supply types](supply-types.md)) |
| Buyers | **Supply settings** › **Buyers** ([Buyers](buyers.md)) |
| Products, product variations, production zones | **Supply settings** › **Products & Product Variations** ([Products](products.md)) |
| Shipping organizations, methods, containers | **Supply settings** › **Shipping Organizations & Methods** and **Manufacturing Materials** ([Shipping setup](shipping-setup.md)) |
| Production materials and packaging | **Supply settings** › **Manufacturing Materials** ([Materials](materials.md)) |
| Raw supply intake | Navbar › **Supplies** ([Supplies](supplies.md)) |
| Orders | Navbar › **Orders** ([Creating orders](creating-orders.md)) |
| Payments | Navbar › **Payments** ([Payments](payments.md)) |

### A buyer or product I registered doesn't appear in the choices

It has probably been set to inactive. Inactive records are kept, not deleted, but they no longer appear in lists and in choices such as the order form. Make them active again on their master data screen ([Buyers](buyers.md), [Products](products.md), [Shipping setup](shipping-setup.md)).

### How do I find past orders?

Search by buyer, period and other criteria in [Order search](order-search.md). To open a specific day, pick the date from the calendar in [Orders](orders.md).

### Overview revenue doesn't match the Orders screen

[Overview](quick-look.md) revenue is a plain sum of sale price × quantity, without shipping, materials, adjustments or commission. See [Sales and revenue](sales-and-revenue.md) for revenue after costs.

## Calendars

### Why are some days shaded on the calendars?

On the [Orders](orders.md) and [Supplies](supplies.md) calendars, these days are shaded:

| Shading | Meaning |
|---|---|
| Light pink with a holiday name | A Japanese national holiday |
| Gray | A closing day of the Tokyo Metropolitan Central Wholesale Market (seafood division) |

Market closing days are imported automatically from the closing-day calendar the Tokyo Metropolitan Central Wholesale Market publishes on its website. If the import fails, market days are simply not shaded (national holidays still are).

### Market holidays are not showing

Oroshi may not have been able to fetch them from the market's website. Fetched data is kept for a while, so try again later.

## Deleting and changing data

### There is no delete button, or I can't delete something

Some kinds of data have no delete action on screen. For example, suppliers, buyers and products cannot be deleted; set the ones you no longer use to inactive instead. This keeps past orders and records intact.

### I can't delete an invoice

Invoices that have been sent cannot be deleted; trying to delete one fails with an error. If something needs correcting, create a new invoice ([Supplier invoices](supplier-invoices.md)).

### I can't change orders with an Employee account

Employees can only view orders. Admins and VIP users create, change and delete them ([Roles and permissions](roles.md)).

## Order sheets

### I can't scan a sheet

Scanning is switched off or no Gemini API key is set. Ask your system administrator. Employees can only view and print ([Scanning and confirming order sheets](order-sheet-scanning.md)).

### Are handwritten sheets sent outside?

Yes. They are sent to Google's Gemini API to be read. See [Scanning and confirming order sheets](order-sheet-scanning.md).

## PDFs and printing

### Can I choose the paper size?

Documents print on A4 or B4. By default, shipping charts and shipping lists are B4 landscape; shipping slips, invoices and supply check sheets are A4 portrait. See [Documents (PDF)](documents.md).

### An invoice PDF asks for a password

The invoice was created with password protection. Enter the password set when it was created; if you don't know it, ask the person who created the invoice ([Supplier invoices](supplier-invoices.md), [Documents (PDF)](documents.md)).

### Printouts come out the wrong size or get cut off

- In the print dialog, choose "Actual size" (or 100% scale) and turn off "Fit to page".
- Load paper of the same size and orientation as the PDF (for example B4 landscape).
- Saving the PDF and printing it from a PDF viewer is more reliable than printing from the browser.

### The company name or address on a document is wrong

Documents print the company information from **Supply settings** › **Home** (company settings). Correct it there, then print the document again ([Settings dashboard](settings-dashboard.md)).

## Related pages

- [Accounts and screen basics](getting-started.md)
- [Roles and permissions](roles.md)
- [Glossary](glossary.md)
- [Documents (PDF)](documents.md)
