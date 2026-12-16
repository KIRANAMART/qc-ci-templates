# Security baseline (KAN-70, VER-2)

Checked on 13 Dec 2026 for every KiranaMart repo. Re-run this check before each release freeze.
Pen test is out of scope (later).

## Result per repo

| Check | ci-templates | backend | admin-web | customer-web | vendor-web | design-system | infra-terraform | gitops | customer-mobile |
|---|---|---|---|---|---|---|---|---|---|
| Ruleset on `main` (PR only, no force push, no delete, squash) | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| Required checks: governance + gitleaks | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| CODEOWNERS (`* @rai2788`) | yes | yes | yes | yes | yes | yes | yes | yes | yes |
| Required reviews | 0 (one developer, see gaps) | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Secret scan of full Git history (gitleaks 8.28, all branches) | clean | clean | clean | clean | clean | clean | clean | clean | clean |
| Secret scanning + push protection (GitHub) | settings step | settings step | settings step | settings step | settings step | settings step | settings step | settings step | settings step |
| Dependabot alerts + security updates | settings step | settings step | settings step | settings step | settings step | settings step | settings step | settings step | settings step |
| Dependabot version updates | actions | actions, composer, npm | actions, npm | actions, npm | actions, npm | actions, npm | actions | actions | actions (app later) |
| SAST in PR checks (`security-scan.yml`) | yes | yes | yes | yes | yes | yes | yes | yes | with KAN-63 |
| Open critical/high: dependencies (composer/pnpm audit) | none | none | none | none | none | none | n/a | n/a | n/a |
| Open critical/high: SAST (Semgrep ERROR) | 0 (3 fixed) | 0 (4 fixed) | 0 | 0 | 0 | 0 | 0 | 0 | n/a |

"settings step" = switched on by the repo admin in Settings > Advanced Security (free for public repos); see the KAN-70 guide.

## Fixed in KAN-70
- GitHub Actions shell injection: workflow inputs and PR values now reach scripts through `env:` (php-quality, pr-governance gitleaks step, qc-backend "Planned client versions").
- qc-backend `OutboxMessage` had open mass assignment (`$guarded = []`); now an explicit `$fillable`.
- qc-backend session cookie: HTTPS-only by default (`SESSION_SECURE_COOKIE` default true), host-only domain by default.

## Added after KAN-70
- Container images (KAN-28): `container-image.yml` fails a PR on CRITICAL (fixable) vulnerabilities in the image and lockfiles (Trivy 0.69.3 CLI, pinned + checksum); after merge the image goes to GHCR with the workflow token, signed with cosign keyless (OIDC) and a signed CycloneDX SBOM attestation. Web runtime images drop npm/npx/corepack.

## Not in place yet (gap tickets)
| Item | Why not now | Ticket |
|---|---|---|
| No long-lived AWS keys, OIDC only | No AWS accounts yet | KAN-31, KAN-33 |
| MFA on AWS | No AWS accounts yet | KAN-31 |
| 1 required approval + code-owner review | Only one developer; GitHub blocks self-approval | KAN-76 |
| Mobile repo security scan + Dependabot npm | App code skipped for now | KAN-77 (with KAN-63) |
| MFA on GitHub, Jira (Atlassian), Google accounts | Personal account setting, confirm by owner | KAN-70 guide step |
