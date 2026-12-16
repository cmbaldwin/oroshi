// 出荷の設定: 出荷組織 → 出荷方法 → (製造材料) 出荷容器.
export default {
  slug: "shipping-setup",
  start: "/",
  waitFor: "#dashboard-nav",
  title: { ja: "出荷の設定をする", en: "Setting up shipping" },
  subtitle: { ja: "出荷組織・出荷方法・発送容器を登録します", en: "Register shipping organizations, methods and containers" },

  async run(d) {
    const { page } = d;
    const tab = page.locator('#dashboard-nav a[href$="/dashboard/shipping"]');
    await d.say({ ja: "原料設定の「出荷組織・方法」タブを開きます。", en: "Open the Shipping tab under Supply settings." }, { target: tab });
    await d.click(tab);
    const list = page.locator("turbo-frame#shipping_organizations");
    await list.locator("a.list-group-item").first().waitFor();
    d.poster();

    await d.say({ ja: "左の一覧が運送会社などの出荷組織です。", en: "The list on the left holds your shipping organizations, such as carriers." }, { target: list });
    await d.highlight(list, { hold: 1200 });

    await d.say({ ja: "組織を選ぶと、名前と略名を編集できます。変更は自動保存されます。",
                  en: "Select one to edit its name and handle; changes save automatically." }, { target: page.locator("#shipping_organization_name") });
    await d.highlight(page.locator("turbo-frame#shipping_organization"), { hold: 1500 });

    const methods = page.locator("#nav-shipping_methods-tab");
    await d.say({ ja: "「発送方法」タブで、冷蔵便・冷凍便などの出荷方法を管理します。", en: "The Shipping methods tab manages options such as chilled or frozen delivery." }, { target: methods });
    await d.click(methods);
    await page.locator("turbo-frame#shipping_methods, #nav-shipping_methods .list-group-item").first().waitFor();
    await d.highlight(page.locator("#nav-shipping_methods"), { hold: 1600 });

    const mat = page.locator('#dashboard-nav a[href$="/dashboard/materials"]');
    await d.say({ ja: "発送容器は「製造材料」タブの「出荷容器」にあります。", en: "Shipping containers are under Materials, in the Shipping containers tab." }, { target: mat });
    await d.click(mat);
    const rec = page.locator("turbo-frame#shipping_receptacles");
    await rec.locator("a.list-group-item").first().waitFor();
    await d.highlight(rec, { hold: 1400 });

    await d.say({ ja: "箱の名前・コスト・内寸と外寸を登録します。", en: "Enter each box's name, cost and interior and exterior size." }, { target: page.locator("#shipping_receptacle_cost") });
    await d.highlight(page.locator("turbo-frame#shipping_receptacle"), { hold: 1600, mode: "ring" });
  }
};
