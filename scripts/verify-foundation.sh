#!/usr/bin/env bash
# KAN-69 (VER-1): end-to-end foundation check.
#
# Walks the automatable lines of the kickoff verification checklist (doc 14, section 6) and writes a
# Markdown evidence report you can attach to the Jira ticket. See FOUNDATION_CHECKLIST.md for every line,
# including the manual ones and the ones that wait for the dev cluster.
#
#   GitHub part  (needs `gh auth login`):  rulesets, secret scanning, shared workflows, latest main runs,
#                                          repo files, release config, published packages.
#   Runtime part (needs the apps running): backend probes and API groups, admin/customer/vendor health,
#                                          admin login reaching the backend through the BFF proxy.
#
# Usage:
#   ADMIN_PASSWORD='<your mock password>' scripts/verify-foundation.sh
#   SKIP_RUNTIME=1 scripts/verify-foundation.sh        # GitHub part only
#   SKIP_GITHUB=1  scripts/verify-foundation.sh        # runtime part only
#
# Exit code: 0 when nothing FAILed (SKIP and MANUAL lines do not fail the run), 1 otherwise.
set -uo pipefail

ORG="${ORG:-KIRANAMART}"
BACKEND_URL="${BACKEND_URL:-http://localhost:8001}"
ADMIN_URL="${ADMIN_URL:-http://localhost:3100}"
CUSTOMER_URL="${CUSTOMER_URL:-http://localhost:3200}"
VENDOR_URL="${VENDOR_URL:-http://localhost:3300}"
ADMIN_LOGIN="${ADMIN_LOGIN:-admin@kiranamart.local}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-}"
REPORT="${REPORT:-foundation-report-$(date +%Y%m%d-%H%M).md}"
SKIP_GITHUB="${SKIP_GITHUB:-0}"
SKIP_RUNTIME="${SKIP_RUNTIME:-0}"

REPOS=(qc-ci-templates qc-backend qc-admin-web qc-customer-web qc-customer-mobile qc-vendor-web
  qc-design-system qc-infra-terraform qc-gitops)
# Repos with app code, their shared quality workflow and how they release.
declare -A QUALITY=([qc-backend]=php-quality.yml [qc-admin-web]=node-quality.yml
  [qc-customer-web]=node-quality.yml [qc-vendor-web]=node-quality.yml [qc-design-system]=node-quality.yml)
declare -A RELEASE=([qc-backend]=release-please-config.json [qc-admin-web]=release-please-config.json
  [qc-customer-web]=release-please-config.json [qc-vendor-web]=release-please-config.json
  [qc-design-system]=.changeset/config.json)

PASS=0 FAIL=0 SKIP=0
ROWS=()
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# record AREA CHECK STATUS EVIDENCE
record() {
  local area="$1" check="$2" status="$3" evidence="${4:-}"
  case "$status" in PASS) PASS=$((PASS + 1)) ;; FAIL) FAIL=$((FAIL + 1)) ;; *) SKIP=$((SKIP + 1)) ;; esac
  ROWS+=("| $area | $check | $status | ${evidence//|/\\|} |")
  printf '%-5s %-10s %s %s\n' "$status" "$area" "$check" "${evidence:+($evidence)}"
}

need() { command -v "$1" >/dev/null 2>&1 || { echo "Missing tool: $1" >&2; exit 2; }; }
need curl
need jq

# ---------------------------------------------------------------- GitHub part
# ghx ARGS... -> `gh api ARGS`, retried on transient errors (rate limits, 5xx, network).
# Exit 4 = HTTP 404 (really missing), 1 = still failing after 3 tries.
ghx() {
  local try
  for try in 1 2 3; do
    if gh api "$@" 2>"$TMP/gh-err"; then return 0; fi
    grep -q 'HTTP 404' "$TMP/gh-err" && return 4
    sleep $((try * 2))
  done
  return 1
}

gh_file() { # gh_file REPO PATH -> file content on main, empty when missing
  ghx "repos/$ORG/$1/contents/$2?ref=main" --jq '.content' | base64 -d 2>/dev/null
}

