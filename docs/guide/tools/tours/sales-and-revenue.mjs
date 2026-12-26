// 単価記載 and 収入・計算: price entry per buyer, then the revenue summary.
import { tokyoDate } from "../lib/dates.mjs";

export default {
  slug: "sales-and-revenue",
  start: () => `/orders/${tokyoDate(2)}`,
  waitFor: "turbo-frame#orders_dashboard .fk-card",
  title: { ja: "単価記載と収入・計算", en: "Pricing and revenue" },
  subtitle: { ja: "卸先ごとに単価を入力し、その日の収入と経費を確認します", en: "Enter unit prices per buyer and review the day's income and expenses" },

  async run(d) {
    const { page } = d;
    const tab = (r) => page.locator(`#dashboardNav a.nav-link[href$="/${r}"]`);

    await d.say({ ja: "「単価記載」タブでは、卸先ごとに注文の商品単価を入力します。", en: "On the Pricing tab you enter unit prices buyer by buyer." },
      { target: tab("sales") });
    await d.click(tab("sales"), { wait: false });
    await page.locator("turbo-frame#buyer_sales_nav").waitFor({ timeout: 15000 });
    await d.settle();
    d.poster();

    const buyers = page.locator("turbo-frame#buyer_sales_nav a.btn");
    await d.say({ ja: "上の卸先ボタンで、卸先を切り替えます。", en: "Switch buyers with the buttons at the top." }, { target: buyers.nth(1) });
    await d.click(buyers.nth(1), { wait: false });
    await d.settle();
    await d.pause(600);

    const price = page.locator("turbo-frame#buyer_order_sales input[name$='[sale_price_per_item]']").first();
    await price.waitFor({ timeout: 15000 });
    await d.say({ ja: "単価を入力して保存ボタンを押すと、その注文の金額が更新されます。", en: "Type a unit price and save to update that order's amount." },
      { target: price });
    const before = await price.inputValue();
    await d.type(price, before && +before > 0 ? String(+before) : "1200");
    await d.press("Tab", { after: 500 });
    await d.click(price.locator("xpath=ancestor::form[1]").locator("button").first(), { wait: false });
    await d.settle();
    await d.pause(800);

    await d.say({ ja: "「収入・計算」タブでは、商品ごとの収入と経費、総合計を確認できます。", en: "The Revenue tab totals income and expenses per product." },
      { target: tab("revenue") });
    await d.click(tab("revenue"), { wait: false });
    await page.locator("#revenue_totals").waitFor({ timeout: 15000 });
    await d.settle();
    await d.pause(700);

    await d.say({ ja: "上部のカードは、収入小計・経費小計・総合計です。", en: "The top card shows income, expenses and the grand total." });
    await d.highlight(page.locator("#revenue_totals"), { hold: 1700, mode: "ring" });

    await d.say({ ja: "商品ごとのカードには、注文ごとの金額が並びます。", en: "Each product card lists its orders and amounts." });
    await d.highlight(page.locator("[id^='revenue_']:not(#revenue_top):not(#revenue_totals):not(#revenue_nav)").first(), { hold: 1500 });
  }
};
