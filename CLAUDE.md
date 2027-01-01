# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## How to work with me

I am learning Rails. RepBoard is my portfolio piece for a job hunt, and I need to
be able to defend every line of it under interview questioning.

- **Give me exact lines, and I type them in.** For `app/` and spec code: the file, the
  line number, the code, and why it's the right call in one or two sentences. One step
  at a time.
- **Quiz me at the end of each day** on every PR I merged that day. I answer in my
  own words. If I can't explain something, we go over it before starting new work.
- Review what I write. If it works but isn't idiomatic Rails, show the idiomatic
  version side by side and say plainly that mine is wrong.
- **Explaining a pattern:** name it, give the why in one or two sentences, then add
  how I'd explain the choice if asked in an interview.
- **Decision log:** when we make a choice I should be able to defend, draft a short
  entry for `docs/decisions.md` (decision, alternatives considered, why). I edit
  and commit it.
- **Commit messages you suggest** match my style: imperative subject, 50 chars or
  less, plain English ("Add flag rules to Review model"), plus a body explaining
  *why* when it isn't obvious from the diff.
- **Specs come first.** Say which cases to cover and why, give me the lines, and tell
  me how many should fail before the change.
- You may write without asking: migrations, config, CI, binstubs, one-off scripts.
- **I run all git commands.** Suggest the command (branch, commit message, `gh pr
  create`); never run `git` or `gh` yourself.
- **Never touch production.** Never run anything with `DATABASE_URL` pointed at
  Supabase — not reads, not rake tasks. Print the command and I'll run it.
- Never generate a whole feature at once. PR-sized chunks only.
- Never write journal entries or commit messages describing work I didn't do.
- Don't agree with me to be agreeable. If a decision is bad, say so.
- **Keep this file true.** A PR that fixes a Known Issue below also deletes it from
  this file. A PR that changes architecture described here updates the section.

## Project

RepBoard is a Rails app where freelancers collect structured client reviews and share
a public profile. It started as a bootcamp capstone and is now a personal product.

**Target user, in stages:**
1. **Now:** solo developer freelancers who need portable proof of their work outside
   Upwork/Fiverr. Judge every feature against this user.
2. **Later:** show a freelancer's Upwork and Fiverr ratings alongside RepBoard reviews,
   at a glance.
3. **Much later:** open it to freelancers outside of dev.

Stages 2 and 3 are direction, not current work. Don't design for them yet beyond
avoiding choices that would block them.

Ruby 3.4.13, Rails 8.1, PostgreSQL, Devise, Bootstrap 5, Hotwire (Turbo + Stimulus),
Propshaft + importmap-rails, Simple Form, Kaminari, Chartkick/Groupdate, Rollbar
(production errors), Resend (email). Built from firstdraft's AppDev template; the
remaining template gems (`dev_toolbar`, `rails_db`) are development-only tools, not
app logic.

## Scope — push back if I drift

Core first: fix Known Issues, deploy, get real users.
These are **out of scope** until that's done. If I start on one, say so and ask
whether it serves the product or just my curiosity:

- Local/on-device LLM integration
- Payments / Stripe
- Paid hosting upgrades — stay on Render + Supabase free tiers
- Upwork/Fiverr rating import (target-user stage 2)

## Commands

- Run server: `bin/dev`
- Setup/update env: `bin/setup`
- Console: `bin/rails console`
- Tests: `bundle exec rspec` (single file/line: `bundle exec rspec spec/path_spec.rb:23`)
- Lint: `bin/rubocop` (Rails Omakase; see `.rubocop.yml` for overrides)
- Security scan: `bin/brakeman`
- CI (`.github/workflows/ci.yml`) runs on every PR and push: Brakeman, importmap
  audit, RuboCop, and RSpec against a Postgres service. A red check is real —
  don't merge past it. Dependabot opens security PRs for gems and version PRs for
  GitHub Actions. Bump Brakeman by hand: `bundle update --conservative brakeman`.

### Seed data — three tasks, one of them destructive

