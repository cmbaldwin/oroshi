// アカウントと画面の基本: navbar, language switch, help button, account icons (signed in; no sign-out).
export default {
  slug: "sign-in-and-layout",
  start: "/quick_look",
  waitFor: ".quick-look",
  title: { ja: "ログインと画面の基本", en: "Signing in and the basic layout" },
  subtitle: { ja: "ナビバー・言語切り替え・ヘルプ・アカウントメニューの見かた", en: "The navbar, language switch, help button and account icons" },

  async run(d) {
    const { page } = d;
    const nav = page.locator("#top_nav");
    const menu = page.locator("#top_nav ul.navbar-nav").first();
    const right = page.locator("#top_nav ul.navbar-nav").nth(1);
    const flag = (loc) => page.locator(`#top_nav a[data-locale="${loc}"]`);

    await d.say({ ja: "ログインすると、すべての画面の上にナビバーが表示されます。", en: "Once you are signed in, the navbar appears at the top of every screen." },
      { position: "bottom" });
    d.poster();
    await d.highlight(nav, { hold: 1400, mode: "ring" });

    await d.say({ ja: "左側のメニューから、概況・原料設定・原料供給・注文・注文票・入金へ移動します。",
                  en: "The menu on the left leads to the overview, settings, supplies, orders, order sheets and payments." });
    await d.highlight(menu, { hold: 1600 });

    await d.say({ ja: "右側のボタンで、ヘルプ・言語・アカウントを操作します。", en: "The buttons on the right handle help, language and your account." });
    await d.highlight(right, { hold: 1600 });

    const other = d.locale === "ja" ? "en" : "ja";
    await d.say({ ja: "国旗のボタンで表示言語を切り替えます。選んだ言語はブラウザーに記憶されます。",
                  en: "The flag buttons switch the display language. Your choice is remembered by the browser." },
      { target: flag(other) });
    await d.click(flag(other), { after: 1500 });
    await page.locator(".quick-look").waitFor();
    await d.click(flag(d.locale), { after: 1500 });
    await page.locator(".quick-look").waitFor();

    const profile = page.locator('#top_nav a[href*="users/edit"], #top_nav a[href$="/edit"]').last();
    await d.say({ ja: "人物アイコンはプロフィール、矢印アイコンはログアウトです。マウスを重ねると詳細が表示されます。",
                  en: "The person icon opens your profile and the arrow icon signs you out. Hover to see the details." });
    await d.hover(profile, { hold: 1800 });
    await d.hover(page.locator("#sign_out"), { hold: 1200 });

    const help = page.locator("#oroshi_help_button");
    await d.say({ ja: "「?」ボタンを押すと、いま開いている画面の説明ページが開きます。", en: "The “?” button opens the guide page for the screen you are on." },
      { target: help });
    await d.click(help, { after: 1800 });
    await d.say({ ja: "ヘルプセンターでは、操作手順を画面ごとに調べられます。", en: "The Help Center explains each screen step by step." });
    await d.pause(900);
  }
};
