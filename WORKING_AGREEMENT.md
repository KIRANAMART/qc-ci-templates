# Team working agreement (KAN-16)

## Sprints
- 2-week sprints in Jira project KAN.
- **Monday (day 1):** sprint planning, 1 hour.
- **Every day:** stand-up, 15 minutes: done yesterday, doing today, blockers.
- **Last Friday:** sprint review / demo (30 min), then retrospective (30 min).

## Definition of Ready (a ticket can enter a sprint when)
- [ ] It has a clear summary, scope in, scope out and acceptance criteria
- [ ] It sits under the right epic and has story points
- [ ] Its dependencies are done or planned earlier in the same sprint
- [ ] Designs / API contract are linked, if needed

## Definition of Done (a ticket is Done when)
- [ ] All acceptance criteria are met and ticked in the PR
- [ ] Code reviewed and approved by at least 1 code owner
- [ ] All PR checks are green (Jira link, acceptance criteria, DoD, secret scan, lint, tests, build)
- [ ] Merged to `main` and deployed to **dev** automatically
- [ ] Docs / README / OpenAPI updated where needed
- [ ] No new critical or high security findings
- [ ] Jira ticket moved to Done

## Pull request rules
- Small PRs: aim for under ~400 changed lines.
- Review within 1 working day. Reviewer comments; the author resolves.
- Squash merge only.

## Story points
Fibonacci: 1, 2, 3, 5, 8, 13. Points measure size, complexity and risk, not hours. Anything above 8 should be split.

## Where things live
- Requirements and design: Claude Docs 01 to 14 (links in the Jira epics and doc 02).
- Code: GitHub org **KIRANAMART** (public repos, so never commit secrets), one repo per app.
- Work tracking: Jira **KAN** board.
