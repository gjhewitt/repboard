# Decisions

## Which attributes `demo_data` enforces on every run (2026-12-14)

**Decision:** The task sets display name, bio, `reviewable` and `admin: false` on
every run. The demo password is reset only when it no longer matches the one in
the bio. Demo client passwords and review text are set once, on create. The slug
is never touched.

**Alternatives considered:**
- *Set everything on create only (`find_or_create_by!`).* That's what we had. The
  production account drifted (different name, bio and password) and the task
  never fixed it.
- *Reset the password on every run.* Writes a new bcrypt hash every time, so the
  row changes on every run and anyone signed into the demo gets logged out.
- *Enforce review text too.* Reviews can't be edited in the app, so there's
  nothing to drift. Rewriting what a "client" said also felt wrong.

**Why:** The demo login is public, so anyone can change the name, bio or password.
The task acts as a reset button for the fields visitors see, plus one safety rule
(never admin). Checking `valid_password?` first means a run with nothing to fix
writes nothing. The slug stays because shared links depend on it.

**How I'd say it in an interview:** "find_or_create_by only sets attributes when
it creates a row, which is how my demo account drifted. Now the task owns the
public fields and resets them every run, but it leaves the slug alone so shared
links keep working."


## Demo reviews: enforce stars and text on every run (2026-12-15)

**Decision:** The task now sets `stars` and `body` on its 20 demo reviews every
run, the same way it handles bios. `created_at` is still set only on create.
This reverses one line of the 2026-12-14 entry.

**Alternatives considered:**
- *Keep reviews create-only and delete the old demo reviews in production, then
  re-run.* That's a destructive step on production, and the flagged review would
  come back with a new ID and a fresh flag.
- *Change only the freelancer bios.* Production would keep the old reviews, so a
  "Rails developer" profile would show a review about coffee bag packaging.

**Why:** I rewrote the 8 demo freelancers as developers to match my target user.
The demo reviews are seed content the task owns, not a real client's words, so
they should stay in sync like bios do. The task only touches its own 20
reviewer–reviewee pairs, never a real user's review. One normal run updates
production in place.

**How I'd say it in an interview:** "At first I kept review text create-only.
When I changed the demo freelancers, that meant production would show stale
reviews. Since those reviews are demo content and not real feedback, I made the
task enforce them too. It's the same find-or-initialize pattern I use for users."


## Lock the public demo accounts with a policy, not the model (2026-12-16)

**Decision:** `User#demo?` (by email) marks the two public demo logins. `UserPolicy`
stops anyone signed in as one from changing its email, password or settings, or
deleting it. The settings controller and a subclass of Devise's registrations
controller call `authorize`; the views ask the same policy to hide the buttons.

**Alternatives considered:**
- *A rule in the model* (e.g. a demo account's password can't change). That would
  also block my own `demo_data` task, which has to reset these fields.
- *A `demo` boolean column.* Needs a migration, and it's one more value that could
  drift. Once email changes are blocked, the email can't change, so it's a stable ID.
- *Only block password and delete.* Leaves avatar and link defacement open on the
  profile my landing page links to.

**Why:** The danger is a visitor acting through the app, so the rule belongs where
the app decides who may act. Changing the demo email was the worst case: the task
would create a new demo account while the visitor kept the old one, including the
`demo-admin` slug my landing page links to.

**How I'd say it in an interview:** "The demo login is public, so I locked it with
a Pundit policy: you can only change your own account, and never a demo one. I put
it in the policy, not the model, because my seed task still needs to reset those
accounts."


## Label demo profiles in the view, not the bio (2026-12-21)

**Decision:** A profile shows a "Demo profile" note under the name when
`User#demo_freelancer?` is true. The note lives in `profiles/show`, not in the
demo bios.

**Alternatives considered:**
- *Add "demo" to each bio in `demo_data`.* No app code, but the bio is the
  freelancer's own words, and grey bio text is easy to miss.
- *A "Demo" badge by the name.* Too short to say the reviews are sample
  content, and badges already mean review status here ("Disputed").

**Why:** My demo profiles looked like real freelancers with real client
reviews, and I don't want fake social proof on a live product.
`demo_freelancer?` already decides which profiles the demo client may review,
so using the same method means the label and that rule can't disagree.

**How I'd say it in an interview:** "My demo profiles looked like real
freelancers with real reviews. The model already knew which accounts were
demos, so the view just asks it and shows a plain note under the name."


## The demo account's slug is `demo`, set by `demo_data` (2026-12-21)

