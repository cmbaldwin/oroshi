// 注文の作成: orders dashboard for a date → 新規注文 → fill the form → 作成 → the card appears.
import { tokyoDate } from "../lib/dates.mjs";

const DATE = () => tokyoDate(2); // a near-future shipping day with a few orders already

export default {
  slug: "creating-orders",
  start: () => `/orders/${DATE()}`,
  waitFor: "turbo-frame#orders_dashboard .fk-card",
  title: { ja: "注文を作成する", en: "Creating an order" },
  subtitle: { ja: "注文記載から新規注文を入力し、注文表に追加します", en: "Enter a new order from the Orders dashboard and add it to the day's sheet" },

  async run(d) {
    const { page } = d;
    const dialog = page.locator("dialog[open]");
    const field = (name) => dialog.locator(`[name$="[${name}]"]`).first();

    await d.say({ ja: "注文記載には、選んだ出荷日の注文が商品ごとに並びます。",
                  en: "The Orders dashboard lists the selected shipping day's orders by product." });
    await d.highlight(page.locator("turbo-frame#orders_dashboard"), { hold: 1200 });

    const add = page.locator(`a[href*="/orders/${DATE()}/new"]`).first();
    await d.say({ ja: "右上の「＋」ボタンで新規注文フォームを開きます。", en: "Click the + button at the top right to open a new order." },
      { target: add });
    await d.click(add, { wait: false });
    await field("buyer_id").waitFor({ state: "visible", timeout: 15000 });
    await d.settle();

    await d.say({ ja: "出荷日・到着日は自動で入ります。まず卸先を選びます。",
                  en: "Shipping and arrival dates are filled in for you. First choose the buyer." }, { position: "top" });
    await d.select(field("buyer_id"), /札幌|sapporo/);

    await d.say({ ja: "商品を選ぶと、商品変種と発送容器の候補が絞り込まれます。",
                  en: "Choosing a product narrows the variation and container choices." }, { position: "top" });
    await d.select(dialog.locator("select#product"), /マグロ/);
    // Engine bug: the variation is not auto-selected on product change, so pick it
    await d.select(field("product_variation_id"), /200g/);
    await d.pause(500);
    d.poster();

    const boxes = field("receptacle_quantity");
    await boxes.waitFor({ state: "visible" });
    await d.say({ ja: "容器数を入力すると、商品数量と荷物数が自動計算されます。",
                  en: "Enter the number of containers; item and freight counts are calculated for you." }, { position: "top" });
    await d.type(boxes, "6");
    await d.press("Tab", { after: 1000 });
    // While quantity linking is broken (engine: order_form_controller.js looks up
    // #oroshi_order_* ids, the form renders #order_*), type the other counts directly.
    if (+(await field("item_quantity").inputValue()) === 0) {
      await d.say({ ja: "商品数量と荷物数も入力します。", en: "Enter the item and freight counts too." }, { position: "top", hold: 1200 });
      await d.type(field("item_quantity"), "60");
      await d.press("Tab", { after: 500 });
      await d.type(field("freight_quantity"), "1");
      await d.press("Tab", { after: 800 });
    }

    await d.say({ ja: "商品単価を入力し、注文カテゴリーを選びます。", en: "Enter the unit price and pick an order category." },
      { position: "top" });
    await d.type(field("sale_price_per_item"), "980");
    await d.click(dialog.locator('input[type="checkbox"][name$="[order_category_ids][]"]').first(), { wait: false });

    const create = dialog.locator('input[type="submit"]').first();
    await d.say({ ja: "「作成」をクリックすると保存されます。", en: "Click Create to save it." }, { target: create });
    await d.click(create, { wait: false });
    // Fail here rather than record a form that did not save
    await dialog.waitFor({ state: "detached", timeout: 15000 });
    await d.settle();
    await page.evaluate(() => document.activeElement?.blur()); // focus returns to "+" and shows its tooltip
    await d.pause(600);

    await d.say({ ja: "新しい注文が注文表に追加されました。", en: "The new order now appears on the day's order sheet." });
    await d.highlight(page.locator("turbo-frame#orders_dashboard .fk-card").filter({ hasText: /マグロ/ }).first(), { hold: 1600, mode: "ring" });
  }
};
