// 注文票レイアウト: list → the published version (print) → copy to a new version → grid editor → publish button.
// Copying adds a draft; prepare() removes drafts first, so it can be re-run.
export default {
  slug: "order-sheet-layouts",
  start: "/order_sheets/layouts",
  waitFor: ".layout-row",
  title: { ja: "注文票のレイアウトと印刷", en: "Order sheet layouts and printing" },
  subtitle: { ja: "電話の注文を書き込む用紙を、自分の取引先と商品で作ります", en: "Build the paper form for phone orders from your buyers and products" },

  async prepare(d) {
    const { page } = d;
    const rows = page.locator("a.layout-row");
    for (let i = (await rows.count()) - 1; i >= 0; i--) {
      await d.goto("/order_sheets/layouts", { waitFor: ".layout-row" });
      await rows.nth(i).click();
      await page.locator(".fk-card").first().waitFor();
      await d.settle();
      const confirm = page.locator("#confirm_version");
      if (!(await confirm.count())) continue; // in use or used by scans
      const version = (await page.locator("label[for=confirm_version]").innerText()).match(/v\d+/)[0];
      await confirm.fill(version);
      await confirm.locator("xpath=ancestor::form[1]").locator("button[type=submit]").click();
      await d.settle();
    }
    await d.goto("/order_sheets/layouts", { waitFor: ".layout-row" });
  },

  async run(d) {
    const { page } = d;
    const row = page.locator("a.layout-row").filter({ has: page.locator(".fk-pill.is-success") }).first();
    await d.say({ ja: "レイアウトは版として保存されます。使用中の版が印刷と読み取りに使われます。",
                  en: "Layouts are saved as versions. The one in use is printed and used for reading." }, { target: row });
    await d.click(row);

    const print = page.locator('a[href$="/print"]').first();
    await print.waitFor();
    await d.say({ ja: "「印刷（PDF）」で注文票を開き、そのまま印刷します。", en: "Print (PDF) opens the sheet, ready to print." }, { target: print });
    d.poster();
    await d.highlight(print, { mode: "ring" });

    const copy = page.locator('form[action$="/copy"] button');
    await d.say({ ja: "使用中の版は直接編集できません。コピーして新しい版を作ります。", en: "The version in use is locked. Copy it to a new version." },
      { target: copy });
    await d.click(copy);

    const cell = (r, q) => page.locator(`.layout-cell[data-r="${r}"][data-q="${q}"]`);
    await cell(2, 1).waitFor();
    await d.settle();
    await d.say({ ja: "マスを選ぶと、右側で卸先と印刷する名前を設定できます。", en: "Select a cell, then set its buyer and printed name on the right." },
      { target: cell(2, 1) });
    await d.click(cell(2, 1), { wait: false });
    await d.highlight(page.locator("aside.layout-panel"), { mode: "ring" });

    await d.say({ ja: "見出しのマスは商品の区分です。ドラッグか矢印で区分ごと移動できます。",
                  en: "A heading cell is a product section. Drag it, or use the arrows, to move the whole section." }, { target: cell(1, 1) });
    await d.click(cell(1, 1), { wait: false });
    await d.highlight(page.locator(".layout-move"), { mode: "ring" });

    const save = page.locator('button[data-action$="#save"]');
    await d.say({ ja: "変更は「保存」を押すまで反映されません。", en: "Changes are kept only when you click Save." }, { target: save });
    await d.highlight(save, { mode: "ring" });

    const done = page.locator('.layout-editor a.btn-outline-secondary').first();
    await d.click(done);
    const publish = page.locator('form[action$="/publish"] button');
    await publish.waitFor();
    await d.say({ ja: "「公開」を押すと、この版が印刷と読み取りに使われます。", en: "Publish makes this version the one that is printed and read." },
      { target: publish });
    await d.highlight(publish, { mode: "ring" });
  }
};