**Decision:** `demo_data` sets the demo account's slug to `User::DEMO_PROFILE_SLUG`
("demo") on every run, and the landing page links with the same constant.
`Sluggable` now skips generating a slug when one is already set. This reverses
the "slug is never touched" line of the 2026-12-14 entry.

**Alternatives considered:**
- *Keep `demo-admin`.* No production change, but the URL says "admin" on an
  account I made sure can never be an admin.
- *`jordan-ellis`.* Matches how real profile URLs look, but it's one more thing
  that looks real, and it's tied to the demo persona's name.
- *Look up the slug by email on the landing page.* An extra query on every visit
  and a "no demo account" branch, and the task would still need to set the slug.

**Why:** The slug was never stable. It came from whatever name the account had
when it was created. Production had `demo-admin`, but on a fresh database the
account got `jordan-ellis`, so my landing button went to "Profile not found"
everywhere except production. No spec caught it, because the home spec only
checked the href. The only link was my own landing page, and I renamed it
before my blog post went out.

**How I'd say it in an interview:** "I'd said the demo slug never changes because
shared links depend on it. Then I found it only matched in production. On a fresh
database it came from the display name. Now the seed task owns the slug, and the
task and the landing page read the same constant."


## Enforce required associations in the database too (2026-12-21)

**Decision:** `links.user_id` is now `NOT NULL`, to match `Link belongs_to :user`.
The model validation stays.

**Alternatives considered:**
- *Keep only the model validation.* That's what we had. It only runs when the
  app saves a record the normal way. `update_column`, `insert_all`, raw SQL or
  a future bug can skip it.
- *Make the association `optional: true` and rely on the database.* A person
  would get a 500 error instead of "User must exist".
- *Add it in steps (a `NOT VALID` check constraint, validated later).* That's
  how you avoid locking a big table. Production has no links yet, so the
  one-step migration is instant.

**Why:** A link with no user can't show up anywhere, so it should never exist.
The validation gives people a clear error. The constraint covers every other
way data gets written. Render runs migrations during the build, so I checked
production for null user_ids before merging.

**How I'd say it in an interview:** "The validation is for people. It gives
them a readable error. The constraint is for code that skips validations, like
update_column or insert_all. Before adding it I checked production, because
Render migrates on deploy. There were no links yet, so nothing to scan. On a
big table, SET NOT NULL locks the table while it checks every row, so I'd add
a check constraint as NOT VALID first and validate it separately."


## The public demo is read-only (2026-12-21)

**Decision:** The two public demo logins can look at everything and change nothing.
`ReviewPolicy` refuses to let them write, delete or flag a review, and nobody can
review a demo profile. This reverses the rule from PR #101, which let the demo
client review demo freelancers.

**Alternatives considered:**
- *Keep #101 and clean up with `demo_data`.* The task puts its own reviews back, but
  it doesn't delete extra ones and can't flag a review twice. Junk would stay on the
  profile my landing page links to until I noticed.
- *Only block the demo logins.* Anyone can sign up as a client with a made-up email
  and still post on `/profile/demo`. Jordan can't flag anymore, so an admin couldn't
  hide it either.
- *A `before_action` guard in `FlagsController`.* Shorter, but the dashboard couldn't
  ask it, so the buttons and the rule could disagree.

**Why:** The demo passwords are published, so anyone can be these users. #101 kept
the demo client off real profiles, but a stranger could still write anything on
`/profile/demo`. Flags were worse: a review can only be flagged once, so one visitor
could use up the flag that shows the Disputed badge. I checked production first and
found no damage. The cost is that visitors can't try leaving a review, so I'll show
that side in a demo video. It also fits where RepBoard is going: invite-only reviews.

**How I'd say it in an interview:** "My demo passwords are public, so I treat those
accounts like strangers. At first I let the demo client review demo freelancers. Then
I saw that anyone could write on the page my landing page links to. Now the policy
refuses every change, and the views ask the same policy, so nobody sees a button that
won't work."


## Seeds are additive; destructive tasks check where the database is (2026-12-21)

**Decision:** `db/seeds.rb` now just runs `demo_data`, which only adds or updates
demo rows. `sample_data` still wipes everything, but it refuses to run unless the
database host is local.

**Alternatives considered:**
- *Keep the old seeds and add a production guard.* `Rails.env` is `development` on
  my laptop even when `DATABASE_URL` points at production, so it wouldn't have
  caught this mistake.
- *Move `demo_data` into a plain Ruby object that both call.* Cleaner and easier to
  test, but it moves about 180 lines in a safety fix. I'll do it with the demo
  email rules in a later PR.
