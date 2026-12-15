# Oroshi User Guide — Style & Media Conventions

This file is the contract for everyone who writes or records for the user guide
(`docs/guide/`). The guide is **single-source Markdown**: the same files render on
GitHub and inside the app at `/help` (the in-app Help Center). Follow these rules
so both renderings stay correct.

## 1. Audience and voice

- **Readers are operators**, not developers: office and warehouse staff at a
  wholesale business, their managers, and the administrator who sets the system up.
  Never mention controllers, Turbo, Stimulus, params, routes, models, or SQL.
- **Japanese (`ja/`) is the primary language.** Write natural business Japanese in
  です・ます調. Prefer the exact Japanese UI term over katakana paraphrase.
- **English (`en/`) covers the same facts in the same structure.** It is not a
  word-for-word translation. Write plain, friendly US English in the second person
  and present tense ("Click **Save**. The order appears in the list.").
- Be **concrete and complete**: every field, button, tab, toggle, warning and
  side effect a user can meet on that screen. If a rule is enforced (validation,
  permission, "cannot delete after sending"), say so and say what the user sees.
- Prefer short paragraphs, numbered steps and tables over long prose.

## 2. UI labels must match the app exactly

- Copy every label from the locale files, never from memory:
  - Japanese: `config/locales/ja.yml`, `config/locales/ja/**`, `config/locales/oroshi.ja.yml`,
    `config/locales/oroshi.hints.ja.yml`, `config/locales/models.ja.yml`
  - English: the matching `en` files.
  - Also check the view (`app/views/**`) to see which key is actually rendered.
- Put UI labels in **bold**: `**保存**`, `**Save**`. Menu paths use `›`:
  `ナビバー › **注文記載**` / `Navbar › **Orders**`.
- Navbar labels (canonical): 概況 / **Overview**, 原料設定 / **Supply settings**,
  原料供給 / **Supplies**, 注文記載 / **Orders**, 注文明細 / **Order search**,
  入金 / **Payments**.
- Role names (canonical): 管理者 / Admin, VIPユーザー / VIP user, 従業員 / Employee,
  仕入先 / Supplier, 一般ユーザー / User. Describe what a role can actually do
  from the code (`app/policies/**`, `check_admin`/`check_vip` before_actions,
  `current_user.admin?`/`vip?` checks in views), not from marketing copy.
- If an English label is missing (the app falls back to Japanese), document the
  label the user really sees and note it in your report as a bug.

## 3. Page template

Every page has exactly one H1, then this skeleton (headings in the page language):

```markdown
# 注文の作成

1〜3文の要約：この画面で何ができ、業務のどこで使うか。

[![▶ 動画：注文を作成する](../assets/oroshi-guide/posters/creating-orders.ja.webp)](../assets/oroshi-guide/videos/creating-orders.ja.mp4)

- **開き方：** ナビバー › **注文記載** › 日付を選ぶ › **新規注文**
- **利用できるロール：** 管理者・VIPユーザー・従業員（[ロールと権限](roles.md)）
- **事前に必要な設定：** [卸先](buyers.md)・[商品](products.md)

## 画面の見かた
## 〇〇する（手順）
## 入力項目
## 注意点・よくある質問
## 関連ページ
```

English uses the same order: summary, video, then the bullets
**Where:** / **Who can use it:** / **Set up first:**, and sections such as
"Screen layout", "How to …", "Fields", "Tips and gotchas", "Related pages".

- Steps: numbered, one action per step, start with a verb, state the visible result
  ("**新規注文** をクリックします。注文フォームが開きます。").
- Field tables: `| 項目 | 説明 | 必須 | 例 |` / `| Field | What it means | Required | Example |`.
  Include defaults, formats, units (円, 個, kg, 箱), limits and validation messages.
- Keep the **heading structure parallel** between `ja/x.md` and `en/x.md`
  (same number and order of H2/H3).

## 4. Links

- Link pages with **relative paths in the same language folder**:
  `[注文テンプレート](order-templates.md)`, `[Order templates](order-templates.md)`.
- To link a heading, use GitHub's anchor rule: lowercase, drop punctuation
  (including Japanese 「」（）・、。：), spaces become `-`. Example:
  `## 注文を複製する（コピー）` → `creating-orders.md#注文を複製するコピー`.
  The integrity test checks every anchor, so prefer linking pages over headings.
- Never link to the app with absolute URLs; the Help Center adds "Open this
  screen" buttons from `guide.yml`.

## 5. Callouts

Use GitHub alerts (they render natively on GitHub and in the Help Center):

```markdown
> [!TIP]
> 便利な使い方。

> [!NOTE] / [!IMPORTANT] / [!WARNING] / [!CAUTION]
```

Use WARNING/CAUTION only for data loss, money, or irreversible actions.

## 6. Media

All media lives under `docs/guide/assets/oroshi-guide/` (served in-app as assets).

| Kind | Path | Notes |
|---|---|---|
| Video | `videos/<slug>.<locale>.mp4` | H.264, recorded by `docs/guide/tools/` |
| Poster | `posters/<slug>.<locale>.webp` | First meaningful frame of the video |
| Diagram | `diagrams/<name>.<locale>.svg` | Animated SVG (CSS keyframes, no JS) |
| Screenshot | `screenshots/<name>.<locale>.webp` | Optional, pipeline-generated |

- **Video embed** = a paragraph that is only a linked poster image pointing at the
  MP4 (see template). On GitHub it shows the poster; the Help Center turns it into
  a `<video>` player. One video per page, right after the summary.
- **Diagram embed**: `![説明文](../assets/oroshi-guide/diagrams/workflow.ja.svg)`.
- Alt text is required and must describe what is shown, in the page language.
- Each page's video slug is listed in `guide.yml` (`video:`). Do not invent new
  slugs; ask the guide owner to add them to the manifest.

## 7. Manifest (`docs/guide/guide.yml`)

`guide.yml` defines section order, page slugs, page icons, the screens each page
explains (used by the "?" help button), and the video slug. Page titles come from
each file's H1. A page exists only if it is in the manifest **and** has both
`ja/<slug>.md` and `en/<slug>.md`.

## 8. Accuracy checklist (before you hand in a page)

- [ ] Every label is copied from the locale files and appears in the rendered view.
- [ ] Every permission statement is traced to a policy, controller filter, or view check.
- [ ] Every validation/limit is traced to a model or form.
- [ ] Steps were followed in the code path end to end (view → controller → model).
- [ ] `ja` and `en` pages have the same sections and facts.
- [ ] Links are relative, point to pages in the manifest, and anchors exist.
- [ ] No developer jargon; no invented features.