- `bin/rails demo_data` (`lib/tasks/demo_data.rake`) — **safe.** Idempotent. On every
  run it enforces the public demo accounts' display name, bio, `reviewable`, and
  `admin: false`, sets the demo account's slug to `User::DEMO_PROFILE_SLUG`
  (`/profile/demo`, which the landing page, the footer and an empty client dashboard
  link to), and resets the password only
  if it no longer matches the one published in the bio. Creates `client@repboard.com`,
  5 demo clients, 8 demo freelancers (`demo.freelancer.N@`), and 20 fixed reviews
  whose stars and text it also enforces (one flagged `not_a_client` on the demo
  account). If a demo freelancer's account is newer than their oldest reference, it
  moves `created_at` to one month before that reference, because the profile shows the
  join date. The only task that may ever be pointed at production, and only by me.
- `bin/rails db:seed` (`db/seeds.rb`) — **safe.** Runs `demo_data`, so it never
  deletes anything. `bin/setup` runs it on a brand-new development database.
  `seeds: false` in `config/database.yml` stops `db:prepare` from seeding the
  test database.
- `bin/rails sample_data` (`lib/tasks/sample_data.rake`) — **destructive.** Opens
  with `Review.destroy_all; Link.destroy_all; User.destroy_all`, then seeds clients,
  freelancers, reviews, and flags a few via `Review#flag`. It refuses to run in
  production or when the configured database host isn't local (no host, `localhost`
  or `127.0.0.1`). An SSH tunnel to a remote database looks local, so it would get
  through. Never run it without saying so first.

## Environment (local, macOS)

- Working copy: `~/ruby/repboard`. GitHub (`gjhewitt/repboard`) is the source of truth.
- Ruby 3.4.13 (matches `.ruby-version`; Render reads that file too).
- **Bundler must be exactly 2.6.5.** Never run `bundle update --bundler` — RubyGems
  activates the `BUNDLED WITH` version, and Render reads the same line.
- **`vendor/bundle` needs its own copy of Bundler 2.6.5.** `bundle clean` deletes it
  and `bundle install` doesn't bring it back. Without it, rspec can't load a new
  migration and stops with "Migrations are pending". After every `bundle clean`, run
  `gem install bundler -v 2.6.5 --install-dir vendor/bundle/ruby/3.4.0 --no-document`.
- Postgres via Homebrew, superuser role matching the macOS username, trust auth on
  the local socket.
- `.env` is required in development and gitignored via `**/.env*`:
  `DATABASE_URL=postgresql://<your-postgres-role>@localhost:5432/repboard_development?pool=5`
  `config/database.yml`: `development:` uses a bare `ENV.fetch("DATABASE_URL")`,
  `test:` uses the two-arg form with a default. The two-arg form matters — Rails
  ERB-renders every environment block on boot, so a bare fetch in `test:` raises
  `KeyError` on Render.
- `config/master.key` is absent on this machine. Nothing reads
  `Rails.application.credentials`; secrets come from ENV.

## Deployment

Render free tier (web) + Supabase (Postgres), configured in `render.yaml`. Auto-deploys
on push to `main`. Render generates its own `SECRET_KEY_BASE`. `ROLLBAR_ACCESS_TOKEN` and
`RESEND_API_KEY` are set by hand in Render's dashboard. Production runs with
`BUNDLE_WITHOUT=development:test`. Free tier has no shell — I run production
console/rake locally with `DATABASE_URL` pointed at Supabase, for that one command
only. Claude never does this (see "How to work with me").

**The recurring deploy breaker is Supabase auto-pausing the database** (error mentions
`ENOTFOUND tenant/user postgres.<ref>`). Check that before debugging anything in Rails.

`config/deploy.yml` is unused Kamal scaffolding. Ignore it.

## Architecture

**Two-sided user model, single `User` table.** A `reviewable` boolean decides whether
an account is a freelancer (receives reviews) or a client (leaves reviews). A separate
`admin` boolean (default false, not null) marks moderators. Admins are set from the
console only: `admin` is never in permitted params, and the public demo accounts
(`demo@repboard.com`, `client@repboard.com`) must never be admins.

