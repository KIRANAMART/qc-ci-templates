# Foundation checklist (KAN-69, doc 14 section 6)

Every line of the kickoff verification checklist, how it is verified, and what still closes it.
Run `scripts/verify-foundation.sh` (see the header of the script) and attach its report to the Jira ticket.

How to read the "How" column:
- **Script**: checked by `scripts/verify-foundation.sh`; the report row is the evidence.
- **Manual**: check by hand and attach a link or screenshot to KAN-69.
- **Cloud**: needs the dev cluster; closed in KAN-78 (VER-1b), which re-runs the script against the dev URLs.
- **Deferred**: waits for the ticket named, or was dropped by a decision.

## Jira and process
| Line | How | Evidence / ticket |
|---|---|---|
| Board has 5 columns, components and labels; Sprint 0 and Sprint 1 filled | Manual | Screenshot of the KAN board |
| A PR with a ticket key shows on the Jira ticket | Manual | Development panel of any merged ticket (e.g. KAN-60) |
| Working agreement and Definition of Done agreed | Manual | `WORKING_AGREEMENT.md` in this repo |

## GitHub
| Line | How | Evidence / ticket |
|---|---|---|
| 9 repos exist with README, CODEOWNERS and templates | Script | Repos are **public** by decision (2026-12-10), not private |
| Direct push and force push to main are rejected | Script | Effective rules on `main`: `pull_request`, `non_fast_forward`, `deletion` |
| 2FA enforced; secret push protection blocks a test secret | Script (push protection) | 2FA org policy dropped by decision (single developer, 2026-12-12) |

## Claude Code
| Line | How | Evidence / ticket |
|---|---|---|
| Fresh Ubuntu setup script works for a new developer | Deferred | KAN-22 |
| CLAUDE.md reviewed in all 9 repos | Script (file exists) + Manual (review) | |
| `.claude/settings.json` denies `.env`; formatter hook | Deferred | KAN-24 |
| Superpowers and first 3 project skills work | Deferred | KAN-25 |
| Claude PR review comments on backend and admin PRs | Deferred | KAN-26 |

## CI/CD and security
| Line | How | Evidence / ticket |
|---|---|---|
| Every repo uses qc-ci-templates@v1 for lint and test | Script | `php-quality.yml@v1` / `node-quality.yml@v1` in app repos; governance in all 9 |
| A committed secret or critical vulnerability fails a PR | Script (wiring) | gitleaks in governance; `security-scan.yml` (KAN-70) in every repo |
| Images signed and have an SBOM | Manual | `cosign verify` + `cosign verify-attestation --type cyclonedx` on `ghcr.io/kiranamart/<app>@sha256:...` (KAN-28, command in `container-image.yml` header) |
| No cloud access keys in GitHub; CI uses OIDC only | Cloud | KAN-33 |
| A merge to main reaches dev within 10 minutes | Cloud | KAN-29, KAN-38 |

## Platform (dev cluster)
| Line | How | Evidence / ticket |
|---|---|---|
| Accounts, MFA, audit log and budget alerts | Cloud | KAN-31 |
| All infrastructure from Terraform; plan on PRs | Cloud | KAN-32 |
| Cluster, PostgreSQL + PostGIS, Redis, queues, object storage up in dev | Cloud | KAN-35, KAN-36 |
| Secrets only from the secrets manager through External Secrets | Cloud | KAN-36, KAN-38 |
| Argo CD reverts a manual change | Cloud | KAN-38 |
| Kong routes `/admin/v1`, `/customer/v1`, `/vendor/v1` and returns 429 | Cloud (Kong) + Script (backend groups) | KAN-39; backend limits from KAN-72 |
| Grafana, Loki, Tempo, Sentry show data; test alert reaches email | Cloud | KAN-40 |

## Applications
| Line | How | Evidence / ticket |
|---|---|---|
| Backend: architecture test blocks a cross-module import | Script (main CI green) | Pest arch tests in "quality / PHP quality" |
| Backend: `/health` and `/ready` work | Script (local) / Cloud (dev) | KAN-47 for dev |
| Typed API client `@kiranamart/api-admin` published and used by admin web | Script (published) | Admin uses it since KAN-58 |
| Design system: packages published; Storybook link on every PR | Script (tokens, ui-web) | ui-native paused with mobile (KAN-53); Storybook PR link KAN-51 |
| Admin web: theme, no Clerk, `/login` redirect, permission sidebar | Script (redirect, login to backend) + Manual (screenshots from KAN-57) | HTTPS at admin-dev: KAN-75 |
| Customer web, vendor web build and run | Script (local) | Dev deploy KAN-73, KAN-74 |
| Customer mobile installs | Deferred | Mobile paused: KAN-63 |
| Rollback drill via `git revert` in qc-gitops, timed | Cloud | KAN-78 |

## Business
| Line | How | Evidence / ticket |
|---|---|---|
| BIZ-1 to BIZ-5 started with expected dates | Manual | KAN-64 to KAN-68 |
