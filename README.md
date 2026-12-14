# qc-ci-templates

Reusable GitHub Actions workflows shared by every KiranaMart repo (PR governance, and later build, scan, sign, deploy).

Part of the **KiranaMart** quick commerce platform. Work is tracked in Jira project **KAN**.

## How we work
- Branch from a Jira ticket: `KAN-123-short-name`
- PR title: `feat(KAN-123): Short title` in repos with automatic releases (KAN-21), else `KAN-123: Short title`
- Every PR must pass the automatic checks: Jira link, Jira acceptance criteria ticked, Definition of Done ticked, secret scan.

Read [CONTRIBUTING.md](CONTRIBUTING.md) before your first PR, and the [working agreement](https://github.com/KIRANAMART/qc-ci-templates/blob/main/WORKING_AGREEMENT.md).

> This repository is **public**. Never commit secrets, keys, passwords or customer data.

## Foundation check (KAN-69)

`scripts/verify-foundation.sh` checks all 9 repos on GitHub (rulesets, secret scanning, shared workflows,
latest main runs, release config, packages) and the locally running apps (backend probes and API groups,
admin/customer/vendor health, admin login reaching the backend). It writes a Markdown evidence report.
[FOUNDATION_CHECKLIST.md](FOUNDATION_CHECKLIST.md) maps every line of doc 14 section 6 to the script,
a manual check or the ticket that closes it. Needs `gh`, `curl` and `jq`.
