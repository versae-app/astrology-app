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

## How CI works

- Workflow: `.github/workflows/ci.yml`. Runs on GitHub-hosted Macs (`macos-26`, Xcode 26.6). Every run gets a fresh, isolated machine, and runs are free because the repo is public.
- Each commit is built once. Our own branches are built by their push. PRs from forks are built by the PR itself, and for our own PRs the PR's copy of "Build & test" shows as skipped.
- Each run builds once, runs the unit tests on that build, then packages the `.app` for the simulator.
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
