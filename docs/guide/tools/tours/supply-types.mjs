// 供給種類・変種: list of types, its form, then the variations tab.
export default {
  slug: "supply-types",
  start: "/",
  waitFor: "#dashboard-nav",
  title: { ja: "供給種類と変種", en: "Supply types and variations" },
  subtitle: { ja: "原料の種類と、その細かい区分を確認します", en: "Review the kinds of material and their finer variations" },

  async run(d) {
    const { page } = d;
    await d.click(page.locator("#dashboard-nav a").nth(2));
    const list = page.locator("#supply_types");
    await list.waitFor();
    await page.locator("#supply_type_name").waitFor();
    await d.say({ ja: "「供給種類・変種」タブの左に、原料の種類が一覧で表示されます。", en: "The Supply types tab lists your kinds of material on the left." });
    d.poster();
    await d.highlight(list, { hold: 1700 });

    const second = list.locator("a.list-group-item").nth(1);
    await d.say({ ja: "種類をクリックすると、名前・単位・表示順を編集できます。", en: "Click a type to edit its name, unit and order." }, { target: second });
    await d.click(second);
    await page.locator("#supply_type_name").waitFor();
    await d.settle();
    await d.highlight(page.locator("#supply_type"), { hold: 2000, mode: "ring" });

    await d.say({ ja: "「単位」は、原料供給の入力欄や仕切り書にも使われます。", en: "The unit is reused on the supply entry sheet and on invoices." });
    await d.highlight(page.locator("#supply_type_units"), { hold: 1400, mode: "ring" });

    const variations = page.locator("#nav-supply_type_variations-tab");
    await d.say({ ja: "「供給種別変種」タブでは、その種類の規格や品種を管理します。", en: "The Variations tab manages the grades and varieties of this type." }, { target: variations });
    await d.click(variations, { after: 1300 });
    await d.settle();
    await d.highlight(page.locator("#nav-tabContent"), { hold: 2000 });
  }
};
