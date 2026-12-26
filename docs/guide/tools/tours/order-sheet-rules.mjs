// 読み取りルール: the groups → add a buyer alias by hand → it appears in the list. The chat is not
// used (it calls the AI). prepare() deletes the rule a previous run added.
const TITLE = { ja: "「アーさん」は港町鮮魚店", en: "“Aa-san” means the harbour fish shop" };

export default {
  slug: "order-sheet-rules",
  start: "/order_sheets/rules",
  waitFor: "#rules-buyer_alias",
  title: { ja: "読み取りルールを登録する", en: "Teaching the reader your shorthand" },
  subtitle: { ja: "用紙に書く呼び名や印を登録して、正しく読み取れるようにします", en: "Record the nicknames and marks you write, so sheets are read correctly" },

  async prepare(d) {
    const { page } = d;
    for (const title of Object.values(TITLE)) {
      const old = page.locator(".order-sheets-rule").filter({ hasText: title }).locator(".btn-outline-danger");
      while (await old.count()) { await old.first().click(); await d.settle(); await d.pause(500); }
    }
    await d.goto("/order_sheets/rules", { waitFor: "#rules-buyer_alias" });
  },

  async run(d) {
    const { page } = d;
    await d.say({ ja: "ルールは、読み取りの指示・卸先の別名・商品の対応の3種類です。",
                  en: "Three kinds of rule: reading instructions, buyer aliases and product mappings." });
    d.poster();
    await d.highlight(page.locator("#rules-extraction"), { mode: "ring" });

    const add = page.locator('#rules-buyer_alias a[href*="category=buyer_alias"]');
    await d.say({ ja: "手書きの呼び名は「卸先の別名」に追加します。", en: "Add a handwritten nickname under Buyer aliases." }, { target: add });
    await d.click(add);
    const title = page.locator("#order_sheet_rule_title");
    await title.waitFor();

    await d.say({ ja: "名前と別名を入力し、どの卸先かを選びます。", en: "Name the rule, type the aliases and choose the buyer." });
    await d.type(title, TITLE, { delay: 50 });
    await d.type(page.locator("#order_sheet_rule_metadata_aliases"), { ja: "アーさん", en: "Aa-san" });
    await d.select(page.locator("#order_sheet_rule_metadata_buyer_id"), /港町/);
    const save = page.locator('input[type="submit"][name="commit"]');
    await d.click(save);

    const rule = page.locator("#rules-buyer_alias .order-sheets-rule").filter({ hasText: d.t(TITLE) });
    await rule.waitFor();
    await d.say({ ja: "追加したルールは次の読み取りから使われます。オフにもできます。", en: "The rule applies from the next reading. You can turn it off." },
      { target: rule });
    await d.highlight(rule, { mode: "ring" });
  }
};