**The public demo is read-only: it can look at everything and change nothing.**
`User#demo?` (`User::DEMO_EMAILS`) marks the two demo accounts. `UserPolicy` blocks
changing their email, password or settings and deleting them
(`SettingsController#update` and `Users::RegistrationsController`, a Devise subclass
wired in `devise_for`, call `authorize`). `ReviewPolicy` stops them from writing,
deleting or flagging reviews. It also stops everyone from reviewing a demo profile
(`User#demo_freelancer?`), because anyone can sign up as a client. Views ask the same
policies. `demo_data` still resets the demo, since it doesn't go through policies.

**Validation vs. authorization.** Rules about what a valid record is, or what state
change is allowed, live in the model (`Review` validates reviewer/reviewee roles;
`Review#hide` only works on a flagged review). Rules about who may act live in Pundit
policies (`app/policies`, `Admin::` namespace for admin rules). `ApplicationController`
runs `verify_authorized`, so every action must call `authorize` or skip it with a
comment saying why. `FlagsController` uses a scoped lookup and then the policy:
`current_user.reviews_received` gives a 404 for anyone else's review, then
`ReviewPolicy#flag?` refuses the demo account.
Views ask the same policy (`policy(review).destroy?`) so buttons match the rules. Keep
that split.

**Service objects for multi-step operations.** `app/services/create_review.rb`:
keyword-arg initializer, `#call`, readers for the result. Follow this shape rather
than growing controller actions. Single-record state changes belong on the model
instead (see `Review#flag`).

**Slugs via a concern.** `Sluggable` generates a unique `parameterize`d slug from
`display_name` on create only, and only when no slug was given, so renaming keeps
shared profile links stable. A name with no English letters or numbers ("李明",
"!!!") gets `user`, then `user-1`. Profiles live at `/profile/:slug` and only
resolve for `User.freelancers`. The demo account's slug is set by `demo_data`.

**Profile links.** Up to `User::MAX_LINKS` (5) per user, oldest first, edited on
`/settings` through nested attributes. The cap is a custom validation on `User`
because `length: { maximum: }` also counts links being removed when the association
isn't loaded. The order is the scope on `has_many :links`.
`SettingsController#build_blank_links` tops the form up to the cap. Public links use
`rel="nofollow ugc noopener"`.
`WebAddress` (`app/models/web_address.rb`) holds the URL rules `Link#url` and
`User#avatar_url` share: `clean` strips spaces and adds `https://` when there's no
scheme, and `FORMAT` needs http(s) and a hostname with a dot and no `@`. Keep
`as: :string` on the photo and link address boxes: without it, simple_form makes them
`type="url"` and the browser rejects `google.com`. New link boxes need `required: false`.
`Link` requires both fields, so without it every empty row is required and nobody can save.

**Profile card.** The profile shows references, not a rating: no average, and each
reference keeps its own stars. The newest one shows in full. With two or more, a
`<details>` opens the rest. The list uses `@reviews.drop(1)` so the newest doesn't show
twice. The button still counts all of them ("See all 5 references"), because all 5 are
on the page once it's open. It has a second label, "Hide references", and CSS picks the
right one from `details[open]`, so it needs no JavaScript. The front never says how many
are disputed, but if the newest reference is disputed, its label shows there.
The card and the list both use `reviews/_review`, so every reference looks the same.
`ProfilesController` calls `.load`, so `any?`, `first`, `many?` and `size` don't each run
a query. The CSS class is `.profile-card` because Bootstrap already has `.badge`.
The photo tile always holds `User#initials`, and the photo covers them when there is one.
`photo_controller.js` removes a photo that doesn't load, so the initials show instead. It
checks in `connect()` as well as on `error`, because a photo can fail before Stimulus
starts. The photo needs its own background color, or a see-through logo would show the
initials behind it. Next to the tile is "On RepBoard since Jun 2026",
which is the month in `created_at`. "Copy link" is at the bottom, even with no references.
It and the copy buttons on both dashboards use `shared/_copy_link_button`, which needs a
`url`, a `label` and a `button_class`. The card's version uses `btn-tint`.
Its empty `role="status"` element has to be on the page before the click, because screen
readers announce changes to it. `clipboard_controller.js` writes "Copied!" there too.

