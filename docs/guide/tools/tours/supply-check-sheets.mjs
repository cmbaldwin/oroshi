// 受入チェック表: calendar → a day → an organization / reception time → the check-sheet links.
import { tokyoDate } from "../lib/dates.mjs";

export default {
  slug: "supply-check-sheets",
  start: "/supplies",
  waitFor: ".fc-daygrid-day",
  title: { ja: "受入チェック表を印刷する", en: "Printing the receiving check sheet" },
  subtitle: { ja: "原料供給の入力表から、受け入れ用のチェック表PDFを開きます", en: "Open the receiving check-sheet PDF from the supply entry sheet" },

  async run(d) {
    const { page } = d;
    const day = page.locator(`#supply_calendar td.fc-daygrid-day[data-date="${tokyoDate(-1)}"]`);
    await d.say({ ja: "チェック表は、原料供給カレンダーの日付から開きます。", en: "The check sheet opens from a day on the supply calendar." });
    await d.highlight(page.locator("#supply_calendar .fc-daygrid-body"), { hold: 1200 });

    await d.say({ ja: "受け入れる日付をクリックします。", en: "Click the day you are receiving." }, { target: day });
    const box = await day.boundingBox();
    await d.click(day, { offset: { x: box.width - 34, y: 16 } });
    await page.locator("form.entry-link-form button").first().waitFor();

    const tab = page.locator("form.entry-link-form button").filter({ hasText: /赤穂市|Ako/ }).first();
    await d.say({ ja: "供給組織と受付時間のボタンを選ぶと、入力表が開きます。", en: "Pick a supplier organization and reception time to open its sheet." }, { target: tab });
    await d.click(tab);
    const link = page.locator("#supply_entry_frame .subtotal-column").first().locator('a[href*="checklist"]').first();
    await link.waitFor({ state: "visible", timeout: 20000 });
    await d.settle();
    d.poster();

    await d.say({ ja: "右端の合計列の一番上が「受け入り表」のリンクです。", en: "The top of the totals column on the right holds the check-sheet link." }, { target: link });
    await d.highlight(page.locator("#supply_entry_frame .subtotal-column").first(), { hold: 1500, mode: "ring" });

    await d.say({ ja: "クリックすると、A4のPDFが新しいタブに開きます。印刷して検品の記録に使います。",
                  en: "Click it to open the A4 PDF in a new tab, then print it for your inspection records." }, { target: link });
    await d.hover(link, { hold: 1200 });

    const b4 = page.locator("#supply_entry_frame .subtotal-column").first().locator('a[href*="paper=b4"]').first();
    await d.say({ ja: "B4用紙に印刷するときは「B4」を使います。", en: "Use the B4 badge to print on JIS B4 paper." }, { target: b4 });
    await d.hover(b4, { hold: 1300 });
  }
};
