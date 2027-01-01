# RepBoard

A portable reputation platform that lets freelancers collect structured client feedback and showcase a public profile.

## Setup Instructions

🔗 **Live Demo:** [repboard.onrender.com](https://repboard.onrender.com)

### Tech Stack
- Ruby on Rails 8
- PostgreSQL (Supabase)
- Devise (authentication)
- Bootstrap 5
- Turbo & Stimulus
- Deployed on Render

### Requirements

- Ruby 3.4.13 (see `.ruby-version`)
- Bundler 2.6.5 (`gem install bundler -v 2.6.5`)
- PostgreSQL 15
- Google Chrome, for the browser specs (they also need internet)

JavaScript is served with importmap, so you don't need Node.js.

### Local Setup

These steps are for macOS with [Homebrew](https://brew.sh).

1. **Install and start PostgreSQL**

   ```bash
   brew install postgresql@15
   brew services start postgresql@15
   export PATH="$(brew --prefix postgresql@15)/bin:$PATH"
   ```

   The `export` line lets the `pg` gem find PostgreSQL when it installs.

2. **Clone the repo**

   ```bash
   git clone https://github.com/gjhewitt/repboard.git
   cd repboard
   ```

3. **Create a `.env` file** in the project root:

   ```
   DATABASE_URL=postgresql://<your-postgres-role>@localhost:5432/repboard_development?pool=5
   ```

   With Homebrew, your role is your macOS username. Run `whoami` to see it.

   > **Warning:** never put production's `DATABASE_URL` in `.env`. Every local
   > command would then run against the live database.

4. **Install gems, create the databases and add the demo data**

   ```bash
   bin/setup
   ```

5. **Start the server**

   ```bash
   bin/dev
   ```

6. Visit `http://localhost:3000` and sign in with a demo account:

   | Account | Email | Password |
   |---|---|---|
   | Freelancer | `demo@repboard.com` | `RepBoardDemo2026` |
   | Client | `client@repboard.com` | `RepBoardDemo2026` |

   The demo accounts are read-only. To change things, sign up for your own account.

To add or reset the demo data later, run `bin/rails db:seed`. It never deletes
anything.

## ERD

users                          reviews
-----------                    -----------
id (PK)                        id (PK)
email                          reviewer_id (FK → users)
display_name                   reviewee_id (FK → users)
reviewable (boolean)           body (text)
bio (text)                     stars (integer 1-5)
slug (string, unique)          created_at
encrypted_password             updated_at

- User has_many :reviews_given (foreign_key: reviewer_id)
- User has_many :reviews_received (foreign_key: reviewee_id)
- Review belongs_to :reviewer (User)
- Review belongs_to :reviewee (User)

## Screenshots

*Coming soon*