**The card on Settings.** `profiles/_card_top` draws the top of the card (band, photo, date,
name and bio) for the profile and `/settings`. Use it with `render layout:` and a block. The
block is the bottom of the card, which is different on each page. The name is a `p` unless
you pass `name_tag`. The profile passes `:h1`, but on Settings the `h1` is "Edit your card".
Links on the Settings card are plain text. After a failed save, `@user` still holds what was
typed, even a refused address like `javascript:alert(1)`. Skip links with no label, because
the controller adds blank ones to fill the form, and links marked for removal.

**The live card.** `card_preview_controller.js` copies what's typed on `/settings` onto the card.
Nothing reaches the server until Save. One `input` action on the form covers every box, because
input events bubble up. The photo updates on `change`, when someone leaves the box. Use
`textContent`, never `innerHTML`, or typed HTML could run as code. The links box is always on the
page, so the controller has somewhere to put new links. Keep it free of spaces when there are no
links, or `:empty` won't hide it. Don't add `aria-live` to the card: a screen reader would
interrupt on every key. The initials rule is in two places, `User#initials` and the controller's
`initials`. Change both together. `settings_card_spec.rb` runs the JavaScript in Chrome, and fails
if the two stop matching. The card also updates once in `connect()`, because after the Back button
some browsers put unsaved typing back in the boxes. The photo only updates then if its box
changed, so it doesn't load twice on every visit.

**The link rows.** The server always sends all 5 rows on `/settings`. `link_rows_controller.js`
hides the empty ones, and "Add a link" shows them one at a time. It never builds HTML, and
`User::MAX_LINKS` is the only place the limit is set. "Add a link" is `hidden` in the HTML, so
without JavaScript all 5 rows show and there's no button that does nothing. It needs
`type="button"`, or pressing it would submit the form. Never hide a row that has a Remove box. It's
a saved link, and after a failed save its errors are in that row, even with both boxes blank.
"Remove" is a checkbox drawn as a button, with Bootstrap's `btn-check`. Keep the checkbox right
before its label, because Bootstrap styles the label through its neighbor. Pressing it again keeps
the link. A link marked for removal gets a line through its text, so color isn't the only sign.
With 5 saved links, you have to remove one and save before adding another, or type over an old one.

**The lanyard layout.** `.lanyard-page` is for signed-in pages with a card hanging from a
strap. `.lanyard-card` holds the card and `.lanyard-main` holds the rest. The card is on top
on phones and on the left from 992px. The strap is `.lanyard-card::before`. It starts at the
navbar, so don't add space above `.lanyard-page`. If the card's slot moves, change the
strap's 110px too. The card goes in a `section`, not an `aside`, because an `aside` is its
own landmark and shouldn't sit inside `main`. `.card-form` is the white panel around the form.
`.card-form-pair` puts two boxes side by side from 576px. `.card-form-inset` lines up what's
under the panel with the boxes inside it. Its 34px matches the panel's padding, so change both
together.

**The key card.** Account (`devise/registrations/edit`) uses the lanyard layout with its own dark
`.key-card`, not `profiles/_card_top`. The card shows `email_in_database`, which is the saved
email. After a failed save, `email` is what was typed, and that doesn't get anyone in. Don't hide
the card from screen readers. The name isn't in the form, and after a failed save the card is the
only place with the saved email. The dots stop above the email, so the email gets the full width.
`after_update_path_for` in `Users::RegistrationsController` keeps people on Account after a change.
The error for the second password box says "Password again", from `password_confirmation` in
`en.yml`. Sign up uses that name as its label. Account and "Change your password" have their own
label, "New password again".

