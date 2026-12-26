// Overview: the navbar screens an operator uses every day.
export default {
  slug: "tour",
  start: "/quick_look",
  waitFor: ".row.g-3",
  title: { ja: "Oroshi の画面ツアー", en: "A tour of Oroshi" },
  subtitle: { ja: "毎日の卸業務で使う画面を順番に紹介します", en: "The screens you use every day, one by one" },

  async run(d) {
    const { page } = d;
    // Navbar links by href (same in every language)
    const mount = new URL(d.baseUrl).pathname.replace(/\/$/, "");
    const PATHS = { settings: "", supplies: "/supplies", orders: "/orders", search: "/orders/search",
                    sheets: "/order_sheets", payments: "/payment_receipts" };
    const link = (key) => {
      const href = mount + PATHS[key];
      return page.locator(`#top_nav a.nav-link[href="${href}"], #top_nav a.nav-link[href="${href}/"]`);
    };
    const navbar = page.locator("#top_nav ul.navbar-nav").first();

    await d.say({ ja: "画面上部のナビバーから、各画面に移動します。", en: "Use the navbar at the top to move between screens." },
      { position: "bottom" });
    await d.highlight(navbar, { hold: 1500, mode: "ring" });

    await d.say({ ja: "概況：本日の受注・出荷・売上・原料入荷をひと目で確認できます。",
                  en: "Overview: today's orders, shipments, sales and supply at a glance." });
    await d.highlight(page.locator(".row.g-3").first(), { hold: 1600 });

    await d.click(link("settings"));
    await page.locator("#dashboard-nav").waitFor();
    await d.say({ ja: "原料設定：会社情報や供給者・商品・卸先・出荷方法などのマスタを登録します。",
                  en: "Supply settings: your company details and master data such as suppliers, products, buyers and shipping." });
    await d.highlight(page.locator("#dashboard-nav"), { hold: 1500 });

    await d.click(link("supplies"));
    await page.locator(".fc-daygrid-day").first().waitFor();
    await d.say({ ja: "原料供給：カレンダーで日ごとの入荷量を記録し、仕切りや単価入力もここから行います。",
                  en: "Supplies: record each day's deliveries on the calendar, and create supplier invoices and prices." });
    d.poster();
    await d.pause(600);

    await d.click(link("orders"));
    await page.locator("turbo-frame#orders_dashboard .fk-card").first().waitFor({ timeout: 20000 });
    await d.say({ ja: "注文記載：出荷日ごとの注文表です。上のタブで表示を切り替えます。",
                  en: "Orders: the order sheet for a shipping day. Switch views with the tabs." });
    const tab = (route) => page.locator(`#dashboardNav a[href*="/${route}"]`).first();
    await d.click(tab("shipping"));
    await d.say({ ja: "出荷表では、出荷組織ごとの出荷内容を確認し、帳票を出力できます。",
                  en: "The Shipping tab groups the day's shipments and prints the shipping documents." });
    await d.click(tab("revenue"));
    await d.say({ ja: "収入・計算では、売上から費用を差し引いた利益を確認できます。",
                  en: "Revenue shows sales minus costs for the day." });

    await d.click(link("search"));
    await page.locator("form").first().waitFor();
    await d.say({ ja: "注文明細：期間や卸先・商品などの条件で注文を検索し、一覧で確認します。",
                  en: "Order search: find orders by dates, buyer, product and more." });
    await d.highlight(page.locator("form").first(), { hold: 1300 });

    await d.click(link("sheets"));
    await page.locator(".order-sheets-hub").waitFor();
    await d.say({ ja: "注文票：注文を書き込む用紙を印刷し、読み取って注文にします。",
                  en: "Order sheets: print the paper form, then scan it into orders." });
    await d.highlight(page.locator(".order-sheets-actions"), { hold: 1500 });

    await d.click(link("payments"));
    await page.locator("form").first().waitFor();
    await d.say({ ja: "入金：卸先ごとに入金を記録し、未入金の注文と照合します。",
                  en: "Payments: record payments from each buyer and match them to unpaid orders." });
    await d.pause(800);
  },

  endTitle: { ja: "ツアーは以上です", en: "That's the tour" },
  endSubtitle: { ja: "各画面の詳しい使い方はユーザーガイドで", en: "Each screen has its own page in the user guide" }
};

