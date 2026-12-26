# Supplier invoices (payment statements)

Create the PDF payment statements (仕切り書, "supplier invoices") for the raw material you bought from producers in a period, and email them to the supplier organizations. Each organization gets an "organization version" covering the whole organization and a "supplier version" with one statement per supplier, both as password-protected PDFs.

[![▶ Video: Creating and sending supplier invoices](../assets/oroshi-guide/posters/supplier-invoices.en.webp)](../assets/oroshi-guide/videos/supplier-invoices.en.mp4)

- **Where:** Navbar › **Supplies** › select a period › **New supplier invoice** (create) / **Supplier invoices** (list)
- **Who can use it:** Any signed-in user can open it (the screen has no role restriction). Because it involves payments and email, let admins or VIP users handle it ([Roles and permissions](roles.md))
- **Set up first:** quantities in [Supplies](supplies.md) · [supply prices](supply-prices.md) · email and invoice details of [supplier organizations](suppliers.md) · company settings (name, address, email, invoice registration number) in the [settings dashboard](settings-dashboard.md)

> [!NOTE]
> Labels on the invoice card and form follow the app language. This page quotes the Japanese labels, followed by their English meaning (what you see when the app is in English).

## Screen layout

### The invoice panel

Click **New supplier invoice** on the calendar to open the **Supply tool panel**. The period, **Change date** and "Days with supply" at the top work exactly as in [Setting supply prices](supply-prices.md) (including how to choose the period). Below them are two cards.

**仕切りプレビュー (Invoice preview)** — table headings 場所 (location) / フォーマット (format) / テンプレートで作成 (create with template)

| What you see | Meaning |
|---|---|
| 場所 (location) | One row per active supplier organization. Organizations with no supply in the period show 選択した範囲では、この組織からの供給はなかった。 ("no supply from this organization in the selected range"). |
| ⚠ 価格が設定されていない供給があります。 | "Some supplies have no price." Shown for organizations with supplies priced at 0. **一覧を表示** (show list) opens the list as "variation date". |
| フォーマット (format) | **組織版** (organization version: one statement for the whole organization) and **生産者版** (supplier version: one per supplier) |
| テンプレートで作成 | Two buttons per format: the light one previews the **標準版** (Standard) layout, the dark one the **簡易版** (Simple) layout. The PDF opens in a new tab on the paper chosen below (A4/B4). Nothing is saved. |

**Create and Schedule Email for Invoice** (the form)

| Field | Meaning |
|---|---|
| **Organizations** | Supplier organizations to invoice (several allowed) |
| 送信先 (recipients) | The email address of each selected organization (or （メールアドレスなし） "no email address") and 設定された当社Eメール (your company email) |
| **Send Email?** | On: schedule an email. Off: create the PDFs only, no email. |
| **Send At** | Date and time to send (shown while Send Email? is on) |
| **Template** | **Standard** / **Simple** |
| Paper | **A4** / **B4** |
| **作成・送信予約** | "Create and schedule". Creates the invoice. |

### The invoice list

Click **Supplier invoices** on the calendar to see existing invoices as cards, newest first, 10 per page (page links above and below). Each card works like the "card after creating" below.

### The card after creating

| Part | Meaning |
|---|---|
| **仕切り書** (invoice) | The period and a table 場所 / ファイル / パスワード (location / file / password). A spinner shows while the PDFs are being made; file names and passwords appear automatically when they are ready. Click a file name to download it. Click a password to copy it. |
| Form | The same fields as when creating. **更新・送信予約** ("update and schedule") saves again. |
| **メールのプレビュー** (email preview) | Shows the email body and attachment names, one tab per organization. |
| **メールを今すぐ送信** (send email now; **再送** "resend" after sending) | Sends the email without waiting for the scheduled time. |
| **削除** (delete) | Deletes an invoice that has not been sent. |
| …に送信済み ("sent at …") | The time it was sent (after sending) |

## How to create a supplier invoice

1. Click **Supplies** in the navbar and drag across the period on the calendar.
2. Click **New supplier invoice**. The Supply tool panel opens.
3. Check the period at the top. If it's wrong, change the dates and click **Change date**.
4. In the invoice preview, make sure there is no 価格が設定されていない供給があります。 warning. If there is, set prices first in [Setting supply prices](supply-prices.md).
5. If you like, preview the organization and supplier versions with the Standard / Simple buttons.
6. Select the organizations in **Organizations** (click and drag, or hold Shift — Command on Mac — and click). Their email addresses appear under 送信先 on the right.
7. To send email, leave **Send Email?** on and choose **Send At**. The default is next Thursday at 9:00 (today at 9:00 if today is Thursday).
8. Choose the **Template** and paper size.
9. Click **作成・送信予約**. The card turns into the 仕切り書 card and PDF creation starts.
10. When the spinners change into file names and passwords, the invoice is ready.

Creating the invoice locks the selected organizations' supplies for that period on the [supply entry sheet](supplies.md): their quantities and prices can no longer be changed.