- *Rely on Rails' own check.* `db:drop` and `db:schema:load` refuse to run on a
  database marked as production, but `db:seed` doesn't have that check. I confirmed
  it in the Rails 8.1.4.1 source (`databases.rake`). The check also compares
  environment names, not hosts.

**Why:** My README said to put the Supabase URL in `.env` and then run `db:seed`,
and the seeds started by deleting every review and user. Following my own
instructions would have wiped production. The host check reads the config, so an
SSH tunnel to a remote database would still look local.

**How I'd say it in an interview:** "My seeds deleted everything first, and Rails
doesn't protect db:seed like it protects db:drop. I made the seeds safe to run
anywhere. The one task that still wipes data checks which database it's connected
to, not just which environment it's in."


## Make `_destroy` live instead of deleting it (2026-12-22)

**Decision:** The settings form now has a Remove checkbox on each saved link. I
kept `allow_destroy: true` and the permitted `_destroy`, which I had listed as
dead config.

**Alternatives considered:**
- *Delete the config.* That's what my Known Issues list implied. It would have
  tidied the code and left freelancers with no way to remove a link.
- *Treat a cleared row as a removal.* No checkbox needed, but someone could
  delete a link by accident.
- *A separate delete button and route for each link.* Fine, but it's a second way
  to save on a page that already has one form.

**Why:** The config wasn't dead. The form was missing the other half. Clearing the
fields didn't work either: `reject_if: :all_blank` sees the link's hidden id, so
the row isn't blank and fails validation.

**How I'd say it in an interview:** "I had this down as dead code to delete. When I
checked why it was there, I found users couldn't remove a link at all. So I
finished the feature instead of deleting half of it."


## Five links at most, oldest first (2026-12-22)

**Decision:** `User` allows up to 5 links and shows them in the order they were
added. `position` is ignored now and gets dropped in a later deploy.

**Alternatives considered:**
- *No limit.* Sign-up is open, so one account could post a page of spam links.
- *`validates :links, length: { maximum: 5 }`.* When the links aren't loaded, it
  also counts the ones being removed, so swapping a link at the limit fails.
- *Let people reorder.* More UI and JavaScript for 5 links, and nobody has asked
  for it.
- *Drop the column in the same deploy.* Render migrates while the old version is
  still running. Rails includes every column it knows about when it inserts, so
  adding a link would fail until the new version was live.

**Why:** Five covers a portfolio, GitHub, LinkedIn, a blog and one more. The cap
doesn't stop someone from opening more accounts, so profile links are also
`nofollow ugc`. Two deploys is more care than this table needs today, but it only
costs one extra line and a small PR.

**How I'd say it in an interview:** "Render runs migrations before the new code is
live, so dropping a column can break the version that's still running. I told Rails
to ignore the column first, and I'll drop it in the next deploy."


## Turn Turbo on for two forms, not the whole app (2026-12-22)

**Decision:** Hide and Restore in the admin queue have `turbo: true`, so their
confirmation box works. Turbo Drive stays off everywhere else.

**Alternatives considered:**
- *Turn Turbo Drive on.* It's the Rails default and where I want to end up, but it
  changes how every page loads. That needs its own PR and testing.
- *Use `data: { confirm: }` like the Delete button.* It works today, but it depends
  on rails-ujs, which Rails has replaced with Turbo.

**Why:** Both decisions are final, and one click was enough to make them. My notes
blamed the Delete button, but testing in a browser showed Delete was fine and the
admin buttons weren't.

**How I'd say it in an interview:** "Turbo was off for the whole app, so the confirm
on my admin buttons never ran. I turned it on for just those two forms, because
turning it on everywhere is a bigger change than a bug fix should make."


## Add https:// to links in the model (2026-12-22)

**Decision:** `Link` uses `normalizes` to strip spaces and add `https://` when a
URL has no scheme. `http://` stays as typed. The validation now needs a hostname
with a dot and no `@`. The form field stays a `text_field`.

**Alternatives considered:**
- *Fix it in the controller.* Only covers the settings form. Links made in the
  console or a rake task would skip it.
- *Fix it with JavaScript.* Only covers one page, and anyone can skip it.
- *Use `url_field`.* The browser rejects `google.com` before Rails sees it.
  `inputmode="url"` gives phones the same keyboard without that check.
- *Check it with Ruby's `URI.parse`.* It raises an error on addresses with
  accented letters, like `https://josé.dev`, which are real sites.

**Why:** People type `google.com`, not `https://google.com`. But adding `https://`
for them made the old rule too weak: "hello" became `https://hello` and passed,
and `me@example.com` became a link to example.com. The new rule checks the shape
of the address, not whether the site exists. Photo URLs get their own PR, because
a `User` is validated on every save, so a bad saved photo could block a password
change.

