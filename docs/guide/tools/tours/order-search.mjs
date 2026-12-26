// 注文明細: search form → filter → results grouped by buyer.
import { tokyoDate } from "../lib/dates.mjs";

export default {
  slug: "order-search",
  start: "/orders/search",
  waitFor: "form#oroshi\\/order_search",
  title: { ja: "注文を検索する", en: "Searching orders" },
  subtitle: { ja: "期間や卸先・商品で絞り込み、注文の明細を確認します", en: "Filter by period, buyer or product and review the matching orders" },

  async run(d) {
    const { page } = d;
    const form = page.locator("form[id='oroshi/order_search']");

    await d.say({ ja: "注文明細では、条件を組み合わせて注文を検索できます。", en: "Order search lets you combine conditions to find orders." });
    await d.highlight(form, { hold: 1300 });
    d.poster();

    const from = page.locator("#q_shipping_date_gteq");
    const to = page.locator("#q_shipping_date_lteq");
    await d.say({ ja: "まず出荷日の期間を指定します。", en: "Start with a shipping date range." }, { target: from });
    await d.type(from, tokyoDate(-30));
    await page.keyboard.press("Escape");
    await d.type(to, tokyoDate(0));
    await page.keyboard.press("Escape");
    await d.pause(300);

    const buyer = page.locator("#q_buyer_id_in");
    await d.say({ ja: "卸先や商品などを選んで絞り込みます。", en: "Narrow it down by buyer, product and more." }, { target: buyer });
    await buyer.locator("option").nth(1).scrollIntoViewIfNeeded();
    await d.click(buyer.locator("option").nth(1), { wait: false });
    await d.pause(500);

    const submit = form.locator("input[name=commit]");
    await d.say({ ja: "「検索」をクリックします。", en: "Click Search." }, { target: submit });
    await d.click(submit, { wait: false });
    await d.settle();
        await d.pause(600);
    await d.pause(600);

    await d.say({ ja: "結果は卸先ごとにまとまり、数量・単価などが一覧できます。", en: "Results are grouped by buyer with quantities and prices." });
    await d.scrollTo(page.locator("turbo-frame#app .fk-card-body > .fk-card").first(), { block: "start" });
    await d.highlight(page.locator("turbo-frame#app .fk-card-body > .fk-card").first(), { hold: 1800 });
  }
};
