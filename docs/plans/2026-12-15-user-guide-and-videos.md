# User Guide, Help Center & Motion Graphics — Plan

**Date:** 2026-12-15 · **Branch:** `feat/user-guide` (engine) and `feat/user-guide` (oroshi-moab)

## Why

Oroshi has ~13k lines of developer docs and **no end-user documentation**. Operators
learn by clicking around. The demo at oroshi.moab.jp is the first deployment, so the
guide must be visible there, accurate for the real screens, and in both Japanese and
English.

## Goals

1. A detailed bilingual (ja primary, en parity) usage guide covering every function.
2. Readable on GitHub **and** inside the app (Help Center at `/help`, contextual "?" button).
3. Short screen-recorded tutorials for every major workflow, in both UI languages, plus
   animated SVG diagrams for the big-picture flows.
4. Finish unfinished work found in the audit (below) and verify everything in oroshi-moab.

## Non-goals

- No redesign of existing screens; only fixes found while documenting.
- No production deploy without the owner's confirmation.
- No renaming of roles (the `claude/replace-vip-managerial` branch stays a decision for the owner).

## Approaches considered

| Approach | Trade-off | Verdict |
|---|---|---|
| ERB views + i18n YAML (Feb `claude/comprehensive-site-documentation` branch) | Rails-native but prose-in-YAML is painful, unreadable on GitHub, content was thin | Replaced; ideas reused |
| Separate static site (VitePress/Hugo) on GitHub Pages | Pretty, but another toolchain + deploy, not in-app, Actions budget is tight | Rejected |
| **Single-source Markdown rendered by commonmarker in a Help Center** | GitHub-native reading, in-app search/nav/video, one source per language | **Chosen** |

commonmarker 3.x ships precompiled native gems for Ruby `>= 3.2, < 4.1` on
x86_64-linux / aarch64-linux / arm64-darwin and is GitHub's own GFM engine (comrak),
so heading anchors and `> [!TIP]` alerts match GitHub exactly.

## Architecture

- `docs/guide/guide.yml` — manifest (sections, pages, screens → page, video slugs).
- `docs/guide/{ja,en}/<slug>.md` — content (see `docs/guide/STYLE.md`).
- `docs/guide/assets/oroshi-guide/{videos,posters,diagrams,screenshots}` — media,
  added to the asset load path so Propshaft serves and fingerprints it.
- `Oroshi::Guide` (lib) — loads manifest + markdown, renders with commonmarker,
  rewrites links/media, builds TOC and a search index; memoized per file mtime.
- `Oroshi::HelpController` — `/help`, `/help/:slug`, `/help/search`; `Oroshi.configuration.public_help`
  lets a host app expose the guide without sign-in (oroshi-moab turns it on).
- Navbar "?" button → page for the current screen via the manifest `screens`.
- `docs/guide/tools/` — Playwright recorder (overlay cursor, ripples, spotlight,
  captions, title/end cards) + ffmpeg transcode; records JA and EN UI per tour.

## Work streams (parallel, disjoint file ownership; only the orchestrator commits)

| Stream | Owner | Files |
|---|---|---|
| A. Help Center infrastructure | agent | `lib/oroshi/guide*`, help controller/views/helpers/JS/SCSS, routes, engine.rb, gemspec, navbar help button + language picker, tests |
| B1–B7. Guide content (ja+en) | 7 agents | `docs/guide/{ja,en}/<assigned slugs>.md` only |
| C. Video pipeline + tours | agent(s) | `docs/guide/tools/**`, `docs/guide/assets/oroshi-guide/{videos,posters}` |
| D. Unfinished work | agent | WIP search forms, locale persistence, Feb frontend PRD, E2E teardown, merge test branch |
| E. Animated diagrams | agent | `docs/guide/assets/oroshi-guide/diagrams/**` |
| F. oroshi-moab integration | orchestrator | Gemfile.lock, public help, landing link, AGENTS.md, demo role copy |
| G. Audit | reviewer agents | read-only review → fixes routed back |

## Audit findings that seeded stream D

- Uncommitted WIP: search forms restyle + missing `flatpickr` Stimulus controller
  (date pickers on 注文明細/入金検索 were inert on master) + adjustment-type seeds.
- Language picker sets `I18n.locale` for one request only (no cookie/session), and
  `<html lang="ja">` is hard-coded.
- `tasks/prd-frontend-fixes-engine.md` (8 stories) — verify each, finish the rest.
- `test/sandbox_e2e_test.rb` teardown errors on Chrome ≥150 (does not load the
  existing `test/support/capybara_chrome_reset_fix.rb`).
- Unmerged: `improve/material-buyer-category-tests` (merge), `claude/plan-export-formats`
  (superseded by Typst dashboard exports in #31), `claude/comprehensive-site-documentation`
  (superseded by this plan), `claude/replace-vip-managerial` (owner decision),
  `cve/cvewatch-20261025` (lockfile; re-check against current lock).
- `tasks/prd-demo-user-switch-moab.md` — already implemented in oroshi-moab (`DemoController`).

## Definition of done

- Every manifest page exists in ja and en, passes the integrity test (files, H1,
  links, anchors, media), and was reviewed against the running app.
- Every manifest video exists for ja and en with a poster; plays in the Help Center.
- Engine test suite, rubocop, brakeman green; oroshi-moab tests green with the new engine.
- Help Center verified in a browser in oroshi-moab (`/app/help`) in both languages.
