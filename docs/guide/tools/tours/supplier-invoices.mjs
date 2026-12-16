// 仕切り書: calendar → 仕切り作成 → preview + create form → 仕切り表 (list).
export default {
  slug: "supplier-invoices",
  start: "/supplies",
  waitFor: ".fc-daygrid-day",
  title: { ja: "仕切り書を作成して送信する", en: "Creating and sending supplier invoices" },
  subtitle: { ja: "期間内の買い上げを、組織版・生産者版のPDFにまとめます", en: "Turn a period's purchases into organization and supplier PDFs" },

  async run(d) {
    const { page } = d;
    const btn = page.locator("button.fc-shikiriNew-button");
    await d.say({ ja: "原料供給カレンダーの「仕切り作成」をクリックします。", en: "On the supply calendar, click Create invoices." }, { target: btn });
    await d.highlight(page.locator("#supply_calendar .fc-toolbar").first(), { hold: 900, mode: "ring" });
    await d.click(btn, { wait: false });
    const frame = page.locator("turbo-frame#new_invoice");
    await frame.waitFor({ timeout: 20000 });
    await page.locator("#invoice_supplier_organization_ids").waitFor();
    await d.settle();
    d.poster();

    await d.say({ ja: "期間を確認します。仕切りプレビューで、組織ごとの書類を保存せずに確かめられます。",
                  en: "Check the period. The preview shows each organization's invoice without saving it." }, { target: frame });
    await d.highlight(page.locator("#supply_modal_content #date_title"), { hold: 1200, mode: "ring" });
    await d.highlight(frame.locator("table").first(), { hold: 1500 });

    const orgs = page.locator("#invoice_supplier_organization_ids");
    await d.say({ ja: "作成する供給組織を選びます。", en: "Choose the supplier organizations to invoice." }, { target: orgs });
    await d.highlight(orgs, { hold: 1300, mode: "ring" });

    const mail = page.locator("#invoice_send_email");
    await d.say({ ja: "「メール送信?」をオンにすると送信日時を予約できます。オフならPDFだけ作ります。",
                  en: "Turn on Send email to schedule delivery; leave it off to just create the PDF." }, { target: mail });
    await d.highlight(mail.locator("xpath=ancestor::div[1]"), { hold: 1500, mode: "ring" });

    const submit = page.locator('#invoice_supplier_organization_ids').locator("xpath=ancestor::form[1]").locator('input[name="commit"]');
    await d.say({ ja: "テンプレートと用紙を選び、「作成・送信予約」で仕切り書を作ります。", en: "Pick a template and paper size, then create the invoices." }, { target: submit });
    await d.highlight(page.locator("#invoice_invoice_layout").locator("xpath=ancestor::form[1]"), { hold: 1500, mode: "ring" });

    await d.click(page.locator("#supply_calendar").locator("xpath=ancestor::body//div[contains(@class,'modal')]//button[contains(@class,'btn-close')]").first(), { wait: false }).catch(() => {});
    const list = page.locator("button.fc-shikiriList-button");
    await d.say({ ja: "作成済みの仕切り書は「仕切り表」で一覧できます。", en: "Finished invoices are listed under Invoice list." }, { target: list });
    await d.click(list, { wait: false });
    await d.pause(1800);
  }
};
