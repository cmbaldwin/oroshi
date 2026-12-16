// 初期設定ウィザード: phases + progress → read a step → Next → Back → Skip for now (not clicked).
export default {
  slug: "onboarding",
  start: "/onboarding/company_info",
  waitFor: ".onboarding-card",
  title: { ja: "初期設定ウィザード", en: "The setup wizard" },
  subtitle: { ja: "13のステップで、注文を始めるために必要な基本データを登録します", en: "Register the basic data Oroshi needs in 13 steps" },

  async run(d) {
    const { page } = d;
    const header = page.locator(".onboarding-header");
    const card = page.locator(".onboarding-card");
    const next = page.locator("button.btn-primary[form='onboarding-form']");
    const back = page.locator(".onboarding-footer a.btn-secondary");
    const skip = page.locator(".onboarding-footer .btn-outline-secondary");

    await d.say({ ja: "上部に現在のフェーズ、ステップ番号、進捗バーが表示されます。",
                  en: "The top shows the current phase, the step number and a progress bar." });
    d.poster();
    await d.highlight(header, { hold: 1600, mode: "ring" });

    await d.say({ ja: "中央のカードで、ステップの説明を読み、新しいレコードのフォームに入力します。",
                  en: "In the card, read the step description and fill in the form for a new record." });
    await d.highlight(card, { hold: 1800 });

    await d.say({ ja: "「次へ」を押すと入力内容が保存され、次のステップへ進みます。",
                  en: "Click Next to save your entry and move on to the next step." }, { target: next });
    await d.click(next, { wait: false, after: 600 });
    await page.waitForURL(/supply_reception_time/, { timeout: 20000 });
    await d.settle();

    await d.say({ ja: "登録済みのデータがあるステップは、何も入力せずに「次へ」で進めます。",
                  en: "If a step already has records, you can click Next without entering anything." });
    await d.highlight(card, { hold: 1500 });
    await d.click(next, { wait: false, after: 600 });
    await page.waitForURL(/supplier_organization/, { timeout: 20000 });
    await d.settle();

    await d.say({ ja: "「戻る」で前のステップに戻り、レコードを追加できます。",
                  en: "Use Back to return to a previous step and add another record." }, { target: back });
    await d.click(back, { wait: false, after: 600 });
    await page.waitForURL(/supply_reception_time/, { timeout: 20000 });
    await d.settle();

    await d.say({ ja: "後で続けたいときは「今はスキップ」。ナビバーの「セットアップ」から再開できます。",
                  en: "To finish later, choose Skip for now; the Setup checklist in the navbar resumes it." }, { target: skip });
    await d.highlight(skip, { hold: 1800, mode: "ring" });
  }
};