> [!NOTE]
> Each organization gets two PDFs: "organization name (start ~ end) - 組織.pdf" (organization version) and "organization name (start ~ end) - 供給者.pdf" (supplier version). Each is protected with an 8-character password, shown in the パスワード column.

## Sending email

- **Scheduled sending:** in production, every 10 minutes the app sends invoices whose Send Email? is on, that are not sent yet and whose Send At time has passed. Mail goes out within 10 minutes of the chosen time.
- **Send now:** click **メールを今すぐ送信** and confirm インボイスのメールを送信しますか？ ("Send the invoice email?") with OK. It sends regardless of the schedule or whether it was already sent, so it also works as **再送** (resend).
- **Recipients:** the organization's email address, with your company email (Company Email in company settings) in CC. If the organization has no email, it goes to your company email only.
- **Subject:** "company name ー region/sea area 支払い明細書（start 〜 end）" (Japanese).
- **Body:** a heading with the organization and period, a short greeting, a table of file and password (file names are download links), and your company details. The PDFs are attached as well.
- After sending, "…に送信済み" appears and the form can no longer be changed.

> [!TIP]
> Before sending, check the body and attachments with **メールのプレビュー**. The look may differ slightly depending on the recipient's browser or email app.

## Correcting an invoice

1. Open the card from **Supplier invoices** (right after creating, you can keep working in the panel).
2. Change the organizations, Send Email?, Send At, Template or paper.
3. Click **更新・送信予約**. The PDFs are rebuilt.

> [!IMPORTANT]
> - Updating rebuilds the PDFs **with new passwords**. Passwords you shared earlier stop working.
> - The Template field shows the saved template. The paper size is saved with the invoice too, and regenerated PDFs keep it.
> - The period can't be changed after creating. To change it, delete the unsent invoice and create a new one.
> - Once sent, the recipients, format, PDFs and related supplies can no longer be changed.

## Deleting an invoice

1. On an unsent invoice's card, click **削除** (delete).
2. Confirm 削除しますか? ("Delete?") with OK. The invoice and its PDFs are deleted and the supplies are unlocked.

> [!CAUTION]
> Sent invoices cannot be deleted. Hovering **削除** shows 削除できません。送信済みのため、受信者がファイルを開けなくなり、取引データが失われます。 ("Can't delete: it was sent, so recipients could no longer open the files and the transaction data would be lost.")

## What the PDF contains

| Part | Standard | Simple |
|---|---|---|
| Payee (支払先) | Organization name, address (the organization's default address), phone and fax | The addressee (the organization's or supplier's "Invoice Name (for invoices)", or else the organization/company name) with the "Honorific Title (for invoices)" (様 if empty), and the registration number (Invoice ID) |
| Issuer (発行元) | Your company details from company settings, and the note ※送付後一定期間内に連絡がない場合確認済とします ("treated as confirmed if we hear nothing within a set period after sending") | Same |
| Body | Daily lines (date, item, quantity, unit, unit price, amount, daily total) with subtotals and totals per variation | A summary table per item and the total payment (tax included) |
| Amounts | Purchase amount, consumption tax, payment amount. Tax is calculated per day and added up | Purchases and consumption tax. Tax is calculated on the period total |

- Consumption tax is calculated at 8% (reduced rate).
- In the supplier version each supplier starts a new section titled "〔number〕 company name".
- The document date is the date of Send At (or the last supply date of the period if there is none).
- Organizations and suppliers with no supply in the period get no pages.
- PDF headings follow the language you are using when the PDF is made.

## Fields

| Field | What it means | Required | Example |
|---|---|---|---|
| Organizations | Supplier organizations to invoice; at least one. With none selected you get an "at least one is required" error. | Yes | 〇〇漁業協同組合 |
| Send Email? | On schedules sending; off makes PDFs only. On by default. | No | On |
| Send At | When to send. Required while Send Email? is on. | If sending | 2026-12-17 09:00 |
| Template | Standard / Simple. Simple by default. | Yes | Simple |
| Paper | A4 / B4. A4 by default. Saved with the invoice. | No | A4 |

## Tips and gotchas

- **Some lines show 0 yen.** The price is missing. Set it in [Setting supply prices](supply-prices.md), then click **更新・送信予約** to rebuild the PDFs.
- **The organization didn't get the email.** Check its Email in [Supplier organizations and suppliers](suppliers.md). Without one, mail goes only to your company email.
- **The light indigo bars on the calendar.** They mark periods that have an invoice. To open one, use **Supplier invoices**.
- **The spinner doesn't go away.** PDFs are made in the background. Wait a moment and open the page again. If it doesn't change, creation failed: click **更新・送信予約** to rebuild. Until the rebuild finishes, the previous files can be downloaded but are not mailed.
- **Progress messages.** The message strip at the top of the screen only shows progress in installations that provide a message feature. In a standard installation, watch the spinners on the card.

## Related pages

- [Recording supplies](supplies.md)
- [Setting supply prices](supply-prices.md)
- [Supplier organizations and suppliers](suppliers.md)
- [Settings dashboard](settings-dashboard.md)
- [Documents (PDF) reference](documents.md)
