// 原料設定ダッシュボード: left tabs, home sub-tabs, company settings, wholesale stats.
export default {
  slug: "settings-dashboard",
  start: "/",
  waitFor: "#dashboard-nav",
  title: { ja: "原料設定ダッシュボード", en: "The settings dashboard" },
  subtitle: { ja: "会社情報とマスタデータをまとめて管理する画面です", en: "Your company details and master data, all in one place" },

  async run(d) {
    const { page } = d;
    const tab = (i) => page.locator("#dashboard-nav a").nth(i);
    const sub = (id) => page.locator(`#pills-${id}-tab`);

    await d.say({ ja: "原料設定は、会社情報とマスタデータを管理するダッシュボードです。", en: "Supply settings is the dashboard for your company details and master data." });
    d.poster();
    await d.say({ ja: "左のタブで、供給組織・供給種類・出荷・卸先・材料・商品の設定に切り替えます。",
                  en: "The tabs on the left switch between suppliers, supply types, shipping, buyers, materials and products." });
    await d.highlight(page.locator("#dashboard-nav"), { hold: 1800, mode: "ring" });

    await d.say({ ja: "ホームタブでは、当社設定に会社名・住所・インボイス登録番号を入力します。帳票に印字されます。",
                  en: "On the Home tab, enter your company name, address and invoice number. They are printed on documents." });
    await d.highlight(page.locator("#oroshi_dashboard_company"), { hold: 2000 });

    await d.say({ ja: "右側には、現在の組織数・生産者数などの統計が表示されます。", en: "The statistics beside it count your active organizations, suppliers and more." });
    await d.highlight(page.locator("#oroshi_dashboard_stats"), { hold: 1500, mode: "ring" });

    await d.say({ ja: "上のタブから、受入時間・製造ゾーン・注文カテゴリーなどの小さなマスタも開けます。",
                  en: "The tabs above open smaller masters such as reception times, production zones and order categories." },
      { target: sub("reception-times") });
    await d.click(sub("reception-times"), { after: 1200 });
    await d.click(sub("order-categories"), { after: 1200 });

    await d.say({ ja: "「供給組織・供給者」タブで、仕入先の登録に進みます。", en: "Open the “Suppliers” tab to register your suppliers." }, { target: tab(1) });
    await d.click(tab(1), { after: 1200 });
    await page.locator("#supplier_organizations").waitFor();
    await d.pause(900);
  }
};
