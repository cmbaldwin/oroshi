// 出荷表: shipping organizations with buyers × products and the print/CSV buttons.
import { tokyoDate } from "../lib/dates.mjs";

export default {
  slug: "shipping",
  start: () => `/orders/${tokyoDate(2)}`,
  waitFor: "turbo-frame#orders_dashboard .fk-card",
  title: { ja: "出荷表を使う", en: "Using the shipping sheet" },
  subtitle: { ja: "出荷組織ごとに卸先と商品の数量を確認し、出荷書類を出力します", en: "Check quantities per shipping organization and print the shipping documents" },

  async run(d) {
    const { page } = d;
    const tab = page.locator('#dashboardNav a.nav-link[href$="/shipping"]');

    await d.say({ ja: "注文記載の「出荷表」タブを開きます。", en: "Open the Shipping tab on the Orders dashboard." }, { target: tab });
    await d.click(tab, { wait: false });
    await page.locator("turbo-frame#orders_dashboard table").first().waitFor({ timeout: 15000 });
    await d.settle();
    d.poster();

    const tables = page.locator("turbo-frame#orders_dashboard table");
    await d.say({ ja: "出荷組織ごとに、卸先と商品の数量が表になっています。", en: "Each shipping organization has a table of buyers by product." });
    await d.highlight(tables.first(), { hold: 1600 });

    await d.say({ ja: "各行の最下段と右端の「合計」で、商品ごと・卸先ごとの合計を確認できます。",
                  en: "The Total row and column give per-product and per-buyer totals." });
    await d.highlight(tables.nth(1), { hold: 1600, mode: "ring" });

    const buttons = page.locator("turbo-frame#orders_dashboard .btn-group, turbo-frame#orders_dashboard .btn-outline-primary").first();
    await d.say({ ja: "「荷物確認」「出荷明細」「卸先別」で書類を PDF 出力でき、CSV も使えます。用紙は A4・B4 から選べます。",
                  en: "Print the freight check, shipping list or per-buyer slips as PDF, or export CSV. Paper can be A4 or B4." },
      { target: page.locator("#paper").first() });
    await d.highlight(page.locator("#paper").first().locator("xpath=ancestor::*[contains(@class,'card-header')][1]"), { hold: 1800, mode: "ring" });

    await d.say({ ja: "「注文なし卸先を表示」を切り替えると、注文のない卸先も表に出せます。",
                  en: "Switch the empty-buyers option to include buyers without orders." });
    await d.hover(page.locator("#print_empty_buyers").first(), { hold: 1200 });
  }
};