**How I'd say it in an interview:** "I clean the URL in the model, so every link gets
the same treatment no matter how it's created. My specs showed that adding https://
made my old validation too weak, because even 'hello' passed. So I tightened the rule
in the same PR."

## Check photo URLs with the link rules, plus two more (2026-12-22)

**Decision:** The URL cleanup and format check moved from `Link` into a `WebAddress`
module, and `User#avatar_url` uses them too. Photos have two extra rules: `http://`
becomes `https://`, and there must be something after the domain. A blank photo is
fine. The check only runs when `avatar_url` changes.

**Alternatives considered:**
- *Copy the rules into `User`.* Quick, but a fix in one place could miss the other.
- *Use a concern or a custom validator.* `normalizes` and Rails' validations already
  do the work. I only had to share one regex and one method.
- *Reject `http://` photos.* The user would have to add the "s" by hand to get the
  same result.
- *Require an ending like `.jpg`.* Many real photo links don't have one, including
  Gravatar's.
- *Check the photo on every save.* Production has no bad photos today, but if the
  rule gets stricter later, an old photo could block a password change.

**Why:** `example.com/me.jpg` used to save and show a broken image. `http://` stays
allowed for links, because a visitor clicks through to them. A photo loads inside my
https page, where browsers upgrade or block it. The rule checks the shape of the
address, not whether there's an image there, so a link to a web page still gets
through.

**How I'd say it in an interview:** "Links and photos needed the same URL rules, so I
moved them into one small module instead of copying them. The photo check only runs
when the photo changes, because Rails validates the whole user on every save, and an
old photo shouldn't stop someone from changing their password."

## Remove appdev_support instead of moving it to development (2026-12-23)

**Decision:** I removed the `appdev_support` gem and its initializer completely.
`draft_generators` went with it.

**Alternatives considered:**
- *Move it to the `:development` group.* This gets it out of production, but the gem
  changes how Rails works. Code like `reviews.at(0)` would run on my machine and
  crash in production.
- *Leave it alone.* Nothing in the app used it, but it was still changing Rails in
  production. With it loaded, `session.fetch(:missing, "no")` returned `["no"]`
  instead of `"no"`.
- *Keep `draft_generators`.* Its controllers call `.at(0)` on relations, which only
  worked because of `appdev_support`.

**Why:** Development should behave like production. I searched the app and its gems
and found nothing that needed the gem. My specs run with the test gems loaded, so
they can't show that production still starts. I also booted the app with production
settings and only the production gems, before and after the change.

**How I'd say it in an interview:** "The gem changed how Rails itself behaved, and it
was loading in production. Moving it to development would have made my machine
different from production, so I removed it. Then I booted the app with only the
production gems to prove nothing needed it."

## Send production errors to Rollbar without private data (2026-12-23)

**Decision:** Rollbar reports errors in production only. It gets the error, the route,
the request id and the user's id. Everything else about the request is dropped. 404s,
expired forms and malformed requests are ignored. The token lives in Render's settings,
and the app still starts without it.

**Alternatives considered:**
- *Remove the gem.* It was installed but never set up, so it did nothing. Without it, I'd
  only hear about an error if a user told me or I read Render's logs.
- *Use the gem's default settings.* They send review text, emails, the login cookie and
  the IP address. Reset tokens get through too, in the header that says which page the
  user came from.
- *List the fields to hide.* I'd have to update the list for every new form field. With a
  list of what's allowed, a new field is private by default.
- *Ignore every error Rails shows as a 4xx page.* Shorter, but it would also hide
  `RecordInvalid` and `ParameterMissing`, which probably mean one of my forms is broken.
- *Use Rollbar's Rails error subscriber for background jobs.* It replaces the normal web
  reporting, and the gem has an open issue about losing the user and request. One line in
  `ApplicationJob` covers jobs instead.

**Why:** Rollbar is another company, so it should only get what I need to fix a bug. A
privacy leak doesn't cause an error, so a spec crashes the app on purpose and checks what
would be sent. The cost is less detail in each report, but I can look up the request id
in Render's logs. Ignoring expired forms also means I wouldn't hear about it if that
check broke for everyone.

**How I'd say it in an interview:** "I listed what's allowed to leave the app instead of
what to block, so a new form field is private by default. A spec crashes the app and
checks the report, because a leak wouldn't show up any other way."

## Catch reset email errors instead of sending in the background (2026-12-27)

