# qc-ci-templates

Reusable GitHub Actions workflows shared by every KiranaMart repo, plus the team working agreement.

## What is here
- `.github/workflows/pr-governance.yml`: called by every repo's `pr-checks.yml`. Checks the Jira key in branch and title, reads the Jira ticket and requires its acceptance criteria to be ticked in the PR description, requires the Definition of Done to be ticked, and runs gitleaks. Needs org secrets `JIRA_EMAIL` and `JIRA_API_TOKEN`.
- `WORKING_AGREEMENT.md`: sprints, Definition of Ready, Definition of Done, PR rules.
- `.github/workflows/php-quality.yml` and `node-quality.yml` (KAN-27): shared quality gates, called as `@v1` (moving tag; `v1.x.y` tags are locked).
  - `node-quality.yml` input `github-packages: true` (KAN-56) installs `@kiranamart/*` from GitHub Packages with the workflow token. The calling job must grant `permissions: { contents: read, packages: read }`, and each package must give the calling repo Read access (package settings > Manage Actions access). The workflow has no `permissions:` block on purpose, so it inherits the caller's.
- `.github/workflows/release-please.yml` (KAN-21): versions, `CHANGELOG.md`, tags `vX.Y.Z` and GitHub Releases from conventional commits. App repos call it from `release.yml` on push to main with their `release-please-config.json` + `.release-please-manifest.json`. Optional org secret `RELEASE_PLEASE_TOKEN` (fine-grained PAT, Contents + Pull requests write) so the release PR gets its PR checks. Governance input `conventional-commits: true` requires PR titles `type(KAN-123): ...` and skips Jira checks on `release-please--*` branches.
- `.github/workflows/security-scan.yml` (KAN-70): "SAST (Semgrep)" (pinned semgrep-rules, fails on ERROR), "Dependency audit" (composer/pnpm audit, fails on high+) and "CodeQL (<lang>)" (input `codeql-languages`). Caller grants `contents: read, actions: read, security-events: write`. Baseline checklist: `SECURITY_BASELINE.md`.
- `scripts/verify-foundation.sh` + `FOUNDATION_CHECKLIST.md` (KAN-69): end-to-end foundation check over all 9 repos and the running apps; writes a Markdown evidence report. Cloud lines and the rollback drill are KAN-78.
- `.github/workflows/promote-dev.yml` (KAN-29): "Promote to dev (qc-gitops)". Called by app `image.yml` after the image job on main: sets `image.tag` (full SHA) in qc-gitops `envs/dev/<repo>/values.yaml` (awk, checked with yq) and pushes one commit `deploy(dev): <svc> <sha7>` to qc-gitops main (body links source commit + run). Org secret `GITOPS_DEPLOY_KEY` = SSH deploy key with write on qc-gitops; the qc-gitops ruleset has "Deploy keys" as bypass. Staging/prod stay manual PRs.
- This repo's own `v1.x.y` tags and the moving `v1` tag stay manual.
- `.github/workflows/container-image.yml` (KAN-28): "Image (build, scan, sign)". Builds the Docker image, Trivy 0.69.3 CLI (pinned + SHA-256, never trivy-action/setup-trivy: CVE-2026-33634) fails on CRITICAL (fixable) vulns in lockfiles and image, CycloneDX SBOM artifact; with `push: true` pushes to `ghcr.io/kiranamart/<repo>` (tags: commit SHA, git tag) as a multi-arch index (input `platforms`, default `linux/amd64,linux/arm64` via QEMU, KAN-47: the dev k3s node is ARM) with the workflow token, cosign 3.1.6 keyless sign + SBOM attestation + verify. Input `ref` (KAN-30): build and tag a given commit SHA (PR previews use the PR head SHA). PR caller: `contents: read` (+ `packages: read` with `github-packages-npmrc: true`); publish caller (`image.yml` on main/tags): `packages: write, id-token: write`.

