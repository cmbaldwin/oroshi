# Oroshi: wholesale order management for Rails

> **日本語版**: [README.md](README.md)

Oroshi is a Rails engine gem for wholesale food distributors in Japan. It covers the whole daily cycle: recording supplies from producers, taking buyers' orders, planning production and shipping, printing the documents, working out revenue, matching buyers' payments, and issuing payment statements to producers. The UI is Japanese-first with a complete English translation.

**Live demo:** [oroshi.moab.jp](https://oroshi.moab.jp) (try every role without signing up).

## Features

- **Supplies:** a calendar of supply dates, quantity entry per supplier and reception time, check sheets, supply prices and supplier payment statements (仕切り書) as PDF or email
- **Orders:** an order dashboard per shipping date, templates for repeat orders, order search, and live updates over Turbo Streams
- **Order sheets:** print a sheet for handwritten orders, scan a photo or PDF of it, check the result and create the orders (uses Google Gemini; can be switched off)
- **Production and shipping:** supply needed versus stock, production tables by zone, production requests, shipping charts and per-buyer shipping slips (A4 or JIS B4 PDF, plus CSV)
- **Money:** unit price entry, income after each buyer's commission, shipping, material and daily costs, and payment receipts matched to unpaid orders
- **Roles:** admin, VIP, employee, supplier and user, enforced with Pundit
- **Guided setup:** a 13-step onboarding checklist and optional demo data
- **Help Center:** the bilingual user guide below, rendered in the app at `/help`, with a "?" button that opens the page for the current screen

## User guide

<p align="center"><img src="docs/guide/assets/oroshi-guide/diagrams/workflow.en.svg" alt="Oroshi's daily cycle, from producers' supplies to buyers' payments and payment statements" width="860"></p>

The guide has 32 pages in each language, covering every screen with step-by-step instructions, the exact formulas behind the figures, and the documents each screen produces.

| Section | Pages |
|---|---|
| Getting started | [Oroshi User Guide](docs/guide/en/index.md) · [Accounts and screen basics](docs/guide/en/getting-started.md) · [Roles and permissions](docs/guide/en/roles.md) · [Setup wizard](docs/guide/en/onboarding.md) · [Overview](docs/guide/en/quick-look.md) |
| Settings & master data | [Supply settings dashboard](docs/guide/en/settings-dashboard.md) · [Supplier organizations, suppliers and reception times](docs/guide/en/suppliers.md) · [Supply types and variations](docs/guide/en/supply-types.md) · [Buyers and buyer categories](docs/guide/en/buyers.md) · [Products, product variations and production zones](docs/guide/en/products.md) · [Shipping organizations, methods and receptacles](docs/guide/en/shipping-setup.md) · [Materials and packaging](docs/guide/en/materials.md) · [Order categories](docs/guide/en/order-categories.md) |
| Supplies | [Recording supplies](docs/guide/en/supplies.md) · [Receiving check sheets](docs/guide/en/supply-check-sheets.md) · [Setting supply prices](docs/guide/en/supply-prices.md) · [Supplier invoices (payment statements)](docs/guide/en/supplier-invoices.md) |
| Orders | [Orders (order dashboard)](docs/guide/en/orders.md) · [Creating and editing orders](docs/guide/en/creating-orders.md) · [Order templates](docs/guide/en/order-templates.md) · [Supply Quantity tab (raw supply needed and stock)](docs/guide/en/supply-usage.md) · [Production table, inventory and production requests](docs/guide/en/production.md) · [Shipping table and shipping documents](docs/guide/en/shipping.md) · [Unit price entry and revenue](docs/guide/en/sales-and-revenue.md) · [Order search](docs/guide/en/order-search.md) |
| Order sheets | [Layouts and printing](docs/guide/en/order-sheet-layouts.md) · [Scanning and confirming](docs/guide/en/order-sheet-scanning.md) · [Reading rules](docs/guide/en/order-sheet-rules.md) |
| Payments | [Payments](docs/guide/en/payments.md) |
| Reference | [Documents and exports](docs/guide/en/documents.md) · [Glossary](docs/guide/en/glossary.md) · [FAQ](docs/guide/en/faq.md) |

The Japanese guide is in [docs/guide/ja](docs/guide/ja/index.md). The writing rules are in [STYLE.md](docs/guide/STYLE.md) and the page manifest is [guide.yml](docs/guide/guide.yml).

## Tech stack

- **Ruby** 4.0.9, **Rails** 8.1
- **Database:** PostgreSQL (primary, queue, cache and cable databases). SQLite works too; the demo site runs on it.
- **Jobs, cache, WebSockets:** Solid Queue, Solid Cache, Solid Cable
- **Frontend:** Hotwire (Turbo + Stimulus), Bootstrap 5, Propshaft + importmap (no Node.js)
- **Auth:** Devise + Pundit
- **PDF:** Typst via the `typst` gem, with bundled Japanese fonts; password-protected invoices use the `qpdf` CLI (`apt-get install qpdf` / `brew install qpdf`)
- **Tests:** Minitest + FactoryBot + Capybara (1,000+ tests)

## Quick start

```bash
# In a new or existing Rails 8.1 app
bundle add oroshi --git https://github.com/cmbaldwin/oroshi
bin/rails generate oroshi:install

bin/rails db:create db:migrate
bin/rails db:schema:load:queue db:schema:load:cache db:schema:load:cable
DEMO_DATA=true bin/rails db:seed   # optional demo data

bin/rails server
```

The installer creates `config/initializers/oroshi.rb` and a Devise `User` model with roles, mounts the engine, and copies the migrations and Solid schemas.

### Configuration

```ruby
# config/initializers/oroshi.rb
Oroshi.configure do |config|
  config.time_zone = "Asia/Tokyo"
  config.locale = :ja                                  # :ja or :en
  config.domain = ENV.fetch("OROSHI_DOMAIN", "localhost")
  config.public_help = false                           # true: guests can read /help
end
```

Host apps must provide Devise routes (`devise_for :users`) and a root route, and set `config.solid_queue.connects_to = { database: { writing: :queue } }` in production.

### Recurring jobs (required in the host app)

Host apps do not load the engine's `config/recurring.yml`. Add both tasks to yours. `oroshi_mail_check_and_send` sends scheduled supplier invoices and must keep that name. `oroshi_mail_delivery_guard` alerts `config.mail_alert_to`, if set, when mail is late or stalled.

```yaml
# config/recurring.yml (under production)
oroshi_mail_check_and_send:
  class: Oroshi::MailerJob
  schedule: "*/10 * * * * Asia/Tokyo"
oroshi_mail_delivery_guard:
  class: Oroshi::MailDeliveryGuardJob
  schedule: "*/15 * * * * Asia/Tokyo"
```

Test delivery after a deploy with `bin/rails "oroshi:mail_canary[you@example.com]"`.

### Order sheet scanning (Google Gemini)

```ruby
Oroshi.configure do |config|
  # Falls back to the gemini.api_key credential, then ENV["GEMINI_API_KEY"]
  config.gemini_api_key = ENV["GEMINI_API_KEY"]
  # Switch off reading and chat (layouts, printing and rules keep working)
  # config.order_sheet_scanning = false
end
```

- **Use a billing-enabled API key.** Sheets contain customer names, and Google may use free-tier input to improve its products.
- Needs Active Storage and a running background worker (Solid Queue). The hourly rate limit needs a shared cache such as Solid Cache.
- Recommended: add `:gemini_api_key, :raw_extraction, :raw_handwriting` to `filter_parameters`.

### Upgrading

```bash
bundle update oroshi
bin/rails oroshi:install:migrations   # includes the order sheet tables
bin/rails db:migrate
```

Then add the recurring jobs above and restart the worker.

## Development

```bash
bin/sandbox            # generate a full demo app in sandbox/ (admin@oroshi.local / password123)
bin/rails test         # the test suite
bundle exec rubocop    # lint
bundle exec brakeman   # security scan
```

The Japanese README covers installation, the sandbox, multi-database setup and a full Kamal deployment guide in detail. Contributor notes are in [AGENTS.md](AGENTS.md).

## License

MIT. See [LICENSE](LICENSE).
