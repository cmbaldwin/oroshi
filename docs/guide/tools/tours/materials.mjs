// 製造材料と商品包装: 出荷容器 / 商品包装 / 製造材料 tabs.
export default {
  slug: "materials",
  start: "/",
  waitFor: "#dashboard-nav",
  title: { ja: "製造材料と商品包装を登録する", en: "Setting up materials and packaging" },
  subtitle: { ja: "保冷剤やラベル、商品変種ごとの包装を管理します", en: "Manage production materials and per-variation packaging" },

  async run(d) {
    const { page } = d;
    const tab = page.locator('#dashboard-nav a[href$="/dashboard/materials"]');
    await d.say({ ja: "原料設定の「製造材料」タブを開きます。", en: "Open the Materials tab under Supply settings." }, { target: tab });
    await d.click(tab);
    await page.locator("#nav-packagings-tab").waitFor();
    d.poster();

    await d.say({ ja: "上のタブは3つ。出荷容器、商品包装、製造材料です。", en: "Three tabs sit on top: shipping containers, packaging and materials." });
    await d.highlight(page.locator("#nav-shipping_receptacles-tab").locator("xpath=ancestor::*[contains(@class,'nav')][1]"), { hold: 1400, mode: "ring" });

    const pack = page.locator("#nav-packagings-tab");
    await d.say({ ja: "「商品包装」は、フィルムやトレーなど商品変種ごとの包装です。", en: "Packaging covers film, trays and other per-variation wrapping." }, { target: pack });
    await d.click(pack);
    await page.locator("turbo-frame#packagings").waitFor();
    await d.highlight(page.locator("turbo-frame#packagings"), { hold: 1500 });

    const mat = page.locator("#nav-material_categories-tab");
    await d.say({ ja: "「製造材料」では、カテゴリーごとに材料を登録します。", en: "Under Materials, register each material inside a category." }, { target: mat });
    await d.click(mat);
    const cats = page.locator("turbo-frame#material_categories");
    await cats.locator("a.list-group-item").first().waitFor();
    await d.highlight(cats, { hold: 1400 });

    const first = page.locator("turbo-frame#oroshi_material_category_materials a.list-group-item").first();
    await d.say({ ja: "材料を選ぶと、名前・コスト・単位を設定できます。", en: "Select a material to set its name, cost and unit." }, { target: first });
    await d.click(first);
    await page.locator("#material_cost").waitFor();
    await d.highlight(page.locator("turbo-frame#material"), { hold: 1600, mode: "ring" });
  }
};
