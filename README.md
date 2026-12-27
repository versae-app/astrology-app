# astrology-app

[![CI](https://github.com/versae-app/astrology-app/actions/workflows/ci.yml/badge.svg)](https://github.com/versae-app/astrology-app/actions/workflows/ci.yml)

Versae — an astrology iPhone app built with SwiftUI.

Requires **Xcode 27.3+** with the iOS 27.3 Simulator. Open `Versae/Versae.xcodeproj` and press ▶︎.

## Workflow

1. Create a branch, commit, and push.
2. CI builds the app and runs the tests on every push (about 1–3 minutes). The result shows as ✅/❌ on the commit and PR.
3. Open a pull request. Once tests pass, CI comments on the PR with a dev build.
4. Try that build in the simulator without checking out the branch:

```sh
scripts/try-build.sh 12          # pull request #12
scripts/try-build.sh my-branch   # any branch
scripts/try-build.sh             # latest main
```

5. Merge when it looks good.

## Scripts

| Script | What it does |
| --- | --- |
| `scripts/ci.sh` | Build, test, and package a simulator build. Exactly what CI runs — use it to check your work before pushing. |
| `scripts/try-build.sh` | Download a CI build and open it in the simulator. `--local` opens your last `scripts/ci.sh` build. |
| `scripts/pr-comment.sh` | Used by CI to post the dev build comment on PRs. |

## How CI works

- Workflow: `.github/workflows/ci.yml`.
- Builds run on our own Mac (a self-hosted GitHub Actions runner labeled `xcode-27`), not GitHub's servers. GitHub's Mac servers don't have Xcode 27 yet, and at our volume they'd cost far more.
- A new push to a branch cancels that branch's older run, so bursts of commits don't queue up. `main` builds are never cancelled.
- Pushes that only change Markdown or `docs/` skip CI.
- Each run uses its own throwaway simulator, so runs never interfere with each other.
- Simulator builds are kept for 14 days. If tests fail, the test results are uploaded for 7 days (open the `.xcresult` in Xcode).

**Keep this repo private while it uses a self-hosted runner.** On a public repo, anyone could open a PR that runs code on our build Mac.
