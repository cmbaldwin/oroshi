// 原料供給: calendar → a date → one supplier organization / reception time → enter quantities.
export default {
  slug: "supplies",
  start: "/supplies",
  waitFor: ".fc-daygrid-day",
  title: { ja: "原料供給を記録する", en: "Recording supplies" },
  subtitle: { ja: "カレンダーから日付を開き、生産者ごとの入荷量を入力します", en: "Open a day on the calendar and enter what each supplier delivered" },

  async run(d) {
    const { page } = d;
    const calendar = page.locator("#supply_calendar");
    await d.say({ ja: "原料供給カレンダーでは、日ごとの入荷量と仕切りを一覧できます。",
                  en: "The supply calendar shows each day's deliveries and supplier invoices." });
    await d.highlight(calendar.locator(".fc-day-today").locator("xpath=ancestor::tr[1]"), { hold: 1300 });

    const today = calendar.locator(".fc-day-today");
    await d.say({ ja: "記録したい日をクリックします。", en: "Click the day you want to record." }, { target: today });
    const box = await today.boundingBox();
    await d.click(today, { offset: { x: box.width - 34, y: 16 } });
    await page.locator("form.entry-link-form button").first().waitFor();

    const tab = page.locator("form.entry-link-form button").filter({ hasText: /赤穂市|Ako/ }).first();
    await d.say({ ja: "供給組織と受付時間のタブを選ぶと、入力表が開きます。",
                  en: "Pick a supplier organization and reception time to open its entry sheet." }, { target: tab });
    await d.click(tab);
    const qty = page.locator("#supply_entry_frame .supplier-column input.quantity.form-control:not(.disabled):not([disabled])");
    await qty.first().waitFor({ state: "visible", timeout: 20000 });
    await d.settle();
    d.poster();

    await d.say({ ja: "生産者ごと・品目ごとに数量を入力します。", en: "Enter the quantity for each supplier and item." },
      { target: qty.first() });
    await d.type(qty.first(), { ja: "48.5", en: "36.5" });
    await d.press("Tab", { after: 900 });
    await d.type(qty.nth(1), { ja: "12", en: "14" });
    await d.press("Tab", { after: 900 });

    await d.say({ ja: "入力した値はその場で保存され、右側の小計も自動で更新されます。",
                  en: "Each value is saved as you go, and the subtotals on the right update automatically." });
    await d.highlight(page.locator("#supply_entry_frame .subtotal-column").first(), { hold: 1600, mode: "ring" });

    const toggle = page.locator("#toggle-button");
    await d.say({ ja: "「値段表示」をオンにすると、単価もこの表で入力できます。",
                  en: "Turn on “Show prices” to enter unit prices on the same sheet." }, { target: toggle });
    await d.click(toggle, { wait: false, after: 1400 });
  }
};
