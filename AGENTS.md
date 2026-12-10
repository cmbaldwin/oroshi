# Oroshi - Rails Engine Development Guide

**Repository:** https://github.com/cmbaldwin/oroshi
**Type:** Rails Engine Gem for wholesale order management
**Rails:** 8.1.1 | **Ruby:** 4.0.0

## Project Overview

Oroshi is a Rails engine gem providing a complete wholesale order management system. It's designed to be mounted into parent Rails applications with minimal configuration, following patterns established by successful gems like Solidus and Spree.

### Key Characteristics

- **Opinionated & Complete**: Works out-of-box with sensible defaults
- **Japanese-First**: All UI, i18n, and documentation in Japanese
- **Modern Rails 8**: Uses Solid Queue, Solid Cache, Solid Cable
- **Well-Tested**: 617 test examples with comprehensive coverage
- **Generated Sandbox**: Full demo app for testing and development

## Build & Run

### Development Setup

```bash
# Install dependencies
bundle install

# Set up databases
bin/rails db:create db:migrate

# Load Solid schemas
bin/rails db:schema:load:queue
bin/rails db:schema:load:cache
bin/rails db:schema:load:cable

# Start development server (not used for gem development)
./bin/dev
```

### Claude Code on the Web

For cloud-based development with automatic environment setup, use [Claude Code on the web](https://claude.ai/code):

**Quick Start:**
1. Visit [claude.ai/code](https://claude.ai/code)
2. Connect your GitHub account
3. Select the `cmbaldwin/oroshi` repository
4. Create or select the "Oroshi Development" environment
5. Submit your task - Ruby 4.0.0, dependencies, and databases are automatically configured

**Key Features:**
- ✅ Automatic Ruby 4.0.0 installation via rbenv
- ✅ Auto-configured PostgreSQL with 4 databases
- ✅ Dependency installation (bundle install)
- ✅ Schema loading and migrations
- ✅ Isolated VM per session
- ✅ Run tasks in parallel
- ✅ Move sessions between web and terminal

See [docs/CLAUDE_WEB_SETUP.md](docs/CLAUDE_WEB_SETUP.md) for complete setup instructions.

### Sandbox Application

The recommended way to develop and test Oroshi is using the generated sandbox:

```bash
# Generate sandbox application
bin/sandbox

# Start the sandbox
cd sandbox
bin/dev

# Visit: http://localhost:3000
# Sign in: admin@oroshi.local / password123
```

**Sandbox Commands:**

```bash
bin/sandbox              # Create sandbox (default)
bin/sandbox reset        # Destroy and recreate
bin/sandbox destroy      # Remove sandbox
bin/sandbox help         # Show all commands

# Use different database
DB=mysql bin/sandbox     # Create with MySQL instead of PostgreSQL
```

The sandbox is generated on-demand (not committed) following the Solidus pattern. See [docs/SANDBOX_TESTING.md](docs/SANDBOX_TESTING.md) for details.

#### How Sandbox Creation Works

The sandbox script (`bin/sandbox`) orchestrates a complex process to create a working Rails app with Oroshi mounted. Key implementation details:

1. **Temporary Directory Creation**: Creates Rails app in `/tmp/oroshi_sandbox_*` first, then moves to `sandbox/` to avoid Rails-within-Rails error
2. **CSS Processing Setup**: Automatically adds `dartsass-rails` and `bootstrap` gems, runs `dartsass:install`, creates proper `application.scss` with all Oroshi engine imports, fixes `Procfile.dev` to run both `tailwindcss:watch` and `dartsass:watch` with unique process names, and builds initial CSS
3. **Layout Removal**: Deletes the generated `app/views/layouts/application.html.erb` so the sandbox uses the engine's layout instead of creating conflicts
4. **Conditional Gem Initializers**: All gem-specific initializers (Carmen, Devise, SimpleForm, Resend, Bullet) wrapped in `if defined?(GemName)` checks to prevent errors during database creation
5. **Schema Loading vs Migration**: Uses `db:schema:load` instead of `db:migrate` to avoid executing migration code that references Oroshi:: models before they're initialized
6. **Two-Stage User Model**: Creates minimal `User < ApplicationRecord` first, then replaces with full Devise-enabled version after database setup to avoid initialization timing issues
7. **Explicit Error Handling**: Script uses `set -e -u -o pipefail` for proper error propagation in bash
8. **Direct File Operations**: Copies schema files and migrations directly instead of using Rails tasks to avoid initialization conflicts
9. **Port Isolation**: Server runs on port 3000 by default
10. **E2E Test Integration**: `rake sandbox:test` creates sandbox, runs browser-based journeys, verifies functionality, then destroys sandbox (takes 2-3 minutes)

**Critical Gotchas:**

- Never run `rails new` from within a Rails directory (will fail)
- Don't assume gems are fully loaded during `db:create` or `db:migrate`
- Migration execution can trigger model code before initializers run
- Exit code 0 doesn't guarantee success if intermediate commands fail silently
- Sandbox MUST NOT have `app/views/layouts/application.html.erb` as it overrides the engine's layout when the engine is mounted at root
- Rails `--css=tailwind` only adds Tailwind; dartsass-rails must be added separately for SCSS compilation

### Demo Data & Onboarding

The sandbox automatically seeds comprehensive demo data to provide a realistic working environment.

#### Demo Data System

**Location**: `db/seeds/demo_data.rb` - 600+ line comprehensive seed file

**What it creates**:

- Company settings (Japanese business info)
- Supply chain: 3 reception times, 2 supplier orgs, 3 suppliers, 3 supply types with variations
- Sales: 4 buyers (markets + restaurants), 3 products with 4 variations, 3 production zones
- Shipping: 3 receptacle sizes, 2 shipping orgs, 3 shipping methods
- Orders: 4 categories, 2 templates, ~50+ sample orders (past 2 weeks + next 7 days)
- Onboarding progress records for all users

**Manual usage** (from sandbox or parent app):

```bash
DEMO_DATA=true bin/rails db:seed
```

The sandbox script automatically runs this during creation.

#### User Onboarding Flow

**When onboarding appears**:

- User has `onboarding_progress` record (auto-created on first visit to onboarding)
- Onboarding is NOT completed (`completed_at` is nil)
- Onboarding is NOT dismissed (`checklist_dismissed_at` is nil)
- Checklist shows in navbar dropdown with incomplete step count

**Default behavior in sandbox**:

- Admin users: onboarding marked as "skipped" (they have demo data)
- Non-admin users: onboarding enabled, can see full UI and checklist

**Onboarding steps** (13 total in 4 phases):

1. Foundation: company_info, supply_reception_time
2. Supply chain: supplier_organization, supplier, supply_type, supply_type_variation
3. Sales: buyer, product, product_variation
4. Shipping: shipping_organization, shipping_method, shipping_receptacle, order_category

**Checklist location**: Navbar dropdown (shows incomplete count badge)

**How it works**:

- `OnboardingProgress` model tracks `completed_steps` (JSON array)
- Each step validates actual data exists in database (not just completion flag)
- `data_exists_for_step?` method checks if records exist for each step
- When all steps complete, `completed_at` is set and checklist disappears

**Troubleshooting**:

- If onboarding doesn't appear: Check user has `onboarding_progress` record
- If steps show incomplete with data: Run demo seeds to populate all models
- To reset onboarding: `user.onboarding_progress.update(skipped_at: nil, completed_at: nil, checklist_dismissed_at: nil)`
- To skip onboarding: Visit onboarding page and click "Skip for now"

See `db/seeds/README.md` for complete demo data documentation.

### Testing

```bash
# Run specific test files (recommended for speed)
bin/rails test test/models/oroshi/product_test.rb
bin/rails test test/controllers/oroshi/dashboard_controller_test.rb

# Run tests for a directory
bin/rails test test/models/

# Run all tests
bin/rails test

# Run sandbox E2E test (creates sandbox, tests it, destroys it)
rake sandbox:test
```

**Testing Requirements:**

- This project uses **Test::Unit** (NOT RSpec)
- Write tests for ALL new features
- Tests go in `test/` directory mirroring `app/` structure
- Factories in `test/factories/` using FactoryBot
- All tests must pass before committing code

**Test Categories:**

- Model tests: associations, validations, public methods
- Controller tests: actions, authentication, redirects, flash messages
- Integration tests: multi-step workflows
- System tests: browser-based user journeys
- E2E tests: complete sandbox lifecycle

### Quality Checks

```bash
# Run linting
bundle exec rubocop --parallel

# Run security scanner
bundle exec brakeman --no-pager

# Run secret scanning
gitleaks detect --source . --log-level info
```

## Technology Stack

- **Rails**: 8.1.1 (Ruby 4.0.0)
- **Database**: PostgreSQL 16 (4 separate databases)
- **Background Jobs**: Solid Queue (NOT Sidekiq)
- **Caching**: Solid Cache (PostgreSQL-backed)
- **Cable**: Solid Cable (PostgreSQL-backed)
- **Assets**: Propshaft + importmap (NO Webpack/Sprockets)
- **CSS**: Tailwind CSS + Bootstrap 5
- **Frontend**: Turbo + Stimulus
- **Testing**: Test::Unit + FactoryBot + Capybara
- **Authentication**: Devise (included in gem)
- **PDF Generation**: Typst via the `typst` gem (precompiled native, no system binary)

## Architecture

### Multi-Database Setup

Oroshi uses 4 PostgreSQL databases:

1. **oroshi_production** - Main application data (41 tables)
2. **oroshi_production_queue** - Solid Queue jobs
3. **oroshi_production_cache** - Solid Cache entries
4. **oroshi_production_cable** - Solid Cable messages

**Schema files:**

- `db/schema.rb` - Main schema
- `db/queue_schema.rb` - Queue schema
- `db/cache_schema.rb` - Cache schema
- `db/cable_schema.rb` - Cable schema

**Development database names:**

- `oroshi_development`
- `oroshi_development_queue`
- `oroshi_development_cache`
- `oroshi_development_cable`

### Engine Structure

```
oroshi/
├── lib/
│   ├── oroshi.rb                    # Main loader
│   ├── oroshi/
│   │   ├── engine.rb                # Rails::Engine (loads Solid gems first)
│   │   ├── configuration.rb         # Configuration DSL
│   │   ├── version.rb               # Gem version
│   │   └── fonts.rb                 # Font path helpers
│   ├── generators/oroshi/
│   │   └── install_generator.rb    # Main installer
│   ├── printables/                  # PDF generation
│   └── tasks/                       # Rake tasks
├── app/                             # Engine application
│   ├── models/oroshi/              # 44 models
│   ├── controllers/oroshi/         # 37 controllers
│   ├── views/oroshi/               # All views
│   ├── jobs/oroshi/                # 5 background jobs
│   ├── assets/                     # CSS, JS, images, fonts
│   └── helpers/oroshi/             # Helpers
├── db/
│   └── migrate/                    # All migrations (timestamped)
├── config/
│   ├── routes.rb                   # Engine routes
│   ├── locales/                    # Japanese i18n (21 files)
│   └── recurring.yml               # Solid Queue recurring tasks
├── test/                           # Test suite
│   ├── dummy/                      # Minimal test app
│   └── [models, controllers, integration, system]
└── sandbox/                        # Generated demo app (not committed)
```

### Namespace Isolation

- All models: `Oroshi::Order`, `Oroshi::Buyer`, etc.
- All tables: `oroshi_orders`, `oroshi_buyers`, etc.
- Engine uses `isolate_namespace Oroshi`
- User model: `User` (NOT namespaced - application-level)

## Critical Patterns

### 1. Solid Gems Loading Order (CRITICAL)

**IMPORTANT:** Solid gems MUST load before Rails configuration:

```ruby
# lib/oroshi/engine.rb
# MUST be first lines - load BEFORE Rails.application.configure
require 'solid_queue'
require 'solid_cache'
require 'solid_cable'

module Oroshi
  class Engine < ::Rails::Engine
    isolate_namespace Oroshi
    # ... rest of configuration
  end
end
```

Without explicit requires, `connected_to` will fail because Railties haven't registered the database shards.

### 2. Background Jobs (Solid Queue)

**CRITICAL**: Use Solid Queue, NOT Sidekiq

```ruby
# Good - Namespaced job
class Oroshi::MyJob < ApplicationJob
  queue_as :default

  def perform(arg)
    # Job logic
  end
end

# Enqueue
Oroshi::MyJob.perform_later(arg)
```

Start workers in development: `bin/jobs` (included in `./bin/dev`)

### 3. Asset Pipeline

Uses **Propshaft + importmap** (NOT Webpack/Sprockets):

- JavaScript: `app/javascript/` with importmap
- CSS: `app/assets/stylesheets/` with Tailwind
- Fonts: `app/assets/fonts/` (14MB Japanese fonts)
- No node_modules bundling in production

Add JS dependencies:

```bash
bin/importmap pin package-name  # NOT npm install
```

### 4. PDF Generation (Typst)

Documents are Typst templates in `app/views/oroshi/typst/` (`theme.typ` is the shared design
system: page frame, type scale, tables, yen formatting). Ruby classes in `lib/oroshi/documents/`
gather data and render it:

```ruby
Oroshi::Documents::OrderDocument.new(date, "shipping_chart", shipping_organization_id, nil, {}, paper: :b4).render
Oroshi::Documents::Invoice.new(start_date, end_date, supplier_organization: id, invoice_format: "supplier",
                               layout: "standard", password: "secret", paper: :a4).render
Oroshi::Documents::SupplyCheck.new(date, subregion_ids, reception_time_ids, paper: :a4).render

# Low level: data goes in as JSON via sys.inputs, never interpolated into Typst source
Oroshi::TypstRenderer.render("shipping_slips", data: { ... }, paper: :b4, orientation: :portrait) # => PDF bytes
```

- Paper: `:a4` or `:b4` (JIS B4). Defaults: shipping chart/list B4 landscape, slips/invoices/supply check A4 portrait.
- Fonts come from `app/assets/fonts` (`Oroshi::Fonts.font_path`); system fonts are ignored.
- Password-protected invoices are encrypted with the `qpdf` CLI (`Oroshi::PdfEncryptor`), which must be installed on the host.

### 5. Configuration DSL

Parent applications configure Oroshi in `config/application.rb`:

```ruby
# config/application.rb
Oroshi.configure do |config|
  config.time_zone = "Asia/Tokyo"
  config.locale = :ja
  config.domain = ENV.fetch("DOMAIN", "localhost")
end

### 6. Engine Isolation & Routing (CRITICAL)

Oroshi uses the **single route file pattern** standard for Rails engines. This is a critical architectural decision that ensures proper engine isolation and prevents route conflicts.

**Route File Structure:**
```
config/routes.rb                    # Engine routes ONLY (Oroshi::Engine.routes.draw)
test/dummy/config/routes.rb         # Test app routes (mounts engine + Devise)
sandbox/config/routes.rb            # Generated sandbox routes (mounts engine)
```

**CRITICAL RULE:** The engine's `config/routes.rb` MUST only contain `Oroshi::Engine.routes.draw`, never `Rails.application.routes.draw`. Using `Rails.application.routes.draw` in an engine causes route conflicts and breaks asset loading.

```ruby
# config/routes.rb - CORRECT
Oroshi::Engine.routes.draw do
  root to: "dashboard#index"
  # ... all engine routes
end

# config/routes.rb - WRONG (causes conflicts)
Rails.application.routes.draw do  # <-- NEVER use this in engine
  # ...
end
```

**Parent Application Setup:**
Parent apps mount the engine and provide required routes:
```ruby
# Parent app's config/routes.rb
Rails.application.routes.draw do
  devise_for :users                           # Required: Devise routes
  mount Oroshi::Engine, at: "/oroshi"         # Mount engine at chosen path
  root "home#index"                           # Required: for main_app.root_path
end
```

**Route Helper Context:**

| From | Engine Routes | Parent App Routes |
|------|---------------|-------------------|
| Engine views | `oroshi_orders_path` | `main_app.root_path` |
| Parent views | `oroshi.orders_path` | `root_path` |

**1. Accessing Host Routes (Devise, etc.) from Engine Views:**
You MUST use `main_app` prefix:
```erb
<%= link_to "Login", main_app.new_user_session_path %>
```

**2. Accessing Engine Routes from Host Views:**
Host apps must include engine helpers manually if `mount` isn't enough for direct access in controllers:
```ruby
# ApplicationController
helper Oroshi::Engine.routes.url_helpers
```

**3. Callbacks:**
Use `raise: false` when skipping callbacks that might not verify in all contexts (e.g. Sandbox vs Monolith):
```ruby
skip_before_action :authenticate_user!, raise: false
```

**4. Parent App Requirements:**
- MUST provide Devise routes (`devise_for :users`)
- MUST define a root route if engine uses `main_app.root_path`
- MUST NOT define routes that conflict with engine routes
```

## Internationalization (i18n)

### Language Priority

Oroshi is a **Japanese-first application**. All user-facing text must:

1. **Use Japanese as the primary language** - All UI text, buttons, labels, messages in Japanese
2. **Use `t()` helper with locale files** - Never hardcode strings in views or controllers
3. **Avoid mixed languages** - Do not mix English and Japanese in the same context

### Required Practices

```ruby
# ✅ CORRECT - Use t() with locale key
<%= t('oroshi.buttons.skip') %>
<%= t('.title') %>  # Lazy lookup in views

# ❌ WRONG - Hardcoded English
"Skip for now"
"Back"
"Next"

# ❌ WRONG - Mixed languages
"セットアップを Skip"
```

### Locale File Structure

```
config/locales/
├── ja.yml                    # Main Japanese translations
├── en.yml                    # English translations (secondary)
├── oroshi.ja.yml            # Oroshi-specific Japanese
├── oroshi.hints.ja.yml      # Form hints in Japanese
└── models.ja.yml            # ActiveRecord model translations
```

### Translation Keys Convention

```yaml
ja:
  oroshi:
    common:
      buttons:
        save: "保存"
        cancel: "キャンセル"
        back: "戻る"
        next: "次へ"
        skip: "スキップ"
      confirmations:
        are_you_sure: "よろしいですか？"
    onboarding:
      buttons:
        skip_for_now: "今はスキップ"
      messages:
        skip_confirm: "オンボーディングをスキップしますか？"
```

### When Adding New UI Text

1. Add the Japanese translation to the appropriate locale file first
2. Use the `t()` helper in the view/controller
3. Never commit hardcoded strings in user-facing code

## Recurring Tasks

Oroshi uses Solid Queue's recurring task scheduler. Tasks are defined in `config/recurring.yml`:

```yaml
production:
  mail_check_and_send:
    class: Oroshi::MailerJob
    schedule: every 10 minutes

  # Add other recurring tasks here
```

### Important Notes

- All recurring tasks should use job classes (not `command` eval)
- Specify timezone explicitly: `every 1 day at 12:00 Asia/Tokyo`
- Jobs are timezone-aware (application timezone: Asia/Tokyo)

## Timezone Configuration

**Server:** UTC (recommended for Docker containers)
**Rails Application:** Asia/Tokyo

Rails automatically converts times between UTC (database) and Asia/Tokyo (application):

```ruby
# config/application.rb
config.time_zone = "Asia/Tokyo"
config.active_record.default_timezone = :utc
```

## Knowledge Management & Search

### QMD - Semantic Documentation Search

Oroshi uses **qmd** (Query MarkDown) for fast, semantic search across all project documentation. This is the **most efficient way** to find information in the codebase when you need to understand patterns, conventions, or past decisions.

**Why use qmd instead of grep/Glob:**

- **Semantic search** - Finds conceptually related content, not just exact keyword matches
- **Lightning fast** - Vector embeddings enable instant searches across all docs
- **Context-aware** - Returns ranked results with relevance scores
- **Low overhead** - Searches indexed content without file I/O on every query

### When to Use QMD

**✅ USE QMD for:**

- Understanding architectural patterns ("How does Solid Queue integrate?")
- Finding past solutions ("How did we handle timezone issues?")
- Learning conventions ("What's the i18n pattern for buttons?")
- Researching implementation approaches ("How does sandbox creation work?")
- Discovering related documentation ("What deployment gotchas exist?")
- Cross-referencing decisions across multiple docs

**❌ DON'T USE QMD for:**

- Finding specific code files (use `Glob` for file patterns)
- Searching code by class/method name (use `Grep` for exact matches)
- Finding todos or fixmes in code (use `Grep`)
- Locating specific file paths (use file navigation tools)

**Rule of thumb:** Use qmd for **conceptual/architectural questions**, use Grep/Glob for **code location tasks**.

### Setup & Configuration

**Collections configured:**

```bash
# oroshi collection (this project)
qmd://oroshi/
  Path: /Users/cody/Dev/oroshi
  Pattern: **/*.md
  Files: 26 markdown files
  Includes: CLAUDE.md, README.md, docs/**/*.md

# oroshi-moab collection (parent application)
qmd://oroshi-moab/
  Path: /Users/cody/Dev/oroshi-moab
  Pattern: **/*.md
  Files: 18 markdown files
```

**Initial setup was:**

```bash
# Install qmd
bun install -g https://github.com/tobi/qmd

# Add collections
qmd collection add /Users/cody/Dev/oroshi --name oroshi --mask "**/*.md"
qmd collection add /Users/cody/Dev/oroshi-moab --name oroshi-moab --mask "**/*.md"

# Build vector embeddings (only needed once)
qmd embed
```

### Using QMD with Claude Code

**In Claude Code CLI - Automatic invocation:**

I will automatically use the `/qmd` skill when you ask conceptual questions:

```
You: "How do we handle Japanese fonts in PDFs?"
→ I use /qmd to search and find lib/oroshi/fonts.rb documentation

You: "What's the pattern for i18n button translations?"
→ I search qmd for i18n conventions and locale file structure

You: "How does the sandbox script avoid Rails-in-Rails errors?"
→ I query qmd for sandbox architecture details
```

**Manual invocation:**

```bash
# Via Claude Code
/qmd search "your semantic query here"
/qmd search "solid queue configuration" --collection oroshi

# Direct CLI usage
qmd search "sandbox architecture"
qmd search "deployment patterns" --collection oroshi-moab
qmd search "devise integration" --limit 5
```

### Best Practices

**1. Write semantic queries, not keywords:**
```bash
# ✅ Good - Describes what you want to know
qmd search "how to configure background jobs with solid queue"
qmd search "patterns for testing engine isolation"

# ❌ Less effective - Just keywords
qmd search "solid queue"
qmd search "testing"
```

**2. Scope searches when you know the source:**
```bash
# Search only oroshi engine docs
qmd search "engine routing patterns" --collection oroshi

# Search only parent app docs
qmd search "production deployment" --collection oroshi-moab
```

**3. Use qmd for "why" and "how", not "where":**

```bash
# ✅ Good qmd usage
"Why do we load Solid gems before Rails configuration?"
"How does the sandbox handle gem initialization order?"

# ❌ Better with Grep/Glob
"Where is the Order model defined?"
"Find all controllers in the checkout flow"
```

**4. Combine qmd with code tools:**

```bash
# Step 1: Understand the pattern (qmd)
qmd search "how to write printables with japanese fonts"

# Step 2: Find existing examples (Grep)
grep -r "class.*Printable" lib/printables/

# Step 3: Implement using discovered patterns
```

### Maintaining the Index

**When to re-index:**

- After adding new markdown documentation
- After major updates to CLAUDE.md or README.md
- Weekly maintenance for active documentation

**Re-indexing:**

```bash
# Quick re-index (only changed files)
qmd embed

# Full re-index (if embeddings seem stale)
qmd collection remove oroshi
qmd collection add /Users/cody/Dev/oroshi --name oroshi --mask "**/*.md"
qmd embed
```

**Collection status:**

```bash
# Check what's indexed
qmd collection list

# View collection details
qmd collection info oroshi
```

### Search Examples for Common Tasks

**Understanding Architecture:**

```bash
qmd search "how does multi-database setup work?"
qmd search "engine isolation and namespacing patterns"
qmd search "solid queue worker configuration"
```

**Finding Conventions:**

```bash
qmd search "japanese translation file structure"
qmd search "test organization patterns"
qmd search "git commit message format"
```

**Solving Problems:**

```bash
qmd search "sandbox creation fails with gem errors"
qmd search "turbo streams not updating in production"
qmd search "zeitwerk autoloading issues"
```

**Learning Workflows:**

```bash
qmd search "how to add a new background job"
qmd search "testing patterns for controllers"
qmd search "deployment checklist for parent apps"
```

### Performance Notes

- **First search**: ~500ms (loads model into memory)
- **Subsequent searches**: ~50-100ms (model cached)
- **Index size**: ~328MB embedding model + ~2MB index data
- **Embedding generation**: ~22s for 44 documents (one-time cost)

### QMD Troubleshooting

**"Collection not found" error:**

```bash
qmd collection list  # Verify collection exists
qmd collection add /Users/cody/Dev/oroshi --name oroshi --mask "**/*.md"
```

**Stale results (missing recent docs):**

```bash
qmd embed  # Re-run embedding generation
```

**Slow searches:**

```bash
# First search is always slower (loading model)
# If all searches are slow, check:
ls -lh ~/.cache/qmd/models/  # Verify model downloaded
```

## Common Gotchas

1. **Solid Queue Configuration**: Ensure `config/recurring.yml` exists and is properly configured
2. **Multiple Databases**: Migrations go to main DB by default; use specific connection for queue/cache/cable
3. **Engine.rb**: Must explicitly require solid-\* gems at the top before configuration
4. **importmap**: Use `bin/importmap pin` to add JS dependencies, not npm install
5. **User Model**: NOT namespaced under Oroshi (application-level model)
6. **Bootsnap**: Optional dependency, must handle gracefully in generated apps
7. **Japanese Fonts**: 14MB font files must be included in gem, use `Oroshi::Fonts` helper
8. **Sandbox Creation**: Never run `rails new` from within a Rails directory (use temp dir first)
9. **Gem Initialization Order**: Wrap gem configs in `if defined?(GemName)` to avoid db:create/migrate errors
10. **Migration Execution**: Use `db:schema:load` for demo apps to avoid loading models during migration
11. **Exit Code ≠ Success**: In bash scripts, intermediate command failures may not propagate without `set -e -u -o pipefail`
12. **`connects_to` configuration**: Parent apps MUST set `config.solid_queue.connects_to = { database: { writing: :queue } }` in `production.rb`. Without it, Solid Queue connects to the primary DB and crashes. Solid Cache uses `config/cache.yml` (`database: cache`) and Solid Cable uses `config/cable.yml` (`connects_to`). Do NOT set these in the engine — only in the parent app.
13. **Zeitwerk vs Generators**: The engine adds `lib/` to autoload paths but MUST exclude `lib/generators/` and `lib/tasks/` via `Rails.autoloaders.main.ignore()` — generators follow Rails naming, not Zeitwerk conventions.
14. **Gemfile conditional logic**: Do NOT use `if ENV["DOCKER_BUILD"]` conditionals in the Gemfile for switching between path and git sources. This causes lockfile mismatches. Use Kamal hooks to swap the source at deploy time instead.
15. **Platform lockfile**: When deploying from arm64 (Apple Silicon) to amd64 servers, run `bundle lock --add-platform x86_64-linux` and commit the lockfile.
16. **Sandbox CSS Compilation**: The sandbox needs both `dartsass-rails` AND `tailwindcss-rails`. Rails' `--css=tailwind` only adds Tailwind. The `bin/sandbox` script now automatically adds dartsass-rails, bootstrap gem, configures dartsass, creates proper application.scss, fixes Procfile.dev, and removes the sandbox's application.html.erb layout so the engine's layout is used.
17. **Engine Layout Portability**: Engine layouts should use `respond_to?` checks before calling methods that only exist in specific parent apps. Example: `current_user.respond_to?(:demo_account?) && current_user.demo_account?` instead of just `current_user.demo_account?`. This prevents errors when the engine is used in different parent applications.
18. **Unused CSS Dependencies**: After switching UI frameworks (e.g., from ultimate_turbo_modal to native `<dialog>` elements), remove the old CSS imports from `app/assets/stylesheets/application.scss`. The compiled CSS can be stale even after restarting dartsass:watch - use `bin/rails dartsass:clobber && bin/rails dartsass:build` to force a clean rebuild.

## Troubleshooting

### Solid Queue Not Starting

**Symptoms:** Worker container starts but no job processing

**Diagnosis:**

```bash
# Check worker logs
bin/rails runner 'puts SolidQueue::Process.all.pluck(:name, :state)'

# Verify queue database has tables
bin/rails dbconsole -d queue
\dt
```

**Solutions:**

1. Check recurring.yml is valid YAML
2. Verify queue database has tables
3. Manually load queue schema: `bin/rails db:schema:load:queue`
4. Check logs for Railtie loading errors

### Turbo Streams Not Working

**Symptoms:** Real-time updates not appearing, WebSocket errors

**Solutions:**

1. Verify `lib/oroshi/engine.rb` has explicit `require 'solid_cable'` at top
2. Check cable database exists and has tables
3. Look for "No unique index found for id" errors in logs
4. Manually load cable schema if needed

### Database Connection Issues

**Symptoms:** App fails to connect to database

**Solutions:**

1. Verify all 4 databases exist (main, queue, cache, cable)
2. Check `config/database.yml` matches database names
3. Ensure environment variables are set correctly

### Sandbox Creation Fails

**Error:** `Can't initialize a new Rails application within the directory of another`

**Cause:** Running `rails new sandbox` from within a Rails engine or parent Rails app.

**Solution:** This is now handled automatically by the sandbox script. It creates the Rails app in a temp directory first (`/tmp/oroshi_sandbox_*`), then moves it to `sandbox/` in the project root.

---

**Error:** `uninitialized constant Carmen` (or Devise, SimpleForm, Resend, Bullet)

**Cause:** Gem initializers trying to configure gems during `db:create` or `db:migrate` before gems are fully loaded.

**Solution:** All gem-specific initializers are now wrapped in conditional checks:

```ruby
# config/initializers/carmen.rb
if defined?(Carmen)
  # configuration here
end
```

---

**Error:** `undefined method 'devise' for class User`

**Cause:** Migrations calling `User.all.update_all` before Devise is loaded on the User model.

**Solution:** The sandbox script creates a minimal User model first, then replaces it with the full Devise-enabled version after database setup.

---

**Error:** `Migrations are pending. To resolve this issue, run: bin/rails db:migrate RAILS_ENV=development`

**Cause:** Using `db:migrate` which tries to execute migration code that references Oroshi:: models before engine initialization completes.

**Solution:** The sandbox script uses `db:schema:load` instead, which loads the schema structure without executing migration code.

---

**Debugging Sandbox Issues:**

1. Check Rails is installed: `rails -v`
2. Verify PostgreSQL/MySQL is running
3. Check disk space available
4. Run manually with debug: `bash -x bin/sandbox`
5. Check for initialization order issues in `log/development.log`
6. Verify all conditional initializers have `if defined?(GemName)` wrappers

## Ralph - Autonomous Development Workflow

### Overview

Ralph is an autonomous AI development agent that incrementally implements features from Product Requirements Documents (PRDs) stored in `.ralph/prd.json`.

### Quick Start

1. **Review Current Tasks:**

   ```bash
   cat .ralph/prd.json | jq '.userStories[] | select(.passes == false) | {id, title, priority}'
   ```

2. **Start Working:**
   Open VS Code and invoke Copilot Chat. Ralph will automatically:

   - Read `prd.json` for incomplete tasks
   - Read `progress.txt` for learnings from previous work
   - Select the highest-priority incomplete story
   - Implement it completely
   - Run quality checks (rubocop + tests)
   - Commit if all checks pass
   - Update prd.json and progress.txt

3. **Monitor Progress:**

   ```bash
   # View completed stories
   cat .ralph/prd.json | jq '.userStories[] | select(.passes == true) | .title'

   # View recent learnings
   tail -n 50 .ralph/progress.txt
   ```

### Ralph's Custom Instructions

Ralph operates according to custom instructions defined in:

- `.github/copilot-instructions.md` - Main Ralph instructions (workspace-wide)
- `CLAUDE.md` (this file) - Oroshi-specific patterns and conventions
- `.ralph/prd.json` - Task tracking with user stories
- `.ralph/progress.txt` - Append-only learning journal

### Key Ralph Behaviors

1. **One Story Per Session** - Ralph completes one user story fully before moving on
2. **Quality First** - All changes must pass linting and tests before committing
3. **Search Before Coding** - Ralph searches the codebase for existing patterns
4. **Document Learnings** - After each story, Ralph updates progress.txt

### Quality Gates

Ralph enforces these checks before marking any story complete:

```bash
# 1. Linting
bundle exec rubocop --autocorrect

# 2. Tests
bin/rails test

# 3. No failures
```

### Git Commit Format

Ralph commits use this format:

```
<type>: <description>

Co-Authored-By: Ralph (Autonomous Agent) <ralph@example.com>
```

Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`

### Working with Ralph

**To have Ralph work on the current PRD:**

1. Open VS Code
2. Start a Copilot Chat session
3. Say "Start working on the PRD" or just "Go"
4. Ralph will automatically select and implement the next incomplete story

**To check Ralph's progress:**

```bash
# View completion status
cat .ralph/progress.txt

# View remaining tasks
cat scripts/ralph/prd.json | jq '.userStories[] | select(.passes == false)'
```

### Available Skills

Ralph has access to specialized skills in `.claude/skills/`:

- **prd** - Generate Product Requirements Documents with structured user stories
- **ralph** - Convert markdown PRDs to `prd.json` format for autonomous execution
- **web-browser** - Remote control Chrome/Chromium to verify UI changes

Skills automatically activate based on context and trigger phrases.

### PRD Structure

Each PRD (`prd.json`) contains:

- `project` - Project name
- `branchName` - Git branch for this work
- `description` - Overall feature description
- `userStories` - Array of stories with:
  - `id` - Unique identifier (e.g., "US-001")
  - `title` - Short story title
  - `description` - User story in "As a... I want... So that..." format
  - `acceptanceCriteria` - Array of specific requirements
  - `priority` - Order of implementation (1 = highest)
  - `passes` - Boolean, set to `true` when complete
  - `notes` - Additional context or learnings

### Files Reference

- `.github/copilot-instructions.md` - Ralph's core instructions
- `CLAUDE.md` (this file) - Oroshi patterns and conventions
- `.ralph/prd.json` - Current task tracking
- `.ralph/progress.txt` - Learning journal
- `.ralph/prompt.md` - Legacy prompt (for reference)

## Project File Structure

```
app/
  controllers/oroshi/        # Namespaced controllers
  models/oroshi/            # Namespaced models (except User)
  views/oroshi/             # Views for Oroshi namespace
  jobs/oroshi/              # Background jobs
  mailers/oroshi/           # Mailers
  javascript/               # Stimulus controllers
  assets/
    stylesheets/            # CSS files
    fonts/                  # Japanese fonts (14MB)

config/
  application.rb            # Main Rails config
  database.yml              # 4 database connections
  recurring.yml             # Solid Queue recurring tasks
  routes.rb                 # Engine routes (namespace :oroshi)
  locales/                  # i18n files (21 files)

db/
  migrate/                  # Migrations
  schema.rb                 # Main DB schema
  queue_schema.rb           # Queue schema
  cache_schema.rb           # Cache schema
  cable_schema.rb           # Cable schema

lib/
  oroshi.rb                 # Main gem loader
  oroshi/
    engine.rb               # Rails engine (loads Solid gems first)
    configuration.rb        # Config DSL
    fonts.rb                # Font helpers
  generators/oroshi/
    install_generator.rb    # Installation generator
  printables/               # PDF generation library
  tasks/                    # Rake tasks

test/                       # Test suite (Test::Unit)
  dummy/                    # Minimal test app
  factories/                # FactoryBot factories
  models/                   # Model tests
  controllers/              # Controller tests
  integration/              # Integration tests
  system/                   # System tests
  sandbox_e2e_test.rb       # E2E sandbox test

sandbox/                    # Generated demo app (not committed)
.ralph/                     # Ralph agent files
  prd.json                  # Task tracking
  progress.txt              # Learning journal
  prompt.md                 # Agent instructions
```

## Getting Help

- Check this file for patterns
- Search codebase for similar implementations
- Review `.ralph/progress.txt` for past learnings
- Check Rails 8 guides for modern patterns
- Review [README.md](README.md) for installation and usage
- Check [docs/SANDBOX_TESTING.md](docs/SANDBOX_TESTING.md) for sandbox details

## Deployment

Deployment is configured in parent applications. See [README.md § Deployment](README.md#deployment) for the full Kamal guide based on the [oroshi.moab.jp](https://oroshi.moab.jp) production deployment.

**Key production patterns:**

- Use Kamal pre-build/post-deploy hooks to swap Gemfile between local path and git source
- Define all 4 databases in `database.yml` and set `config.solid_queue.connects_to` in parent app's `production.rb`
- Create `db/production_setup.sql` for additional database creation on first PostgreSQL boot
- Run `bundle lock --add-platform x86_64-linux` when deploying from arm64 to amd64
- The engine excludes `lib/generators/` and `lib/tasks/` from Zeitwerk autoloading

## Resources

- **README**: [README.md](README.md) - Installation and usage
- **Claude Web Setup**: [docs/CLAUDE_WEB_SETUP.md](docs/CLAUDE_WEB_SETUP.md) - Cloud environment configuration
- **Sandbox Testing**: [docs/SANDBOX_TESTING.md](docs/SANDBOX_TESTING.md)
- **Sandbox Research**: [docs/archives/SANDBOX_RESEARCH.md](docs/archives/SANDBOX_RESEARCH.md)
- **Ralph Instructions**: [.github/copilot-instructions.md](.github/copilot-instructions.md)
- **PRD Tasks**: [.ralph/prd.json](.ralph/prd.json)

---

**Last Updated:** January 31, 2026
**Rails Version:** 8.1.1
**Ruby Version:** 4.0.0
**Test Coverage:** 539+ examples
