// 供給量: orders dashboard → 供給量 tab → required supply per supply variation and product-variation stock.
import { tokyoDate } from "../lib/dates.mjs";

export default {
  slug: "supply-usage",
  start: () => `/orders/${tokyoDate(2)}`,
  waitFor: "turbo-frame#orders_dashboard .fk-card",
  title: { ja: "供給量を確認する", en: "Checking supply usage" },
  subtitle: { ja: "その日の注文に必要な原料の量と、商品の在庫を確認します", en: "See how much raw material the day's orders need, and your product stock" },

  async run(d) {
    const { page } = d;
    const tab = page.locator('#dashboardNav a.nav-link[href$="/supply_usage"]');

    await d.say({ ja: "注文記載の「供給量」タブを開きます。", en: "Open the Supply tab on the Orders dashboard." }, { target: tab });
    await d.click(tab, { wait: false });
    await page.locator("turbo-frame#supply_volumes").waitFor({ timeout: 15000 });
    await d.settle();
    d.poster();

    await d.say({ ja: "左側の「供給変種量」は、注文を満たすのに必要な原料の量です。供給者の組織ごとに集計されます。",
                  en: "Supply variation volumes on the left show how much raw material the orders need, by supplier organization." });
    await d.highlight(page.locator("turbo-frame#supply_volumes"), { hold: 1800 });

    await d.say({ ja: "右側の「商品変種在庫」では、注文数と在庫数、合計数を比べられます。赤い数字は不足です。",
                  en: "Product variation stock on the right compares ordered and in-stock quantities. Red numbers are shortfalls." });
    await d.highlight(page.locator("turbo-frame#product_inventories"), { hold: 1800 });

    await d.say({ ja: "用紙を選んで「供給量」ボタンを押すと PDF、CSV ボタンで CSV を出力できます。",
                  en: "Choose a paper size and click the Supply button for a PDF, or CSV for a spreadsheet." },
      { target: page.locator("#paper") });
    await d.highlight(page.locator("#paper").locator("xpath=ancestor::div[contains(@class,'card-header') or contains(@class,'d-flex')][1]"), { hold: 1500, mode: "ring" });
  }
};
