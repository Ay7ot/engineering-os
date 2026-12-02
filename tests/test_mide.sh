#!/usr/bin/env bash
# Tests for scripts/mide. Fast, hermetic, no network.
# Run: bash tests/test_mide.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENG="$REPO_ROOT/scripts/mide"

pass=0
fail=0
ok() { printf '  PASS: %s\n' "$1"; pass=$((pass + 1)); }
no() { printf '  FAIL: %s\n' "$1"; fail=$((fail + 1)); }

expect_eq() { # $1 desc, $2 expected, $3 actual
  if [ "$2" = "$3" ]; then ok "$1"; else no "$1 (expected [$2], got [$3])"; fi
}

expect_contains() { # $1 desc, $2 needle, $3 haystack
  case "$3" in
    *"$2"*) ok "$1" ;;
    *) no "$1 (missing [$2] in [$3])" ;;
  esac
}

expect_missing() { # $1 desc, $2 needle, $3 haystack
  case "$3" in
    *"$2"*) no "$1 (unexpected [$2])" ;;
    *) ok "$1" ;;
  esac
}

echo "test_mide: syntax"
if bash -n "$ENG"; then ok "scripts/mide parses"; else no "scripts/mide parses"; fi

echo "test_mide: usage"
out="$("$ENG" bogus-command 2>&1 || true)"
expect_contains "unknown command prints usage" "usage: mide" "$out"

echo "test_mide: health (isolated data dir)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export MIDE_DATA="$TMP/data"
# Hermetic: health also inspects Claude Code config under $HOME.
export HOME="$TMP/home"
unset CLAUDE_CONFIG_DIR XDG_CONFIG_HOME
out="$("$ENG" health 2>&1 || true)"
expect_contains "health reports engine path" "Engine:" "$out"
expect_contains "health reports data path" "Data:" "$out"
expect_contains "health MCP responds" "ok: mide-memory MCP responds" "$out"
# These lines come after the last possible early abort, so they catch truncation.
expect_contains "health reaches default agent line" "Default agent:" "$out"
expect_contains "health reaches commands line" "Commands synced:" "$out"
if [ -f "$REPO_ROOT/commands/worktree.md" ]; then
  ok "worktree command definition exists"
else
  no "worktree command definition exists"
fi

echo "test_mide: relative data dir rejected"
out="$(MIDE_DATA=relative "$ENG" health 2>&1 || true)"
expect_contains "relative data dir rejected by the CLI" "must be an absolute path" "$out"

echo "test_mide: compatibility shims forward"
out="$("$REPO_ROOT/scripts/eng" health 2>&1 || true)"
expect_contains "eng shim warns" 'now `mide`' "$out"
expect_contains "eng shim forwards health" "Health checks" "$out"
out="$(python3 "$REPO_ROOT/scripts/eos_sync.py" targets --engine "$REPO_ROOT" --data "$TMP/data" 2>&1 || true)"
expect_contains "eos_sync shim forwards targets" "opencode" "$out"

echo "test_mide: alias migration"
mkdir -p "$TMP/bin" "$TMP/home"
printf '#!/bin/sh\necho 2.0.18\n' > "$TMP/bin/opencode"
chmod +x "$TMP/bin/opencode"
printf '#!/bin/sh\nexit 127\n' > "$TMP/bin/claude"
chmod +x "$TMP/bin/claude"
printf '# user\n# EngineeringOS\nalias eng="%s/scripts/eng"\n' "$REPO_ROOT" > "$TMP/home/.zshrc"
PATH="$TMP/bin:$PATH" HOME="$TMP/home" "$ENG" setup >"$TMP/setup.out" 2>&1 || true
rc="$(cat "$TMP/home/.zshrc")"
expect_contains "mide alias added" 'alias mide=' "$rc"
expect_missing "old eng alias removed" 'alias eng=' "$rc"
expect_missing "old alias comment removed" '# EngineeringOS' "$rc"
expect_contains "user rc content preserved" '# user' "$rc"

echo "test_mide: foreign eng alias preserved"
printf 'alias eng="npm run engage"\n' > "$TMP/home/.zshrc"
PATH="$TMP/bin:$PATH" HOME="$TMP/home" "$ENG" setup >"$TMP/setup-foreign.out" 2>&1 || true
rc="$(cat "$TMP/home/.zshrc")"
expect_contains "foreign alias preserved" 'alias eng="npm run engage"' "$rc"
expect_contains "mide alias added next to foreign alias" 'alias mide=' "$rc"

