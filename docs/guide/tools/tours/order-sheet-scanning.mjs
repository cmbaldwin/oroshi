// 注文票の読み取り: hub (where to upload) → the seeded sheet waiting for review → fix the flagged
// rows → order preview. Never confirms; prepare() puts the corrected rows back to the reading,
// so it can be re-run. Needs the sheet from the host's order-sheet seed (tools/seeds/recording_reset.rb).
// Flagged cells and their fixes match oroshi-moab db/seeds/order_sheets/sheets.yml ("review").
const FIXES = [
  { cell: "5_1", quantity: "7", ja: "1と読まれた数字は、用紙では7です。直して「保存」します。", en: "Read as 1, but the paper says 7. Correct it and save." },
  { cell: "3_2", ja: "書き直した数字は合っています。そのまま「保存」で確認済みにします。", en: "The overwritten number is right. Save to mark it as checked." },
  { cell: "15_3", buyer: /食堂/, ja: "赤いマスは卸先が未選択です。手書きの名前に合う卸先を選びます。", en: "A red cell has no buyer. Choose the one that matches the handwriting." }
];

async function openWaitingSheet(d) {
  await d.goto("/order_sheets/scans", { waitFor: "a.order-sheets-scan" });
  await d.page.locator("a.order-sheets-scan").first().click();
  await d.page.locator("#order_sheet_grid").waitFor();
  await d.settle();
}

export default {
  slug: "order-sheet-scanning",
  start: "/order_sheets",
  waitFor: ".order-sheets-hub",
  title: { ja: "注文票を読み取って注文にする", en: "Turning a scanned sheet into orders" },
  subtitle: { ja: "読み取り結果を確認して直し、作成される注文を確かめます", en: "Check what was read, fix it and preview the orders" },

  async prepare(d) {
    const { page } = d;
    await openWaitingSheet(d);
    for (const { cell } of FIXES) {
      const link = page.locator(`#sheet_cell_${cell}`);
      if ((await link.getAttribute("data-state")) !== "ok") continue;
      await link.click();
      await page.locator('button[form^="sheet_revert_"]').first().click();
      await page.locator("dialog.sheet-dialog").waitFor({ state: "hidden" });
      await d.settle();
    }
    await d.goto("/order_sheets", { waitFor: ".order-sheets-hub" });
  },

  async run(d) {
    const { page } = d;
    const upload = page.locator('a.order-sheets-action[href$="/order_sheets/scans/new"]');
    await d.say({ ja: "手書きした注文票は「シートを読み取る」からアップロードします。", en: "Upload a handwritten sheet from Scan a sheet." },
      { target: upload });
    await d.highlight(upload, { mode: "ring" });
    // A host with scanning switched on shows the upload box; show it, send nothing.
    if (!(await page.locator(".order-sheets-hub .alert-warning").count())) {
      await d.click(upload);
      await page.locator("form.sheet-upload").waitFor();
      await d.say({ ja: "PDFか写真を選び、「読み取る」を押します。", en: "Choose a PDF or photo, then click Read." });
      await d.highlight(page.locator("form.sheet-upload"), { mode: "ring" });
      await d.goto("/order_sheets", { waitFor: ".order-sheets-hub" });
    }

    const all = page.locator('.order-sheets-hub .fk-card-header a[href$="/order_sheets/scans"]');
    await d.click(all);
    const waiting = page.locator("a.order-sheets-scan").first();
    await waiting.waitFor();
    await d.say({ ja: "読み取りが終わったシートは「確認待ち」に並びます。開きます。", en: "Sheets that have been read wait under To review. Open one." },
      { target: waiting });
    await d.click(waiting);
    await page.locator("#order_sheet_grid").waitFor();
    await d.settle();

    await d.say({ ja: "左が元の用紙、右が読み取り結果です。印のあるマスを確認します。", en: "Paper on the left, reading on the right. Check the marked cells." });
    d.poster();
    await d.highlight(page.locator("#order_sheet_grid .fk-card-header"), { mode: "ring" });

    const dialog = page.locator("dialog.sheet-dialog");
    for (const fix of FIXES) {
      const link = page.locator(`#sheet_cell_${fix.cell}`);
      await d.click(link, { wait: false });
      await page.locator("#sheet_rows_form").waitFor();
      await d.settle();
      await d.say({ ja: fix.ja, en: fix.en }, { position: "top" });
      if (fix.quantity) await d.type(dialog.locator('input[name$="[quantity]"]').first(), fix.quantity);
      if (fix.buyer) await d.select(dialog.locator('select[name$="[buyer_id]"]').first(), fix.buyer);
      await d.click(dialog.locator('.sheet-dialog-actions button[type="submit"]').first(), { wait: false });
      await dialog.waitFor({ state: "hidden" });
      await d.settle();
    }

    const plan = page.locator("turbo-frame#order_sheet_plan");
    await d.scrollTo(plan, { block: "start" });
    await d.say({ ja: "下の「作成する注文」で、卸先・数量・単価を確かめます。", en: "Orders to create lists each buyer, quantity and price." },
      { position: "bottom" });
    await d.pause(600);

    // Same buyer and variation already ordered that day: choose what happens.
    const choice = plan.locator("select[data-choice]").first();
    if (await choice.count()) {
      await d.say({ ja: "同じ日に注文がある行は、更新・追加・除外を選びます。", en: "If an order already exists that day, choose update, add or leave out." },
        { target: choice });
      await d.highlight(choice, { mode: "ring" });
    }

    const confirm = plan.locator(".sheet-confirm button[type=submit]");
    await d.scrollTo(confirm, { block: "center" });
    await d.say({ ja: "問題がなければ「注文を確定」で、まとめて注文になります。", en: "When all is well, Confirm orders creates them all at once." },
      { target: confirm });
    await d.highlight(confirm, { mode: "ring" });
  }
};
