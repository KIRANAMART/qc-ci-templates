# Developer setup: Claude Code (KAN-22, KAN-25)

## Install (once)
```bash
curl -fsSL https://claude.ai/install.sh | bash
claude --version
```

## Superpowers (no manual install)
Every repo's `.claude/settings.json` lists the `superpowers-marketplace` and enables `superpowers@superpowers-marketplace`.
Run `claude` in a repo, choose **Trust this folder**, and accept the prompt to install the marketplace/plugin. Check with `/plugin` (superpowers is listed and enabled).

## Workflow for a ticket
1. Tell Claude: "Use superpowers brainstorming for KAN-123: <ticket text>". Claude asks questions one at a time and writes a short design.
2. Claude uses **writing-plans** to turn the design into small steps, then **test-driven-development** and **requesting-code-review** while building.
3. Open the PR as usual (Jira key, AC, DoD).

## Project skills
| Repo | Skill | Use it for |
|---|---|---|
| qc-backend | `new-backend-module` | a new module under `app/Modules` |
| qc-backend | `new-api-endpoint` | a new `/admin|customer|vendor/v1` endpoint + test + OpenAPI |
| qc-admin-web | `new-admin-page` | a real screen under `/dashboard` |

Claude picks them on its own when the task matches; you can also type `/new-api-endpoint`. They live in `.claude/skills/<name>/SKILL.md` in each repo.