echo "test_mide: foreign aliases containing old-name text are preserved"
printf '%s\n' 'alias eng="cd ~/EngineeringOS"' 'alias eng="sudo /opt/scripts/engine"' > "$TMP/home/.zshrc"
PATH="$TMP/bin:$PATH" HOME="$TMP/home" "$ENG" setup >"$TMP/setup-foreign2.out" 2>&1 || true
rc="$(cat "$TMP/home/.zshrc")"
expect_contains "foreign EngineeringOS alias preserved" 'alias eng="cd ~/EngineeringOS"' "$rc"
expect_contains "foreign scripts/eng substring preserved" 'alias eng="sudo /opt/scripts/engine"' "$rc"
expect_contains "mide alias added next to foreign aliases" 'alias mide=' "$rc"

echo "test_mide: existing mide alias removes the stale managed eng alias"
printf 'alias eng="%s/scripts/eng"\nalias mide="/old/scripts/mide"\n' "$REPO_ROOT" > "$TMP/home/.zshrc"
PATH="$TMP/bin:$PATH" HOME="$TMP/home" "$ENG" setup >"$TMP/setup-both.out" 2>&1 || true
rc="$(cat "$TMP/home/.zshrc")"
expect_missing "managed eng alias removed" 'alias eng=' "$rc"
expect_contains "existing mide alias kept" 'alias mide="/old/scripts/mide"' "$rc"

echo "test_mide: conditional eng alias is commented, not deleted"
printf 'if [ -n "$X" ]; then\n  alias eng="%s/scripts/eng"\nfi\n' "$REPO_ROOT" > "$TMP/home/.zshrc"
PATH="$TMP/bin:$PATH" HOME="$TMP/home" "$ENG" setup >"$TMP/setup-cond.out" 2>&1 || true
rc="$(cat "$TMP/home/.zshrc")"
expect_contains "conditional alias kept as comment" '  # alias eng=' "$rc"
expect_contains "conditional block terminator preserved" 'fi' "$rc"
expect_contains "mide alias added outside the block" 'alias mide=' "$rc"

echo "test_mide: worktree new/list/close in a scratch repo"
SCRATCH="$TMP/scratch"
mkdir -p "$SCRATCH"
git -C "$SCRATCH" init -q -b main
git -C "$SCRATCH" config user.email "test@example.com"
git -C "$SCRATCH" config user.name "Test"
printf 'hello\n' > "$SCRATCH/README.md"
git -C "$SCRATCH" add -A
git -C "$SCRATCH" commit -qm "init"

out="$("$ENG" worktree new demo --repo "$SCRATCH" --base main 2>&1 || true)"
expect_contains "worktree new reports branch" "branch: feat/demo" "$out"
wt="$TMP/scratch-demo-wt"
if [ -d "$wt" ]; then ok "worktree directory created"; else no "worktree directory created"; fi
if git -C "$SCRATCH" show-ref --verify --quiet refs/heads/feat/demo; then
  ok "feature branch created"
else
  no "feature branch created"
fi

out="$("$ENG" worktree list --repo "$SCRATCH" 2>&1 || true)"
expect_contains "worktree list shows git worktrees" "git worktree list" "$out"

# Idempotency: a second run must not duplicate or crash. The first guard hit is
# the branch-exists guard, which is the correct behavior for a re-run.
out="$("$ENG" worktree new demo --repo "$SCRATCH" --base main 2>&1 || true)"
expect_contains "worktree new is idempotent" "branch already exists" "$out"

# Type collision: same slug, different type must be refused.
out="$("$ENG" worktree new demo --repo "$SCRATCH" --type fix --base main 2>&1 || true)"
expect_contains "type collision refused" "refusing to reuse" "$out"

# Dirty worktree close must be refused.
printf 'dirty\n' > "$wt/dirty.txt"
out="$("$ENG" worktree close demo --repo "$SCRATCH" 2>&1 || true)"
expect_contains "dirty close refused" "uncommitted changes" "$out"

out="$("$ENG" worktree close demo --repo "$SCRATCH" --force --delete-branch 2>&1 || true)"
expect_contains "forced close succeeds" "closed demo" "$out"
if [ -d "$wt" ]; then no "worktree directory removed"; else ok "worktree directory removed"; fi

# Not a git repo must fail clearly, not silently.
out="$("$ENG" worktree list --repo "$TMP" 2>&1 || true)"
expect_contains "non-git repo reports clearly" "not a git repo" "$out"

