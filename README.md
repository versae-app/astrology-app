# astrology-app

[![CI](https://github.com/versae-app/astrology-app/actions/workflows/ci.yml/badge.svg)](https://github.com/versae-app/astrology-app/actions/workflows/ci.yml)

Versae — an astrology iPhone app built with SwiftUI. Supports iOS 26.0 and later.

Open `Versae/Versae.xcodeproj` in Xcode 26.6 or later and press ▶︎.

**Keep the project compatible with Xcode 26.6.** CI builds with it. If Xcode offers to convert or upgrade the project format, click **Don't Convert**, and don't use APIs newer than iOS 26 without an `if #available` check.

## Workflow

1. Create a branch, commit, and push.
2. CI builds the app and runs the tests on every push. The result shows as ✅/❌ on the commit and PR.
3. Open a pull request. Once tests pass, CI comments on the PR with a dev build.
4. Try that build in the simulator without checking out the branch:

```sh
scripts/try-build.sh 12          # pull request #12
scripts/try-build.sh my-branch   # any branch
scripts/try-build.sh             # latest main
```

5. Merge when CI is green. `main` won't accept a merge otherwise.

## Scripts

| Script | What it does |
| --- | --- |
| `scripts/ci.sh` | Build, test, and package a simulator build. Exactly what CI runs — use it to check your work before pushing. |
| `scripts/try-build.sh` | Download a CI build and open it in the simulator. `--local` opens your last `scripts/ci.sh` build. |
| `scripts/pr-comment.sh` | Used by CI to post the dev build comment on PRs. |
| `scripts/db-migrate.sh` | Apply new database migrations in `supabase/migrations` to Supabase. Needs `.env` (see below). |

## Accounts and backend (Supabase)

- Sign-in: email (magic link and 6-digit code) and Google, through Supabase Auth. Sign in with Apple comes next.
- After first sign-in, onboarding asks for name, birth date, birth time (optional), and birth place. These are saved in the `profiles` table.
- Code: `Versae/Versae/Auth` (sign-in), `Versae/Versae/Profile` (profiles, birth place search), `Versae/Versae/App/AppModel.swift` (signed out → onboarding → home).
- `App/SupabaseConfig.swift` contains the project URL and the **publishable** key. Those are designed to ship in the app, because row-level security decides what each user can access. **Never commit the database password or the `service_role`/secret key.**

### Database changes

Database changes are SQL files in `supabase/migrations`, so every change is reviewed in a PR like code.

1. One-time setup: `cp .env.example .env`, then put the database password in `SUPABASE_DB_URL`. `.env` is git-ignored.
2. Add a migration: `supabase/migrations/<YYYYMMDDHHMMSS>_<what_it_does>.sql`.
3. Run `scripts/db-migrate.sh`. It shows what will run and asks before applying. Already-applied migrations are skipped.

Every table needs row-level security turned on, with policies, so users can only reach their own data.

## How CI works

- Workflow: `.github/workflows/ci.yml`. Runs on GitHub-hosted Macs (`macos-26`, Xcode 26.6). Every run gets a fresh, isolated machine, and runs are free because the repo is public.
- Each commit is built once. Our own branches are built by their push. PRs from forks are built by the PR itself, and for our own PRs the PR's copy of "Build & test" shows as skipped.
- Each run builds once, runs the unit tests on that build, then packages the `.app` for the simulator.
- Swift packages are pinned in `Package.resolved` and cached between runs. CI fails if `Package.resolved` is out of date: after changing packages in Xcode, commit the updated file.
- A new push to a branch cancels that branch's older run, so bursts of commits don't queue up. `main` builds are never cancelled.
- Simulator builds are kept for 14 days. If tests fail, the test results are uploaded for 7 days (open the `.xcresult` in Xcode).
- If a run fails with "The job was not acquired by Runner", GitHub had no free Mac. Nothing is wrong with the code. `.github/workflows/retry-no-runner.yml` re-runs it automatically (up to 2 times). If it still fails after that, click **Re-run failed jobs** on the run. Build and test failures are never retried automatically.

## Security

The repo is public, so:

- CI runs on GitHub's isolated machines, never on our own computers.
- GitHub requires a maintainer to approve workflow runs from outside contributors. Read the code before approving.
- Only GitHub's own actions are allowed, and they're pinned to exact versions.
- The workflow token is read-only apart from commenting on PRs. PRs from forks get no write access.
- Secret scanning blocks pushes that contain passwords or API keys. Never commit secrets — anyone can read this repo.
- `main` is protected: changes go through a PR, CI must pass, and force-pushes and deletion are blocked.
