// 商品: 原料設定 › 商品・商品種品 → pick a product → edit tabs → its variations → the "add" dialog.
export default {
  slug: "products",
  start: "/",
  waitFor: "#dashboard-nav",
  title: { ja: "商品と商品変種を登録する", en: "Setting up products and variations" },
  subtitle: { ja: "商品の基本情報と、規格ごとの商品変種を設定します", en: "Define a product and the variations you sell it in" },

  async run(d) {
    const { page } = d;
    const tab = page.locator('#dashboard-nav a[href$="/dashboard/products"]');
    await d.say({ ja: "原料設定の「商品・商品種品」タブを開きます。", en: "Open the Products tab under Supply settings." }, { target: tab });
    await d.click(tab);
    const list = page.locator("turbo-frame#products");
    await list.locator("a.positionable-item").first().waitFor();
    d.poster();

    await d.say({ ja: "左の一覧が商品です。バッジは有効な商品変種の数を表します。", en: "The list on the left shows your products; the badge counts active variations." },
      { target: list });
    await d.highlight(list, { hold: 1200 });

    const second = list.locator("a.positionable-item").nth(1);
    await d.say({ ja: "商品を選ぶと、右に設定が表示されます。", en: "Select a product to see its settings on the right." }, { target: second });
    await d.click(second);
    await page.locator("#product_name").waitFor();

    await d.say({ ja: "名前・単位・供給種類・外寸などを入力します。変更は自動保存されます。",
                  en: "Name, unit, supply type and dimensions live here; changes save automatically." }, { target: page.locator("#product_name") });
    await d.highlight(page.locator("turbo-frame#product"), { hold: 1500 });

    const varTab = page.locator("#nav-product_variations-tab");
    await d.say({ ja: "「商品変種」タブで、容量や包装ごとの規格を管理します。", en: "The Variations tab manages each size and packaging." }, { target: varTab });
    await d.click(varTab);
    const vlist = page.locator("turbo-frame#product_variations");
    await vlist.locator("a.list-group-item").first().waitFor();
    await d.highlight(page.locator("turbo-frame#product_variation"), { hold: 1500 });

    const add = vlist.locator("a.btn-success").first();
    await d.say({ ja: "「追加」で新しい商品変種を登録できます。", en: "Use Add to register a new variation." }, { target: add });
    await d.click(add);
    await page.locator("#product_variation_name").first().waitFor();
    await d.highlight(page.locator("#product_variation_name").first().locator("xpath=ancestor::form[1]"), { hold: 1500, mode: "ring" });
    await d.pause(500);
  }
};