**Decision:** The reset email is sent while the visitor waits. If Resend refuses or can't
be reached, `Users::PasswordsController` catches the error and shows the same message as
always. The Rollbar gem reports it.

**Alternatives considered:**
- *Send it in the background with Solid Queue.* The visitor wouldn't wait, and a failed
  email couldn't crash the page. But the job would hold the real reset token. By default
  Rails prints a job's details in the logs, and Solid Queue keeps finished jobs in the
  database. A reset token works like a temporary password, so I'd have to protect it in
  both places.
- *Catch only `Resend::Error`.* It misses timeouts and lost connections, which raise
  different errors.
- *Catch every error.* It would also hide bugs in my own code behind a friendly message.
- *Call `Rollbar.error` in the controller.* I did this first. The Rollbar gem already
  reports mail errors, so every failure was reported twice.
- *Wait until I have a domain.* The page would keep crashing for real accounts, which
  also shows who has one.

**Why:** Without a domain, Resend only delivers to my own address, so most sends will fail
for now. Trying again later wouldn't help, and retries are a main reason to use a
background job. The costs: the visitor waits for Resend, for up to a minute if it hangs.
A real account also takes slightly longer than an unknown email, so the speed is still a
small hint. Sign-up still says when an email is taken. I'd look at this again once email
reaches everyone.

**How I'd say it in an interview:** "A background job would have stored the reset token in
my database and logs. Sending it during the request was simpler and kept the token out of
both. I only catch errors that mean the email couldn't be sent, so real bugs still show up."

## Let clients write references without an account (2026-12-28)

**Decision:** The client opens a private link from their email and writes the reference.
They never sign up.

**Alternatives considered:**
- *Require an account first and make it optional later.* I'd build the same flow twice,
  and each extra step means fewer references.
- *Let the freelancer send the link.* They could open it and write their own reference.

**Why:** RepBoard emails the link straight to the client, so using it shows they can read
that inbox. It doesn't prove who they are. A freelancer could still invite an email address
they own. That's why RepBoard says "invited" and never "verified".

**How I'd say it in an interview:** "The emailed link does the job of a login for one task,
so I didn't make clients create an account they'd use once."

## Change Bootstrap's button classes instead of adding Tailwind or Sass (2026-12-28)

**Decision:** The colors are CSS variables in `application.css`. I point Bootstrap's own
`btn-primary` and `btn-outline-primary` at them, and add a few small classes for what
repeats.

**Alternatives considered:**
- *Tailwind.* I'd have to rewrite the classes in every view. That's a redesign, and this
  was a cleanup.
- *Bootstrap's Sass files.* Changing one Sass color would update all of Bootstrap, not just
  the buttons. But it needs a gem and a build step, and I'd have to stop loading Bootstrap
  from the CDN.
- *Change only `--bs-primary`.* It doesn't reach the buttons. Bootstrap writes its blue
  inside each button class.
- *Make a new class, like `btn-brand`.* Nobody would be surprised by a teal `btn-primary`.
  But no view used `btn-primary` yet, and this way any new one is already on brand.

**Why:** Bootstrap's docs say to restyle a button by changing its `--bs-btn` variables, and
it needs no new tools. The costs: a developer who knows Bootstrap expects `btn-primary` to
be blue, so there's a comment. Links and page numbers are still Bootstrap's blue. I'd look
at Sass again if I have to restyle much more than buttons.

**How I'd say it in an interview:** "The same teal was typed 40 times. I gave it one name
and pointed Bootstrap's own buttons at it. Tailwind or Sass would have added tools for a
problem that CSS variables already solve."

## Load the fonts from Google instead of hosting them (2026-12-28)

**Decision:** The layout loads Bricolage Grotesque and Figtree from Google Fonts.

**Alternatives considered:**
- *Host the font files myself.* Visitors' browsers wouldn't contact Google. But I'd have to
  add the files, write the `@font-face` rules and update them myself.
- *Keep the system fonts.* Nothing to download, but the site looks like any other Bootstrap
  site.

**Why:** It's free, it's one link, and Google sends each browser only the files it needs.
The cost is privacy: every visitor's browser contacts Google, which sees their IP address.
If Google is blocked, people see their system font instead. I'd look at this again when I
write the privacy policy, before I invite real users.

**How I'd say it in an interview:** "Google Fonts was the quickest free option. The
trade-off is that visitors' browsers contact Google, so I wrote that down and plan to host
the files myself if the privacy policy calls for it."

## Show references on the profile, not an average rating (2026-12-29)

**Decision:** The profile no longer shows an average. It shows the newest reference in
full, and a button opens all of them. Each reference keeps its own stars. The dashboard
still shows the freelancer their average.

