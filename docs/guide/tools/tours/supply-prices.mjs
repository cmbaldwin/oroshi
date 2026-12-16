// 供給単価: calendar → 単価入力 → period → organization tab → unit prices (not submitted).
export default {
  slug: "supply-prices",
  start: "/supplies",
  waitFor: ".fc-daygrid-day",
  title: { ja: "単価をまとめて設定する", en: "Setting unit prices in bulk" },
  subtitle: { ja: "期間と供給者を選び、変種ごとの単価を一度に入力します", en: "Pick a period and suppliers, then price each variation at once" },

  async run(d) {
    const { page } = d;
    const btn = page.locator("button.fc-tankaEntry-button");
    await d.say({ ja: "原料供給カレンダーの「単価入力」をクリックします。", en: "On the supply calendar, click Enter prices." }, { target: btn });
    await d.highlight(page.locator("#supply_calendar .fc-toolbar").first(), { hold: 900, mode: "ring" });
    await d.click(btn, { wait: false });
    await page.locator("#price_actions_container").waitFor({ timeout: 20000 });
    await d.settle();
    d.poster();

    await d.say({ ja: "まず上部の期間を確認します。この期間の供給すべてに単価が入ります。",
                  en: "First check the period at the top; every supply in it will get these prices." }, { target: page.locator("#start_date") });
    await d.highlight(page.locator("#supply_modal_content #date_title"), { hold: 1500, mode: "ring" });

    const org = page.locator('#nav-tab button[id^="nav-org-"]').nth(1);
    await d.say({ ja: "供給組織ごとのタブを選びます。", en: "Choose a supplier organization tab." }, { target: org });
    await d.click(org, { wait: false });
    await d.pause(500);

    const price = page.locator('.tab-pane.active input[name*="basket_prices"]').first();
    await d.say({ ja: "供給者と、変種ごとの単価を入力します。", en: "Select the suppliers and enter a unit price for each variation." }, { target: price });
    await d.highlight(page.locator(".tab-pane.active .suppliers_select").first().locator("xpath=ancestor::div[2]"), { hold: 1300, mode: "ring" });
    await d.type(price, "1200");
    await d.press("Tab", { after: 800 });

    const add = page.locator(".tab-pane.active #add-section");
    await d.say({ ja: "「→」で単価区別枠を追加すると、供給者ごとに別の単価を設定できます。", en: "Add another price block to give other suppliers a different price." }, { target: add });
    await d.highlight(add, { hold: 1500, mode: "ring" });

    const update = page.locator('#price_actions_container input[name="commit"]');
    await d.say({ ja: "「更新」で期間内の供給に単価が反映され、仕切り書の金額になります。", en: "Update applies the prices to the period and feeds the supplier invoices." }, { target: update });
    await d.highlight(update, { hold: 1500, mode: "ring" });
  }
};