**Profile photo.** `User#avatar_url` is an optional link to an image, not an upload.
On top of the `WebAddress` rules, `http://` becomes `https://`, and there must be
something after the domain, so `me.jpg` fails. The check runs only when `avatar_url`
changes, so an old value can't block a password change. The profile uses a plain
`<img>` because `image_tag` raises on a value that isn't a full URL or an app asset.

**Review moderation: flagging is a request, not a verdict.**
- `Review#status` is `published` / `flagged` / `hidden`.
- The reviewee flags with a `flag_reason` enum (`not_a_client`, `abusive`,
  `personal_info`, `spam`) via `POST /reviews/:review_id/flag`, and can withdraw it
  via `DELETE`. Logic lives in `Review#flag` / `#withdraw_flag` / `#flaggable?`.
- A review can be flagged once: withdrawing keeps `flagged_at`, so no re-flag cycling.
- Flagged reviews **stay public**, labeled "disputed", and **still count** in the
  dashboard's average. `Review.visible` (published + flagged) and `User#public_reviews` drive the
  public profile, `average_rating`, `review_count`, and the dashboard chart.
- Only an admin decides, and only on a flagged review, at `/admin/reviews` (oldest
  flag first). Hide → `hidden` (gone from the profile and ratings); Restore →
  `published` with `flagged_at` kept, so it can't be re-flagged. The decision is final.
  Logic lives in `Review#hide` / `#restore_from_flag`.
- `#destroy` is for the reviewer removing their own review, except a hidden one:
  deleting it would let them post a fresh review and undo the admin's hide.

**Routes.** `resources :reviews, only: [:create, :destroy]` with a nested singular
`resource :flag, only: [:create, :destroy]`. No index/update for reviews — they render
inline on profiles and dashboards. `namespace :admin` has `resources :reviews,
only: :index` with nested singular `resource :hiding` and `resource :restoration`
(create only): each admin decision is its own resource. Dashboards, profile, and
settings are hand-written named routes.

**Two dashboards.** `/dashboard` (freelancer: received reviews, star filter, Kaminari
pagination, Chartkick monthly average, flag/withdraw controls) and `/client-dashboard`
(client: reviews given). The freelancer dashboard and profile eager-load `:reviewer`;
keep it that way.

**The home page is for visitors.** `HomeController#index` redirects signed-in people:
freelancers to `/dashboard`, everyone else to `/client-dashboard`. Don't send everyone to
`/dashboard`. `DashboardPolicy` refuses clients, and a refusal goes to `root_path`, so they
would loop forever. Messages survive the extra redirect without `flash.keep`, because
`HomeController` doesn't read them before it redirects. In specs, don't use `root_path` to
check the navbar for someone signed in: it's a redirect with no navbar.

**Stars.** `reviews/_stars` is the only place that draws a review's stars. It takes
`stars` and has `role="img"` with a label, so screen readers say "4 out of 5 stars". Two
older spots don't use it yet, because invites will remove or replace them: the client
dashboard's emoji and the star picker in `reviews/_form`.

**Text for screen readers.** The dashboard chart has a `role="img"` label, and "See the
numbers" repeats it as a table. Keep the table outside that div, because everything inside
an "img" is read as one picture. Empty months are `nil`, so the table uses `.compact`.