**Alternatives considered:**
- *Keep the average.* It's quick to read, but freelancers choose who to ask, so the
  number would look more objective than it is.
- *Remove the stars too.* The stars are part of what the client said, so I kept them.
- *Show the number of disputed references on the front.* Flagging is a request, not a
  verdict, so I didn't want a count to look like one. The labels are in the full list.

**Why:** People read a 4.8 as a score from every client. Here it would only come from
the clients a freelancer picked. A reference is easier to judge, because you can read
what the client said. The cost is that you can't compare two freelancers at a glance,
and you have to open the list to see an older dispute.

**How I'd say it in an interview:** "Freelancers pick who reviews them, so an average
would look fairer than it is. I show what clients wrote instead. Freelancers can't hide a
bad one, and if the newest is disputed, the label is right on the front."

## Let freelancers delete their account and start over (2026-12-30)

**Decision:** Anyone except the public demo accounts can delete their account, and its
reviews are deleted too. A freelancer can sign up again and start with no references. The
profile shows the month the account was made.

**Alternatives considered:**
- *Block the same email from signing up again.* It wouldn't work, because anyone can use
  another email.
- *Keep the reviews after the account is gone.* It would stop someone from getting rid of a
  bad one. But people should be able to leave with their data.

**Why:** Leaving should really delete your data. The cost is that a freelancer can get rid of
a bad reference by starting over, and what their clients wrote is deleted too. They lose
their good references with it. The join date doesn't stop anyone, but it lets visitors see
that a profile is new.

**How I'd say it in an interview:** "Someone could delete their account to lose a bad
reference. I can't really stop that, because they can always use another email. So I show
when the account was made, and visitors can decide what a new profile means to them."

## Redirect signed-in people from the home page, not from Devise (2026-12-30)

**Decision:** `HomeController#index` sends signed-in people to their dashboard.
Freelancers go to `/dashboard` and everyone else goes to `/client-dashboard`.

**Alternatives considered:**
- *Devise's `after_sign_in_path_for`.* It's the usual place to choose where people go after
  signing in. But it only runs around signing in, so clicking RepBoard in the navbar later
  would still show the sales page.
- *Send everyone to `/dashboard`.* It's simpler, but only freelancers are allowed there. A
  client would be refused and sent to the home page, which would send them to `/dashboard`
  again, forever.
- *Use both the redirect and the Devise method.* It would save one redirect after signing
  in, but the same rule would live in two places.

**Why:** The home page explains RepBoard to people who don't have an account yet. Signed-in
people don't need it, however they get there. With the rule in the home page's own
controller, signing in, clicking the logo and typing the address all work the same way. The
cost is one extra redirect after signing in. Signed-in people also can't see the home page
without signing out, so I added a demo profile link to the footer.

**How I'd say it in an interview:** "I could have used Devise's after-sign-in method, but
that only covers signing in. I wanted the same thing to happen when someone clicks the logo,
so I put the redirect in the home page's controller. I also had to send clients to a
different page, or they'd have been stuck in a redirect loop."

## Tie hints and errors to their boxes with a small simple_form add-on (2026-12-30)

**Decision:** `config/initializers/simple_form.rb` adds a component called `DescribedBy`. It
gives each hint and error an id, and lists those ids in the box's `aria-describedby`. The
hint goes first, then the error. Settings now uses simple_form too, so it gets the same thing.

**Alternatives considered:**
- *Type `aria-describedby` on every box.* It needs no add-on. But an error is only there
  sometimes, so every box would need its own check and matching ids. If I forgot one, the
  page would look fine and only screen reader users would notice.
- *Upgrade simple_form.* The newest version (5.4.1) still doesn't add `aria-describedby`.
- *Use `aria-errormessage`.* It's made for errors, but screen readers don't read it out as
  reliably.

**Why:** Screen readers said a box was wrong, but not why. With one component, every
simple_form box gets the fix, including ones I add later. The hint goes first because that's
the order on the page, and GOV.UK's forms do the same. The cost is about 20 lines that depend
on how simple_form works inside, so an upgrade could break them. `form_messages_spec.rb`
would catch that, because it follows each id to the words a screen reader would read.

**How I'd say it in an interview:** "Our forms showed errors, but a screen reader couldn't
tell which error went with which box. simple_form doesn't connect them, so I added a small
component that does. I put it in one place because typing it on every box is easy to forget,
and you can't see the mistake by looking at the page."

## Show form errors with one shared partial, and move focus to it (2026-12-31)

