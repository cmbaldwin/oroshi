// 供給組織・供給者: pick an organization, review its form, switch to the suppliers tab.
export default {
  slug: "suppliers",
  start: "/",
  waitFor: "#dashboard-nav",
  title: { ja: "供給組織と供給者", en: "Supplier organizations and suppliers" },
  subtitle: { ja: "生産者をまとめる組織と、個々の供給者を確認します", en: "Review the organizations and the suppliers inside them" },

  async run(d) {
    const { page } = d;
    await d.click(page.locator("#dashboard-nav a").nth(1));
    const list = page.locator("#supplier_organizations");
    await list.waitFor();
    await page.locator("#supplier_organization_entity_name").waitFor();
    await d.say({ ja: "「供給組織・供給者」タブの左に、供給組織の一覧が並びます。数字は所属する供給者の数です。",
                  en: "The left side of this tab lists supplier organizations. The number is how many suppliers belong to each." });
    d.poster();
    await d.highlight(list, { hold: 1800 });

    const second = list.locator("a.list-group-item").nth(1);
    await d.say({ ja: "組織をクリックすると、右にその組織の設定が表示されます。", en: "Click an organization to see its settings on the right." }, { target: second });
    await d.click(second);
    await page.locator("#supplier_organization_entity_name").waitFor();
    await d.settle();

    await d.say({ ja: "組織名・組織タイプ・都道府県・インボイスIDなどを編集できます。", en: "Edit the name, type, prefecture, invoice ID and other details." });
    await d.highlight(page.locator("#supplier_organization"), { hold: 2000, mode: "ring" });

    const add = list.locator("a.btn-success");
    await d.say({ ja: "新しい組織は、一覧の下の「追加」ボタンから登録します。", en: "Add a new organization with the “Add” button under the list." }, { target: add });
    await d.highlight(add, { hold: 1300, mode: "ring" });

    const suppliersTab = page.locator("#nav-suppliers-tab");
    await d.say({ ja: "「供給者」タブでは、その組織に所属する生産者を管理します。", en: "The Suppliers tab manages the producers inside this organization." }, { target: suppliersTab });
    await d.click(suppliersTab, { after: 1300 });
    await d.settle();
    await d.highlight(page.locator("#nav-tabContent"), { hold: 1800 });
  }
};
