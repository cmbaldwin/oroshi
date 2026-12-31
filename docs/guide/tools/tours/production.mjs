// 製造表: the four production views (製造日表, 出荷日表, 製造依頼, 在庫表).
import { tokyoDate } from "../lib/dates.mjs";

export default {
  slug: "production",
  start: () => `/orders/${tokyoDate(2)}`,
  waitFor: "turbo-frame#orders_dashboard .fk-card",
  title: { ja: "製造表を使う", en: "Working with production sheets" },
  subtitle: { ja: "製造日・出荷日ごとの製造数、製造依頼、在庫を切り替えて確認します", en: "Switch between production by manufacture date, shipping date, requests and stock" },

  async run(d) {
    const { page } = d;
    const main = page.locator('#dashboardNav a.nav-link[href$="/production"]');
    const sub = (key) => page.locator(`#nav-${key}-tab`);

    await d.say({ ja: "注文記載の「製造表」タブを開きます。", en: "Open the Production tab on the Orders dashboard." }, { target: main });
    await d.click(main, { wait: false });
    await sub("manufacture_date_production").waitFor({ timeout: 15000 });
    await d.settle();
    d.poster();

    await d.say({ ja: "製造日表は、製造日ごと・商品変種ごとに必要な製造数を示します。",
                  en: "The manufacture-date view shows how many to make each day, per product variation." });
    await d.highlight(page.locator("#manufacture_date_production table, #manufacture_date_production .fk-card").first(), { hold: 1600 });

    await d.say({ ja: "出荷日表に切り替えると、出荷日を基準に同じ製造数を確認できます。", en: "The shipping-date view shows the same quantities organized by shipping day." },
      { target: sub("shipping_date_production") });
    await d.click(sub("shipping_date_production"), { wait: false });
    await d.settle();
    await page.locator("#shipping_date_production table, #shipping_date_production .fk-card").first().waitFor({ timeout: 15000 });
    await d.pause(900);

    await d.say({ ja: "製造依頼では、不足分の製造を依頼として記録できます。", en: "Production requests let you record the shortfall as a request to make." },
      { target: sub("production_request") });
    await d.click(sub("production_request"), { wait: false });
    await d.settle();
    await page.locator("#production_request input[name$='[request_quantity]']").first().waitFor({ timeout: 20000 });
    await d.pause(1000);

    await d.say({ ja: "在庫表では、製造日ごとの商品在庫を確認します。", en: "The stock view lists product inventory by manufacture date." },
      { target: sub("product_inventory") });
    await d.click(sub("product_inventory"), { wait: false });
    await d.settle();
    await page.locator("#product_inventory table, #product_inventory .fk-card").first().waitFor({ timeout: 15000 });
    await d.pause(1400);
  }
};