**Decision:** `shared/_form_errors` takes a record and lists what's wrong with it. It also
puts "Error: " at the front of the page title, and a small Stimulus controller moves focus to
the list. Settings, sign up, Account and the change password page all use it.

**Alternatives considered:**
- *Keep a list in each form.* That's how it was. Settings listed the problems, but the other
  forms only said "Please review the problems below:". A new form could forget it again.
- *Keep simple_form's `f.error_notification`.* It shows one sentence. It doesn't list the
  problems, change the title or move focus.
- *Use the `autofocus` attribute on the list.* It needs no JavaScript. But the change password
  page already has `autofocus` on its first box, and HTML allows only one per page. I'd have
  to turn that one off whenever there are errors.
- *Put `role="alert"` and the focus on the same div.* It's one div less. GOV.UK keeps them
  apart, because a screen reader can miss part of the message when both happen at once.

**Why:** After a failed save the whole page reloads, and a screen reader starts again from the
top. Now the title says there's an error, and focus goes straight to the list. With one
partial, every form that uses it gets all three. The cost is that moving focus needs
JavaScript. Without it, the title and the list still work.

**How I'd say it in an interview:** "When a save failed, someone using a screen reader had to
search the page to find out why. I made one partial that lists the errors, changes the page
title and moves focus to the list. I used a small Stimulus controller for the focus, because
one of those pages already uses autofocus on a text box, and you can only have one."

## Use one partial for the top of the card on the profile and Settings (2026-12-31)

**Decision:** `profiles/_card_top` draws the band, photo, join date, name and bio. The profile
and Settings both use it with `render layout:`, and each page passes in its own bottom half.

**Alternatives considered:**
- *Copy the HTML into Settings.* It's quicker. But if I changed one card and forgot the other,
  Settings would say "This is what clients see" and be wrong.
- *Share the whole card.* The bottom halves do different jobs. The profile has real links,
  references and a "Copy link" button. Settings has plain text and a count. One partial for
  both would need a check for every difference.
- *Show the real profile in an iframe.* It would always match. But it loads a second page,
  navbar included, and it couldn't change while someone types, which is the next task.

**Why:** The two cards have to match, so the part they share lives in one place. The links are
different on purpose. After a failed save, the page still holds what was typed, even an address
that was refused. The profile only shows saved links, which passed the checks, so those can be
real links. The cost is that `render layout:` with a block is harder to follow than a plain
partial.

**How I'd say it in an interview:** "Settings shows you the card clients see, so it has to match
the real one. I put the top half in one partial, and each page passes in its own bottom half. On
Settings the links are plain text, because after a failed save the page can still hold an
address I refused."

## Update the Settings card in the browser, not on the server (2027-01-01)

**Decision:** A Stimulus controller copies what's typed on Settings onto the card. Nothing is
sent to the server until Save.

**Alternatives considered:**
- *Ask the server for a new card on every key.* The HTML and the initials rule would stay in one
  place. But every key would wait for a reply, and slow replies could arrive out of order and
  show old text.
- *Ask the server after a short pause in typing.* Fewer requests, but the card would lag behind,
  and it would need a new route just for the preview.
- *Update the card only after Save.* That's how it was. It needs no JavaScript, but people
  couldn't see a change until it was already public.

**Why:** The browser already has everything the card needs, so the card changes right away. It
uses `textContent`, so typed HTML shows as text and can't run. The cost is that the initials rule
is now in Ruby and in JavaScript. A comment on each one points to the other, and a browser spec
fails if they stop matching. Without JavaScript, the card still shows what's saved.

**How I'd say it in an interview:** "The card only repeats what's already in the form, so I
update it in the browser and don't send a request on every key. The trade-off is that one small
rule, the initials, lives in both Ruby and JavaScript. I left a comment on each, and a browser
spec checks that they match."

## Hide link rows that are already there instead of building new ones (2027-01-01)

**Decision:** Settings always sends all 5 link rows. A Stimulus controller hides the empty ones,
and "Add a link" shows them one at a time.

**Alternatives considered:**
- *Build each new row in JavaScript.* The row's HTML would be in the page and in the JavaScript.
  If I changed one and forgot the other, a new link might not save. I'd also have to count to 5
  in the JavaScript.
- *Copy a row from a `<template>` tag.* This is the usual way when there's no limit. The HTML
  stays in Rails, but the JavaScript still has to give each new row its own number and stop at 5.
- *Ask the server for a new row.* It needs a new route and makes people wait for a row that's
  always the same.
- *Keep showing all 5 rows.* It needs no JavaScript, but someone with one link sees four empty
  rows, and that's a lot of scrolling on a phone.