check_repo() {
  local r="$1" url="https://github.com/$ORG/$1"

  local missing=() unknown=() rc
  for f in README.md CLAUDE.md .github/CODEOWNERS .github/pull_request_template.md .github/workflows/pr-checks.yml; do
    ghx "repos/$ORG/$r/contents/$f?ref=main" --silent
    rc=$?
    ((rc == 4)) && missing+=("$f")
    ((rc == 1)) && unknown+=("$f")
  done
  if ((${#missing[@]} + ${#unknown[@]} == 0)); then
    record "$r" "README, CLAUDE.md, CODEOWNERS, PR template, pr-checks" PASS "$url"
  else
    record "$r" "README, CLAUDE.md, CODEOWNERS, PR template, pr-checks" FAIL \
      "${missing[*]:+missing: ${missing[*]} }${unknown[*]:+GitHub API error for: ${unknown[*]}}"
  fi

  # Effective rules on main: PR required, no force push, no deletion (repo rulesets, KAN-17).
  local rules
  rules="$(ghx "repos/$ORG/$r/rules/branches/main" --jq '[.[].type] | join(",")')"
  if [[ ",$rules," == *",pull_request,"* && ",$rules," == *",non_fast_forward,"* && ",$rules," == *",deletion,"* ]]; then
    record "$r" "main: PR required, force push and delete blocked" PASS "$rules"
  else
    record "$r" "main: PR required, force push and delete blocked" FAIL "rules: ${rules:-none}"
  fi

  local sa
  sa="$(ghx "repos/$ORG/$r" --jq '[.security_and_analysis.secret_scanning.status, .security_and_analysis.secret_scanning_push_protection.status] | join(",")')"
  if [[ "$sa" == "enabled,enabled" ]]; then record "$r" "secret scanning + push protection" PASS "$sa"
  else record "$r" "secret scanning + push protection" FAIL "${sa:-unknown}"; fi

  local prchecks
  prchecks="$(gh_file "$r" .github/workflows/pr-checks.yml)"
  if [[ "$r" == qc-ci-templates ]] || grep -q "qc-ci-templates/.github/workflows/pr-governance.yml" <<<"$prchecks"; then
    record "$r" "governance from qc-ci-templates" PASS
  else
    record "$r" "governance from qc-ci-templates" FAIL "pr-checks.yml does not call pr-governance.yml"
  fi
  if [[ "$r" == qc-customer-mobile ]]; then
    record "$r" "security scan from qc-ci-templates (KAN-70)" SKIP "mobile paused, KAN-77"
  elif [[ "$r" == qc-ci-templates ]] || grep -q "security-scan.yml" <<<"$prchecks"; then
    record "$r" "security scan from qc-ci-templates (KAN-70)" PASS
  else
    record "$r" "security scan from qc-ci-templates (KAN-70)" FAIL "pr-checks.yml does not call security-scan.yml"
  fi
  if [[ -n "${QUALITY[$r]:-}" ]]; then
    if grep -q "qc-ci-templates/.github/workflows/${QUALITY[$r]}@v1" <<<"$prchecks"; then
      record "$r" "lint/test via ${QUALITY[$r]}@v1" PASS
    else
      record "$r" "lint/test via ${QUALITY[$r]}@v1" FAIL "not found in pr-checks.yml"
    fi
  fi
  if [[ -n "${RELEASE[$r]:-}" ]]; then
    if ghx "repos/$ORG/$r/contents/${RELEASE[$r]}?ref=main" --silent; then
      record "$r" "release config (${RELEASE[$r]})" PASS
    else
      record "$r" "release config (${RELEASE[$r]})" FAIL "missing"
    fi
  fi

  # Latest run of every workflow on main must not have failed (Dependabot update jobs are not ours).
  local runs bad
  if ! runs="$(ghx "repos/$ORG/$r/actions/runs?branch=main&per_page=50" \
    --jq '[.workflow_runs | map(select(.event != "dynamic")) | group_by(.workflow_id)[] | max_by(.created_at) | {name, conclusion, status, url: .html_url}]')"; then
    record "$r" "latest main workflow runs green" FAIL "GitHub API error: $(head -c 200 "$TMP/gh-err")"
  elif [[ -z "$runs" || "$runs" == "[]" ]]; then
    record "$r" "latest main workflow runs" SKIP "no runs on main"
  else
    bad="$(jq -r '[.[] | select(.conclusion == "failure" or .conclusion == "timed_out") | "\(.name): \(.url)"] | join("; ")' <<<"$runs")"
    if [[ -z "$bad" ]]; then
      record "$r" "latest main workflow runs green" PASS "$(jq -r '[.[] | "\(.name)=\(.conclusion // .status)"] | join(", ")' <<<"$runs")"
    else
      record "$r" "latest main workflow runs green" FAIL "$bad"
    fi
  fi
}

check_packages() {
  local names
  if ! names="$(ghx "orgs/$ORG/packages?package_type=npm&per_page=100" --jq '[.[].name] | join(",")')"; then
    record packages "@kiranamart/* packages published" SKIP "cannot list packages: run gh auth refresh -s read:packages"
    return
  fi
  for p in tokens ui-web api-admin api-customer api-vendor; do
    if [[ ",$names," == *",$p,"* ]]; then record packages "@kiranamart/$p published" PASS "https://github.com/orgs/$ORG/packages"
    else record packages "@kiranamart/$p published" FAIL "not in org npm packages"; fi
  done
}

if [[ "$SKIP_GITHUB" != 1 ]]; then
  need gh
  echo "== GitHub ($ORG)"
  for r in "${REPOS[@]}"; do check_repo "$r"; done
  check_packages
fi

# ---------------------------------------------------------------- Runtime part
# http NAME URL EXPECTED_CODE [extra curl args...] -> records PASS/FAIL, keeps headers in $TMP/h, body in $TMP/b
http() {
  local area="$1" name="$2" url="$3" want="$4"
  shift 4
  local code time
  read -r code time < <(curl -s -o "$TMP/b" -D "$TMP/h" -w '%{http_code} %{time_total}' --max-time 15 "$@" "$url" || echo "000 0")
  if [[ "$code" == "$want" ]]; then
    record "$area" "$name" PASS "$url -> $code in ${time}s"
    return 0
  fi
  record "$area" "$name" FAIL "$url -> $code, expected $want"
  return 1
}

has_header() { grep -qi "^$1:" "$TMP/h"; }
sec_headers() { has_header x-request-id && has_header x-content-type-options; }
is_problem_json() { grep -qi '^content-type: application/problem+json' "$TMP/h"; }
disallows_all() { tr -d '\r' <"$TMP/b" | grep -qi '^disallow: /$'; }

# expect AREA CHECK WHY_IF_FAILED COMMAND... -> PASS when COMMAND succeeds
expect() {
  local area="$1" name="$2" why="$3"
  shift 3
  if "$@"; then record "$area" "$name" PASS; else record "$area" "$name" FAIL "$why"; fi
}

check_backend() {
  if http backend "GET /health" "$BACKEND_URL/health" 200; then
    expect backend "X-Request-Id + security headers" "header missing on /health" sec_headers
  fi
  http backend "GET /ready (database + redis)" "$BACKEND_URL/ready" 200
  for g in admin customer vendor; do
    http backend "GET /$g/v1/health" "$BACKEND_URL/$g/v1/health" 200
  done
  if http backend "unknown route returns problem+json 404" "$BACKEND_URL/admin/v1/kan-69-does-not-exist" 404; then
    expect backend "error body is application/problem+json" "wrong Content-Type" is_problem_json
  fi
}

check_web() { # check_web AREA URL
  if http "$1" "GET /api/health" "$2/api/health" 200; then
    expect "$1" "X-Request-Id + security headers" "header missing on /api/health" sec_headers
  fi
}

check_admin_flow() {
  # No session -> redirected away from the dashboard (to /login or the refresh route).
  local code
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "$ADMIN_URL/dashboard/overview" || echo 000)"
  if [[ "$code" =~ ^30[1278]$ ]]; then record admin "/dashboard without session redirects" PASS "$code"
  else record admin "/dashboard without session redirects" FAIL "got $code"; fi

  if [[ -z "$ADMIN_PASSWORD" ]]; then
    record admin "login reaches backend through BFF proxy" SKIP "set ADMIN_PASSWORD (mock login password)"
    return
  fi
  local body
  body="$(jq -nc --arg i "$ADMIN_LOGIN" --arg p "$ADMIN_PASSWORD" '{identifier: $i, password: $p}')"
  if http admin "POST /api/auth/login (mock auth)" "$ADMIN_URL/api/auth/login" 200 \
    -c "$TMP/jar" -H 'Content-Type: application/json' -H "Origin: $ADMIN_URL" --data-binary "$body"; then
    http admin "login reaches backend: /api/backend/admin/v1/health" \
      "$ADMIN_URL/api/backend/admin/v1/health" 200 -b "$TMP/jar"
  fi
}

check_customer_seo() {
  http customer "GET /robots.txt" "$CUSTOMER_URL/robots.txt" 200
  http customer "GET /sitemap.xml" "$CUSTOMER_URL/sitemap.xml" 200
}

check_vendor_private() {
  if http vendor "GET /robots.txt" "$VENDOR_URL/robots.txt" 200; then
    expect vendor "robots.txt disallows everything" "no 'Disallow: /'" disallows_all
  fi
}

if [[ "$SKIP_RUNTIME" != 1 ]]; then
  echo "== Runtime"
  check_backend
  check_web admin "$ADMIN_URL"
  check_admin_flow
  check_web customer "$CUSTOMER_URL"
  check_customer_seo
  check_web vendor "$VENDOR_URL"
  check_vendor_private
fi

# ---------------------------------------------------------------- Report
{
  echo "# Foundation check (KAN-69)"
  echo
  echo "Run $(date -u +%Y-%m-%dT%H:%MZ) by \`scripts/verify-foundation.sh\` (qc-ci-templates $(git -C "$(dirname "$0")" rev-parse --short HEAD 2>/dev/null || echo unknown))."
  echo "Backend $BACKEND_URL, admin $ADMIN_URL, customer $CUSTOMER_URL, vendor $VENDOR_URL."
  echo
  echo "**$PASS passed, $FAIL failed, $SKIP skipped.** Manual and cloud lines: see FOUNDATION_CHECKLIST.md."
  echo
  echo "| Area | Check | Result | Evidence |"
  echo "|---|---|---|---|"
  printf '%s\n' "${ROWS[@]}"
} >"$REPORT"

echo
echo "$PASS passed, $FAIL failed, $SKIP skipped. Report: $REPORT"
((FAIL == 0))