echo "test_mide: repo-protect (stubbed gh, no network)"
# Stub gh so we exercise the CLI logic without touching GitHub. It parses the
# real `gh api [-X METHOD] PATH [--input FILE]` shape, so the CLI's own arg
# construction is what is under test.
STUB="$TMP/bin"
mkdir -p "$STUB"
cat > "$STUB/gh" <<'STUBEOF'
#!/usr/bin/env bash
# Minimal gh stub. Driven by $GH_STUB_MODE: empty | create | update | drift.
method="GET"; path=""; input=""
while [ $# -gt 0 ]; do
  case "$1" in
    api) shift ;;
    -X) method="$2"; shift 2 ;;
    --input) input="$2"; shift 2 ;;
    -*) shift ;;
    *) path="$1"; shift ;;
  esac
done
mode="${GH_STUB_MODE:-empty}"
case "$mode" in
  empty)
    # GET list -> no rulesets yet; any write -> created.
    if [ "$method" = "GET" ] && [ "$path" = "repos/x/y/rulesets" ]; then echo '[]'; else echo '{"id":1}'; fi
    ;;
  update)
    if [ "$method" = "GET" ] && [ "$path" = "repos/x/y/rulesets" ]; then echo '[{"id":1,"name":"protect-main"}]'; else echo '{"id":1}'; fi
    ;;
  drift)
    case "$path" in
      repos/x/y/rulesets) echo '[{"id":1,"name":"protect-main"}]' ;;
      repos/x/y/rulesets/1)
        # Same policy the file declares, plus an extra field GitHub adds.
        echo '{"name":"protect-main","enforcement":"active","conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},"bypass_actors":[{"actor_type":"RepositoryRole","actor_id":5,"bypass_mode":"always"}],"rules":[{"type":"deletion"},{"type":"non_fast_forward"},{"type":"required_linear_history"},{"type":"pull_request","parameters":{"required_approving_review_count":1,"dismiss_stale_reviews_on_push":true,"require_last_push_approval":true,"require_code_owner_review":false,"required_review_thread_resolution":true,"allowed_merge_methods":["squash","rebase"],"extra_github_field":true}},{"type":"required_status_checks","parameters":{"strict_required_status_checks_policy":true,"do_not_enforce_on_create":true,"required_status_checks":[{"context":"ci","integration_id":15368}]}}]}' ;;
      *) echo '{}' ;;
    esac
    ;;
  *) echo '[]' ;;
esac
STUBEOF
chmod +x "$STUB/gh"
export PATH="$STUB:$PATH"

out="$(GH_STUB_MODE=empty "$ENG" repo-protect --repo x/y --file "$REPO_ROOT/.github/ruleset.json" 2>&1 || true)"
expect_contains "repo-protect creates when absent" "created" "$out"

out="$(GH_STUB_MODE=update "$ENG" repo-protect --repo x/y --file "$REPO_ROOT/.github/ruleset.json" 2>&1 || true)"
expect_contains "repo-protect updates when present" "updated" "$out"

# Extra fields in the GitHub response must NOT read as drift.
out="$(GH_STUB_MODE=drift "$ENG" repo-protect --check --repo x/y --file "$REPO_ROOT/.github/ruleset.json" 2>&1 || true)"
expect_contains "repo-protect --check tolerates extra server fields" "IN SYNC" "$out"

# Missing origin remote must produce the friendly error, not a silent abort.
# Point the CLI's engine home at a scratch repo that has no origin remote.
FAKE_ENG="$TMP/engine"
mkdir -p "$FAKE_ENG/.github"
cp "$REPO_ROOT/.github/ruleset.json" "$FAKE_ENG/.github/ruleset.json"
git -C "$FAKE_ENG" init -q -b main
out="$(GH_STUB_MODE=empty MIDE_HOME="$FAKE_ENG" "$ENG" repo-protect 2>&1 || true)"
expect_contains "repo-protect without origin errors clearly" "pass --repo" "$out"

# Invalid --repo must be rejected.
out="$(GH_STUB_MODE=empty "$ENG" repo-protect --repo 'evil;rm' --file "$REPO_ROOT/.github/ruleset.json" 2>&1 || true)"
expect_contains "repo-protect rejects invalid repo" "pass --repo" "$out"

# Missing gh binary must be reported clearly (PATH without the stub).
out="$(PATH="/usr/bin:/bin" "$ENG" repo-protect --repo x/y --file "$REPO_ROOT/.github/ruleset.json" 2>&1 || true)"
expect_contains "repo-protect reports missing gh" "gh" "$out"

echo
echo "test_mide: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