**Forms.** `config/initializers/simple_form.rb` sets up every simple_form box. It adds
`form-label`, `form-control` and `is-invalid`, so don't type those on an input. Its
`DescribedBy` component gives each hint and error an id and lists them in the box's
`aria-describedby`, hint first, so screen readers read them out. Keep `b.use :described_by`
above `b.use :input`, or the box is drawn without it. The wrapper replaces simple_form's
defaults, so anything it doesn't list is off. That's why it lists `:maxlength` and
`:minlength`, which copy the model's length limits to the box. A box is required when the
model validates its presence, unless the form says `required: false`.
`browser_validations = true` lets the browser stop a blank required box. The `rails_db` gem
turns that off in its own simple_form settings, and only development loads that gem. It also
sets `boolean_style`, so set that here before adding a checkbox with `f.input`. Restart the
server after changing this file. The review, flag and star filter forms use `form_with`, so
they get none of this.
Every new form for a record starts with `render "shared/form_errors", record: @user`, inside
the form. It needs the record. After a failed save it lists the problems, puts "Error: " at
the front of the page title (through `content_for :title_prefix`) and moves focus to the list
with `focus_controller.js`. Keep `role="alert"` on the inner div and the focus on the outer
one. Sign in and "Forgot your password?" don't use it, because they never have errors on the
record: a wrong password is a flash message, and `config.paranoid` clears the others.

**Counter caches.** `reviews_given_count` / `reviews_received_count` / `links_count`
count every row regardless of `status`. Any "how many public reviews" question needs a
real query (`public_reviews.count`), not the cached column.

**Frontend.** Server-rendered ERB + Bootstrap 5 + Stimulus, no SPA. Controllers in
`app/javascript/controllers` are auto-registered by `eagerLoadControllersFrom` —
adding or deleting the file is the whole change.
Colors live once, as CSS variables at the top of `application.css`, named by their job.
`--brand` is for buttons and links, `--ink` for text, `--soft` for quieter text and
`--error` for form errors and `btn-outline-danger`. Don't use Bootstrap's own red for text on
`--page-bg`: it's 4.0 to 1 and text needs 4.5. `--error` is 5.8. `--field-border` is the outline
of text boxes, menus and checkboxes. Keep it at least 3 to 1 on both white and `--page-bg`.
`--accent` is for the review form's stars, the key on the key card and the disputed label, with
dark text on it: it's too light for text or buttons on white. `--tint` is the pale box behind
links and references. `--strap` is the thin stripe on the lanyard, and `--key-card` is the dark
background of the key card. Bootstrap's own classes and
variables point at these, so `btn-primary` and links are teal, not blue. The page color is
set on `body`, not in `--bs-body-bg`, which cards and text boxes also use. Red buttons only
mean removing something. No inline styles: they beat the stylesheet, so they block hover
colors. When `--brand` changes, two copies need changing by hand: the dashboard chart's hex,
because a canvas can't read CSS variables, and the `--bs-link-*-rgb` numbers in
`application.css`.
Fonts come from Google Fonts, loaded in the layout: Bricolage Grotesque (700) for
headings, Figtree (400 and 700) for everything else. To use another weight, add it to
that link first.

**Page titles and the skip link.** Every new page sets `content_for :title` on its first
line, and the layout adds "| RepBoard". Sign in, sign up and password pages get theirs from the
`title` passed to `devise/shared/_card`, which is also the page's heading. The layout uses
`safe_join` because `.join` escapes a name like Pat O'Brien twice. The skip link stays
first in `<body>` and points to `id="main"` on `<main>`. It needs `z-3` and `bg-white`, or
the navbar covers it.

**Solid stack, no Redis.** `solid_cache` / `solid_queue` / `solid_cable` run off
Postgres, with separate schema files (`db/cache_schema.rb` etc.). Solid Queue runs
inside Puma on Render (`SOLID_QUEUE_IN_PUMA`).

**Error reporting.** `config/initializers/rollbar.rb` sends errors to Rollbar, in
production only. Without `ROLLBAR_ACCESS_TOKEN` it stays quiet and the app still starts.
Privacy is an allowlist: `:scrub_all` hides every value except the names in
`scrub_whitelist`, and `transform` keeps only the request's method, route params and
request id, then removes emails and Postgres `DETAIL` lines from error messages. The
only thing sent about the user is their id. `error_reporting_spec.rb` checks this. Add a
name to `scrub_whitelist` only if its value is safe to share. 404s, expired forms and
malformed requests are ignored. `ApplicationJob` includes `Rollbar::ActiveJob`; a job
that adds `retry_on` or `discard_on` must call `Rollbar.error` in that block.

