// 入金: quick entry → choose a buyer → amounts → register; then the other tabs.
import { tokyoDate } from "../lib/dates.mjs";

export default {
  slug: "payments",
  start: "/payment_receipts",
  waitFor: "turbo-frame#payment_receipt_buyer_list",
  title: { ja: "入金を記録する", en: "Recording a payment" },
  subtitle: { ja: "卸先を選び、入金日と金額を入力して登録します", en: "Pick a buyer, enter the deposit date and amounts, and register" },

  async run(d) {
    const { page } = d;
    const pills = page.locator("ul#pills-tab a");
    const buyers = page.locator("turbo-frame#payment_receipt_buyer_list a.fk-row-card");

    await d.say({ ja: "入金画面の「クイック入力」では、卸先ごとの未入金の注文をまとめて消し込めます。",
                  en: "On Quick entry, you settle a buyer's outstanding orders in one go." });
    await d.highlight(page.locator("turbo-frame#payment_receipt_buyer_list"), { hold: 1400 });
    d.poster();

    await d.say({ ja: "左のリストから卸先を選びます。数字は未入金の注文数です。", en: "Pick a buyer on the left. The badge is its number of outstanding orders." },
      { target: buyers.nth(1) });
    await d.click(buyers.nth(1), { wait: false });
    await page.locator("#payment_receipt_deposit_total").waitFor({ timeout: 15000 });
    await d.settle();

    const deadline = page.locator("#payment_receipt_deadline_date");
    await d.say({ ja: "締日を入力すると、その日までの未入金の注文がまとめて選ばれます。",
                  en: "Enter a deadline date and every unpaid order up to that day is selected." }, { target: deadline });
    await d.type(deadline, tokyoDate(-1));
    await page.keyboard.press("Enter");
    await page.keyboard.press("Escape");
    await page.locator("#payment_receipt_order_ids").evaluate((el) => el.blur());
    await d.pause(900);
    await d.highlight(page.locator("#payment_receipt_order_ids"), { hold: 1200, mode: "ring" });

    const total = page.locator("#payment_receipt_total");
    const deposit = page.locator("#payment_receipt_deposit_total");
    await d.say({ ja: "総合金額を入力します。入金金額は、手数料などの調整を引いて自動で計算されます。",
                  en: "Enter the total. The deposit amount is calculated after adjustments such as fees." }, { target: total });
    await d.type(total, "120000");
    await d.press("Tab", { after: 600 });
    await d.highlight(deposit, { hold: 1200, mode: "ring" });

    const submit = page.locator("turbo-frame#buyer_payment_entry input[name=commit]").first();
    await d.say({ ja: "「登録する」をクリックすると入金が記録されます。", en: "Click Register to record the payment." }, { target: submit });
    await d.click(submit, { wait: false });
    await d.settle();
    await d.pause(1200);

    await d.say({ ja: "「入金記載検索・明細出力」タブでは、記録済みの入金を検索できます。", en: "The search tab finds recorded payments and exports statements." },
      { target: pills.nth(2) });
    await d.click(pills.nth(2), { wait: false });
    await d.settle();
    await d.pause(1500);
  }
};
