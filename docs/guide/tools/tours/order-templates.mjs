// 注文テンプレート: template rows on the order sheet → template list tab → create an order from a template.
import { tokyoDate } from "../lib/dates.mjs";

const DATE = (offset) => tokyoDate(offset);

export default {
  slug: "order-templates",
  start: () => `/orders/${DATE(4)}`,
  waitFor: "turbo-frame#orders_dashboard .fk-card",
  title: { ja: "注文テンプレートを使う", en: "Using order templates" },
  subtitle: { ja: "定期的な注文をひな型にして、ボタン1つで注文を作成します", en: "Turn recurring orders into templates and create an order with one click" },

  async run(d) {
    const { page } = d;
    const tab = (route) => page.locator(`#dashboardNav a.nav-link[href$="/${route}"]`);
    const rows = page.locator('turbo-frame[id^="order_template_"]');

    // Prefer a day whose sheet still shows an unused template row
    for (const off of [4, 5, 6, 7, 3]) {
      if (await rows.count()) break;
      await d.goto(`/orders/${DATE(off)}`, { waitFor: "turbo-frame#orders_dashboard .fk-card" });
    }

    await d.say({ ja: "注文表には、まだその日に使っていないテンプレートの行も薄く表示されます。",
                  en: "The order sheet also lists templates that have not been used for this day yet, shown faded." });
    const first = rows.first();
    await d.highlight(first, { hold: 1600, mode: "ring" });
    d.poster();

    await d.say({ ja: "右上の表アイコンで、テンプレート一覧を開きます。", en: "Open the template list with the table icon at the top right." },
      { target: tab("templates") });
    await d.click(tab("templates"), { wait: false });
    await page.locator("turbo-frame#orders_dashboard").getByText(/テンプレート編集表|template/i).first().waitFor({ timeout: 15000 });
    await d.settle();

    await d.say({ ja: "テンプレートは商品ごとにまとまり、卸先と数量が一覧できます。赤い ⊖ で削除できます。",
                  en: "Templates are grouped by product with buyer and quantities. The red ⊖ deletes one." });
    await d.highlight(page.locator('turbo-frame[id^="order_template_"]').first(), { hold: 1500, mode: "ring" });

    await d.click(tab("orders"), { wait: false });
    await rows.first().waitFor({ timeout: 15000 });
    await d.settle();

    await d.say({ ja: "注文表でテンプレートの行をクリックすると覆いが消えます。数量を確かめましょう。",
                  en: "Click a template row on the order sheet to remove its cover, then check the quantity." }, { target: first });
    await d.click(first.locator(".active-order-overlay"), { wait: false });
    await d.pause(400);

    const create = first.locator("button.btn-success");
    await d.say({ ja: "緑の ⊕ をクリックすると、その日の注文が作成されます。", en: "Click the green ⊕ to create that day's order from the template." },
      { target: create });
    await d.click(create, { wait: false });
    await d.settle();
    await d.pause(1000);

    await d.say({ ja: "テンプレートから作った注文が、通常の注文として注文表に追加されました。",
                  en: "The order created from the template now appears on the sheet as a regular order." });
    await d.highlight(page.locator("turbo-frame#orders_dashboard"), { hold: 1500 });
  }
};
