// 注文記載: the day's order sheet → calendar → view tabs → templates / new-order buttons.
import { tokyoDate } from "../lib/dates.mjs";

const DATE = () => tokyoDate(2);

export default {
  slug: "orders",
  start: () => `/orders/${DATE()}`,
  waitFor: "turbo-frame#orders_dashboard .fk-card",
  title: { ja: "注文記載の使いかた", en: "Using the Orders dashboard" },
  subtitle: { ja: "出荷日ごとの注文を確認し、タブで製造・出荷・売上へ切り替えます", en: "Review each shipping day's orders and switch to production, shipping and sales" },

  async run(d) {
    const { page } = d;
    const nav = page.locator("#dashboardNav");
    const tab = (route) => nav.locator(`a.nav-link[href$="/${route}"]`);

    await d.say({ ja: "注文記載には、選んだ出荷日の注文が商品ごとのカードで並びます。",
                  en: "The Orders dashboard lists the selected shipping day's orders as product cards." });
    d.poster();
    await d.highlight(page.locator("turbo-frame#orders_dashboard .fk-card").first(), { hold: 1500 });

    const cal = nav.locator('a[href*="/orders/calendar"]').first();
    await d.say({ ja: "左端のカレンダーボタンで、別の出荷日に移動できます。", en: "The calendar button on the left jumps to another shipping day." }, { target: cal });
    await d.click(cal, { wait: false });
    const dialog = page.locator("dialog[open], .modal.show").first();
    await dialog.waitFor({ timeout: 15000 });
    await d.settle();
    await d.highlight(dialog, { hold: 1600, mode: "ring" });
    await d.press("Escape", { after: 800 });

    await d.say({ ja: "中央のタブで、同じ日付のまま表示を切り替えます。", en: "The tabs in the middle switch views while keeping the same date." }, { target: nav });
    await d.highlight(nav, { hold: 1300, mode: "ring" });

    await d.click(tab("production"), { wait: false });
    await d.settle();
    await d.say({ ja: "製造表では、製造数や在庫を確認できます。", en: "Production shows what to make and what is in stock." });
    await d.pause(700);

    await d.click(tab("shipping"), { wait: false });
    await d.settle();
    await d.say({ ja: "出荷表では、出荷組織・卸先ごとの出荷内容と書類を確認します。", en: "Shipping groups the day by carrier and buyer and prints the documents." });
    await d.pause(700);

    await d.click(tab("orders"), { wait: false });
    await page.locator("turbo-frame#orders_dashboard .fk-card").first().waitFor({ timeout: 15000 });
    await d.settle();

    const add = nav.locator('a[href*="/new"]').last();
    await d.say({ ja: "右端の「＋」で新しい注文を、表アイコンで注文テンプレートを開きます。",
                  en: "The + button adds an order; the table icon opens order templates." }, { target: add });
    await d.highlight(add,{ hold: 1600, mode: "ring" });
  }
};
