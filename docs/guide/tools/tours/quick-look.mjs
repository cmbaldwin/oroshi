// 概況: today's figures, orders by buyer, charts, switching the date.
export default {
  slug: "quick-look",
  start: "/quick_look",
  waitFor: ".quick-look .row.g-3",
  title: { ja: "概況を確認する", en: "Reading the overview" },
  subtitle: { ja: "今日の受注・出荷・売上・原料入荷をひと目で確認します", en: "Today's orders, shipments, sales and supply at a glance" },

  async run(d) {
    const { page } = d;
    const rows = page.locator(".quick-look .row.g-3");
    const dateButtons = page.locator(".quick-look .btn-group a");

    await d.say({ ja: "概況は、今日の業務の状況をまとめた画面です。", en: "The overview summarizes how today's business is going." });
    d.poster();
    await d.say({ ja: "上の4枚のカードに、受注件数・出荷済み・売上・原料入荷量が表示されます。",
                  en: "The four cards show orders, shipments, sales and incoming supply." });
    await d.highlight(rows.first(), { hold: 1700 });

    await d.say({ ja: "左の表は、取引先ごとの受注件数と数量です。", en: "The table on the left lists orders and quantities by buyer." });
    await d.highlight(rows.nth(1).locator("> div").first(), { hold: 1700, mode: "ring" });

    await d.say({ ja: "右のグラフは、売上の推移と原料入荷量の推移です。破線は出荷予定を表します。",
                  en: "The charts on the right track sales and incoming supply. Dashed bars are scheduled shipments." });
    await d.highlight(rows.nth(1).locator("> div").nth(1), { hold: 1800, mode: "ring" });

    await d.say({ ja: "左右の矢印ボタンで、前日・翌日の概況に切り替えられます。", en: "Use the arrows to move to the previous or next day." },
      { target: dateButtons.first() });
    await d.click(dateButtons.first(), { after: 1500 });
    await page.locator(".quick-look .row.g-3, .quick-look .card").first().waitFor();
    await d.pause(900);
    await d.click(page.locator(".quick-look .btn-group a").last(), { after: 1500 });
    await d.pause(600);
  }
};
