// 卸先: list, settings form, costs, add button.
export default {
  slug: "buyers",
  start: "/",
  waitFor: "#dashboard-nav",
  title: { ja: "卸先を管理する", en: "Managing buyers" },
  subtitle: { ja: "取引先ごとの設定とコストを確認します", en: "Review each buyer's settings and costs" },

  async run(d) {
    const { page } = d;
    await d.click(page.locator("#dashboard-nav a").nth(4));
    const list = page.locator("#buyers");
    await list.waitFor();
    await page.locator("#buyer_name").waitFor();
    await d.say({ ja: "「卸先」タブの左に、取引先の一覧が色の丸印つきで表示されます。", en: "The Buyers tab lists your trading partners with a color dot." });
    d.poster();
    await d.highlight(list, { hold: 1700 });

    const second = list.locator("a.list-group-item").nth(1);
    await d.say({ ja: "卸先をクリックすると、右にその設定が開きます。", en: "Click a buyer to open its settings on the right." }, { target: second });
    await d.click(second);
    await page.locator("#buyer_name").waitFor();
    await d.settle();

    await d.say({ ja: "名前・略名・卸先タイプ・色を設定します。色は注文画面や出荷表に表示されます。",
                  en: "Set the name, handle, type and color. The color appears on order and shipping screens." });
    await d.highlight(page.locator("#buyer_name"), { hold: 800, mode: "ring" });
    await d.highlight(page.locator("#buyer_color"), { hold: 1200, mode: "ring" });

    await d.say({ ja: "出荷方法と手数料率を選びます。", en: "Choose the shipping methods and the commission rate." });
    await d.highlight(page.locator("#buyer_commission_percentage"), { hold: 1500, mode: "ring" });

    await d.say({ ja: "取扱コスト・日々のコスト・オプションコストが、利益の計算に使われます。", en: "Handling, daily and optional costs feed into the profit calculation." });
    await d.scrollTo(page.locator("#buyer_handling_cost"));
    await d.highlight(page.locator("#buyer_handling_cost"), { hold: 800, mode: "ring" });
    await d.highlight(page.locator("#buyer_daily_cost"), { hold: 1000, mode: "ring" });

    const add = list.locator("a.btn-success");
    await d.say({ ja: "新しい卸先は「追加」ボタンから登録します。", en: "Add a new buyer with the “Add” button." }, { target: add });
    await d.highlight(add, { hold: 1500, mode: "ring" });
  }
};