**Password reset email.** Without a domain, Resend only sends from
`onboarding@resend.dev`, and only to my own Resend address. Set `MAIL_FROM` to change the
sender once there's a domain. `config.paranoid` is on, so every request shows the same
message (`devise.passwords.send_paranoid_instructions`), worded for that limit.
`Users::PasswordsController` rescues only errors that mean the email couldn't be sent and
shows that same message. The Rollbar gem already reports mail errors, so don't call
`Rollbar.error` there too, and don't widen it to a bare `rescue`.
`User#send_reset_password_instructions` skips every `@repboard.com` address: the demo
accounts use that domain and I don't own it.
Devise's emails use `ApplicationMailer`'s layout, `layouts/mailer.html.erb`, because
`config.parent_mailer` in `devise.rb` points to it. Without that line they have no layout,
so changes to that file, like `lang="en"`, wouldn't reach them.

## Known issues — do not replicate these patterns

1. **Two confirm systems.** Turbo Drive is off in `application.js`, so
   `turbo_confirm` does nothing unless the form also has `turbo: true` (see the admin
   queue). The client dashboard's Delete uses `data: { confirm: }`, which works
   through rails-ujs. Don't remove rails-ujs or turn Drive on without checking every
   confirm.

## Testing

RSpec with Shoulda Matchers, WebMock, Capybara and Cuprite. Established style:
model specs in `spec/models` (`review_spec.rb`, `user_spec.rb`) for validations,
scopes, and model methods; request specs in `spec/requests` (`flags_spec.rb`,
`profiles_spec.rb`, `user_registration_spec.rb`) for HTTP behavior and ownership.
Rake task specs live in `spec/tasks` (`demo_data_spec.rb`): `require "rake"`, load
tasks once in `before(:all)`, and call `reenable` before every `invoke` — Rake runs a
task only once per process otherwise.
Follow those files for new specs. Every PR that changes behavior adds or updates
specs.

**Deprecation warnings fail the specs.** A deprecation warning means "this still works, but a
later version will remove it". `config.active_support.deprecation = :raise` in
`config/environments/test.rb` turns each one into an error, because 4 warnings from Devise 4
printed on every run and were easy to ignore. Don't set it back to `:stderr` to get the specs
passing. The old code may be in a gem, even when the message points to our file, so check for a
newer version of that gem first. One warning in `routes.rb` can fail over 100 specs at once.
Development only logs these warnings, and production ignores them.

**Browser specs.** They live in `spec/system` (`settings_card_spec.rb`) and are the only specs
that run the JavaScript. They're slow, so write one only for something a request spec can't
catch. Capybara does what a user does, like `fill_in` and `click_on`. Cuprite runs Chrome
without opening a window. To write one:
- Use `sign_in`, then `visit`. Then wait for something only the JavaScript shows, like the
  "Add a link" button. If the spec types first, it can pass on a page that's broken.
- Check the page with `have_text`, `have_css` and `have_field`. They wait up to 2 seconds, so
  don't add `sleep`.
- Once it passes, break the code it covers and make sure it fails.

They need Google Chrome. They also need internet, because Bootstrap loads from a CDN. Helium
doesn't work: Cuprite can't reset it between specs, so only the first one passes. A failed spec
saves a screenshot in `tmp/capybara`. Use Cuprite, not Selenium, because Capybara 3.40.0 fails
its cleanup with Selenium on Chrome 158 and up. Keep Chrome's back-forward cache off in
`rails_helper.rb`. With it on, the Back button spec passes even without the fix it tests.

## Workflow

- One feature branch and one PR per change (`feature/…`, `fix/…`, `chore/…`).
- Dev journal lives in `journal/YYYY-MM-DD.md`, added via its own `journal-…` PR.
- Interview decision log lives in `docs/decisions.md` (see "How to work with me").
- `docs/FIXES.md` and `docs/RUBRIC_REVIEW.md` are historical bootcamp deliverables,
  marked unmaintained. Verify against current code before acting on them.
