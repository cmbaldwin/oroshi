# Reading rules

Record your own nicknames and marks so that [order sheets are read](order-sheet-scanning.md) correctly.

[![▶ Video: Teaching the reader your shorthand](../assets/oroshi-guide/posters/order-sheet-rules.en.webp)](../assets/oroshi-guide/videos/order-sheet-rules.en.mp4)

- **Where:** Navbar › **Order sheets** › **Reading rules**
- **Who can use it:** Admins and VIP users add and edit; employees view ([Roles and permissions](roles.md))
- **Set up first:** Nothing ([Products](products.md) for product mappings, [Buyers](buyers.md) for buyer aliases)

## Screen layout

Rules are shown in three groups.

| Group | Contents |
|---|---|
| **Reading instructions** | Instructions given to the AI when it reads, such as what a mark means |
| **Buyer aliases** | Which buyer a hand-written name means |
| **Product mappings** | Which product variation a section, buyer, mark or pack size means |

Each rule is marked **On** or **Off**. A rule learned from reading is marked **Learned**. If its buyer or product is no longer active, you see "Not used: its target is inactive".

## How to add a rule

1. Click **Add** in the group you want.
2. Fill in the fields and click **Save**.
3. Use **Turn off** to stop using a rule, **Edit** to change it, and **Delete** to remove it.

## How to make rules by chat

1. Under **Make rules by chat**, write what should be remembered in **Message** (for example: "A-ten" means Buyer A.).
2. Click **Send**.
3. Read the proposal and click **Apply** if it is right. Nothing is saved until you do.

Your message and your buyer and product names are sent to Google. Chat is not available without a key. **Clear history** removes the conversation.

## Fields

| Field | What it means |
|---|---|
| **Title** | The rule's name (up to 80 characters) |
| **Instruction** | An explanation or instruction (up to 2000 characters). Required for reading instructions |
| **Aliases** | Names, separated by commas |
| **Section**, **Buyer**, **Written mark**, **Pack size** | Conditions. A product mapping needs at least one |
| **Product variation** | The product used when the conditions match |
| **Priority** | 0–999. Rules with a smaller number win (starts at 100) |
| **Active** | When off, the rule is not used |

## Learning from corrections

When you correct a buyer or a product variation on a sheet and confirm it, the correction can become a rule.

- **Corrected on one sheet** — a question appears under **Learning from corrections**. **Yes, use it** turns the rule on; **No** means it is not used. This question appears only if your system has it switched on.
- **The same correction on two sheets** — the rule turns on by itself.

Both happen only when the rule, tried on past confirmed sheets, spoils no row that was read correctly. If rows read with a learned rule are corrected twice afterwards, the rule turns itself off. You can turn it off by hand at any time.

Cells whose quantity or other figures you corrected are marked for review the next time. Learning never changes orders.

**Delete** removes a **Learned** rule from the list and stops it from being learned again.

## Tips and gotchas

- **A rule is not used** — Check that it is **On** and that its buyer or product is active.
- **When does a rule take effect?** — From the next reading. For a sheet already read, use **Read again**.

## Related pages

- [Scanning and confirming order sheets](order-sheet-scanning.md)
- [Order sheet layouts and printing](order-sheet-layouts.md)