**Why:** Rails was already sending all 5 rows, so the controller only has to hide and show them.
The limit takes care of itself, because there's no sixth row to show. Without JavaScript, all 5
rows show and the form still works. There are two costs. On a slow connection, the empty rows can
show for a moment before the JavaScript hides them. And with 5 saved links, you have to remove one
and save before you can add another.

**How I'd say it in an interview:** "Rails already sends all five link rows, so my JavaScript
doesn't build anything. It hides the empty rows and shows one when you press the button. That works
because the limit is small. With no limit, I'd copy a row from a template tag instead."

## Run the browser specs with Cuprite, not Selenium (2027-01-01)

**Decision:** Browser specs use Capybara with Cuprite, which runs Chrome directly. There are 6,
all for the card on Settings. Everything else stays in model and request specs.

**Alternatives considered:**
- *Selenium.* It's the Rails default, and it works with more browsers. But the newest Capybara
  (3.40.0) fails its cleanup after every spec on Chrome 158 and up. The fix is written, but it
  isn't in a release yet.
- *Selenium, with Capybara's code straight from GitHub.* That has the fix. But I'd depend on
  code that hasn't been released, and I'd have to remember to switch back.
- *Playwright.* It can also test Firefox and Safari's engine. But it needs Node, and RepBoard
  doesn't use Node for anything else.
- *No browser specs.* The suite stays fast. But request specs only check the HTML, so the live
  card could break and every spec would still pass.

**Why:** Cuprite isn't affected by that bug, and it doesn't need a separate driver program that
has to match Chrome's version. There are costs. It only runs Chrome and browsers like it, and even
then not all of them: in Helium, only the first spec passed. One person makes most of its releases.
And browser specs are slow. On my Mac these 6 take about 9 seconds, and the other 268 take about 4.

**How I'd say it in an interview:** "Request specs can't run JavaScript, so I added a few browser
specs for the page that depends on it most. I picked Cuprite because the newest Capybara breaks
with Selenium on current Chrome. I stopped at six, because they take longer than the rest of my
specs put together."

## Fail the specs on deprecation warnings now, not at Rails 8.2 (2027-01-01)

**Decision:** In the specs, a deprecation warning is an error. Development still logs them, and
production ignores them.

**Alternatives considered:**
- *Keep printing them.* Nothing fails for a warning that isn't urgent. But 4 warnings from
  Devise printed on every run, and it was easy to scroll past them.
- *Wait and fix them when I upgrade to Rails 8.2.* It's less work today. But the warnings would
  have become broken sign-in routes, in the middle of a bigger upgrade.
- *Fail only on warnings I list.* Rails has a setting for that. But I'd have to know about a
  warning before I could list it, and the new ones are the ones I'd miss.

**Why:** A warning is cheapest to fix when it first shows up, because the change that caused it
is right there in the PR. Before I relied on the setting, I turned it on with the old Devise, and
166 of 274 specs failed. With Devise 5, all 274 pass. There are two costs. A gem update can now
fail the specs over something that still works. And it only catches code the specs run.

**How I'd say it in an interview:** "Devise was printing four warnings about code that Rails 8.2
removes. I upgraded Devise, then made the specs fail on any new warning. Now I find out in the PR
that causes it, not in the middle of a Rails upgrade."

## Share the lanyard layout with Account, but not the profile card partial (2027-01-01)

**Decision:** Account uses the same lanyard layout as Settings. The card on it is its own small
key card, not the `profiles/_card_top` partial.

**Alternatives considered:**
- *Use `profiles/_card_top` on Account too.* It's already built. But it shows the photo, bio and
  join date, and you can't change any of those on Account. Clients don't have a public profile, so
  they'd see a card nobody else can.
- *Add options to the partial so it can draw both cards.* It's one file instead of two. But the
  cards only have the slot and the name in common, so most of the file would be `if`s. A change
  for Account could break Settings.
- *Put the key card in its own partial.* Only Account uses it, so it would just be one more file
  to open.
- *Keep the old centered card.* There's nothing to build. But Settings and Account are next to
  each other in the navbar, and they'd look like two different sites.

**Why:** The strap, the columns and the white panel are the same on both pages, so they share those
CSS classes. What the cards are for is different. The one on Settings is what clients see, and the
one on Account is how you sign in. There's a cost. If I change the rounded corners on one card, I
have to remember the other.

**How I'd say it in an interview:** "Settings and Account look alike, so I could have shared the
card too. But one card is what clients see and the other is how you sign in. I shared the layout,
because it's the same on both pages, and kept the cards separate, because they'd change for
different reasons."
