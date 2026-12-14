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