## Commands
| Task | Command |
|---|---|
| Validate YAML | `python3 -c "import yaml,sys;[yaml.safe_load(open(f)) for f in sys.argv[1:]]" .github/workflows/*.yml` |
| Lint workflows | `actionlint` |
| Lint scripts | `shellcheck scripts/*.sh` |
| Foundation check | `ADMIN_PASSWORD=... scripts/verify-foundation.sh` (`SKIP_GITHUB=1` / `SKIP_RUNTIME=1` for one part) |
| **Tests** | No unit tests. Test a workflow change by opening a PR in a consumer repo that points at your branch (`uses: ...@your-branch`) and checking the run. |

## Rules
- Every consumer repo uses `@main`, so a change here affects all repos at once. Test on a branch first, keep changes backward compatible.
- Check names are used in the org ruleset as required checks. Renaming a job breaks merging everywhere; update the ruleset in the same change.
- Pin third-party actions to a major version and prefer official actions.

## How we work (all KiranaMart repos)
- Every change starts from a Jira ticket in project **KAN** (kiranamartshop.atlassian.net).
- Branch: `KAN-123-short-name` from `main`. Commits and PR title start with `KAN-123: `.
- Never push to `main`. Open a PR and fill the template: paste the Jira acceptance criteria the bot posts, tick only what is really done, tick the Definition of Done.
- PR checks that must be green: Jira key in branch/title, Jira acceptance criteria ticked, Definition of Done ticked, secret scan (gitleaks), plus this repo's own quality job.
- Rules: [CONTRIBUTING.md](CONTRIBUTING.md) and the [working agreement](https://github.com/KIRANAMART/qc-ci-templates/blob/main/WORKING_AGREEMENT.md).

## Design docs (source of truth for requirements)
| Doc | Link |
|---|---|
| 01 BRD | https://claude.ai/artifact/JTCgwKczSLmZze9zcMJ43w |
| 02 Questionnaire and decision register | https://claude.ai/artifact/R8cbQzzZYrVgCoAWe9CrpC |
| 03 SRS | https://claude.ai/artifact/6rgPpw854w5VnDjYR7HTc4 |
| 04 Solution architecture HLD/LLD | https://claude.ai/artifact/1MQMzWm4Z4xTzq8EPTjha4 |
| 05 App architecture web and mobile | https://claude.ai/artifact/HMGKFegPAH3rUNrb1WpBnM |
| 06 DB design and ERD | https://claude.ai/artifact/79VxMBMY1ZtptHvjjP1XgG |
| 07 API and integration contracts | https://claude.ai/artifact/SrZXjdhHknnDG26tfYYETu |
| 08 Business workflows and state machines | https://claude.ai/artifact/NW66Hq5jYQi6ZNrWCbZSsp |
| 09 Security and privacy | https://claude.ai/artifact/9VoP5hiviHzfj2SzLc8iim |
| 10 DevOps and deployment | https://claude.ai/artifact/Hf4o6Vg9S92mU7pN2972Nd |
| 11 Roadmap and milestones | https://claude.ai/artifact/PvrnXChC1ZoqnMXayCXooi |
| 12 Claude Code skills and plugins | https://claude.ai/artifact/Jgd5AU6LWepc7fUMK91z93 |
| 13 Admin web modules and theme | https://claude.ai/artifact/7Y8944sJj8UgRVEte1MGqF |
| 14 Sprint 0 kickoff plan | https://claude.ai/artifact/Bq1ZFCtqpp8H64za8uCxFi |

## Never do
- **This repo is public.** Never commit secrets, API keys, tokens, passwords, `.env` files or customer data. Secrets live in AWS Secrets Manager; local values go in `.env` (git-ignored).
- Never push to `main`, force-push shared branches, or merge without green checks and a review.
- Never edit generated code by hand (generated API clients, lockfiles except through the package manager).
- Never disable, skip or delete a test or check to make CI pass. Fix the cause.
- Never add a dependency without saying why in the PR.
