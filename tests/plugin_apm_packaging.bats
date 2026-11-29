#!/usr/bin/env bats
# Offline packaging, security, catalog parity, and functional hook suite for
# OpenAPM / Claude / Codex tool plugins in `plugins/*/` (`artagon/homebrew-aitools`).
#
# Enforces strict environment isolation (non-git temp directories, unset client
# home overrides, `APM_E2E_TESTS=1`, `env -u CI`, `--no-policy`) so zero live
# dotfiles or network endpoints are touched.

setup_file() {
  bats_require_minimum_version 1.5.0
  unset CLAUDE_CONFIG_DIR CODEX_HOME COPILOT_HOME GEMINI_CLI_HOME OPENCODE_CONFIG_DIR

  PLUGIN_REPO_ROOT="${BATS_REPO_ROOT:-$(cd "${BATS_TEST_DIRNAME}/.." && pwd -P)}"
  export PLUGIN_REPO_ROOT

  PLUGIN_BASH32="${BATS_BASH32:-/bin/bash}"
  PLUGIN_HAS_BASH32=0
  if [[ -x "${PLUGIN_BASH32}" ]] && "${PLUGIN_BASH32}" -c '(( BASH_VERSINFO[0] == 3 ))' 2>/dev/null; then
    PLUGIN_HAS_BASH32=1
  fi
  if [[ "$(uname -s)" == "Darwin" ]] && [[ "${PLUGIN_HAS_BASH32}" -ne 1 ]]; then
    echo "macOS Bash 3.2 interpreter not found or invalid: ${PLUGIN_BASH32}" >&2
    return 1
  fi
  export PLUGIN_BASH32 PLUGIN_HAS_BASH32

  PLUGIN_MODERN_BASH="${BATS_MODERN_BASH:-}"
  if [[ -z "${PLUGIN_MODERN_BASH}" ]]; then
    local candidate=""
    for candidate in /opt/homebrew/bin/bash /usr/local/bin/bash "$(command -v bash)"; do
      if [[ -x "${candidate}" ]] && "${candidate}" -c '(( BASH_VERSINFO[0] >= 5 ))' 2>/dev/null; then
        PLUGIN_MODERN_BASH="${candidate}"
        break
      fi
    done
  fi
  if [[ -z "${PLUGIN_MODERN_BASH}" ]] || [[ ! -x "${PLUGIN_MODERN_BASH}" ]] || ! "${PLUGIN_MODERN_BASH}" -c '(( BASH_VERSINFO[0] >= 5 ))' 2>/dev/null; then
    echo "Modern Bash 5+ interpreter not found or invalid: ${PLUGIN_MODERN_BASH:-unset}" >&2
    return 1
  fi
  export PLUGIN_MODERN_BASH

  PLUGIN_RUBY_BIN="$(command -v ruby || true)"
  if [[ -z "${PLUGIN_RUBY_BIN}" ]] && command -v brew >/dev/null 2>&1; then
    PLUGIN_RUBY_BIN="$(brew --repo)/Library/Homebrew/vendor/portable-ruby/current/bin/ruby"
  fi
  if [[ -z "${PLUGIN_RUBY_BIN}" ]] || [[ ! -x "${PLUGIN_RUBY_BIN}" ]]; then
    echo "ruby is required for YAML/Markdown/Formula validation" >&2
    return 1
  fi
  export PLUGIN_RUBY_BIN

  PLUGIN_APM_BIN="${BATS_APM_BIN:-$(command -v apm || true)}"
  if [[ "${BATS_REQUIRE_APM:-0}" == "1" ]] && { [[ -z "${PLUGIN_APM_BIN}" ]] || [[ ! -x "${PLUGIN_APM_BIN}" ]]; }; then
    echo "BATS_REQUIRE_APM=1 set, but apm executable not found on PATH" >&2
    return 1
  fi
  export PLUGIN_APM_BIN
}

setup() {
  if [[ "${BATS_TEST_DESCRIPTION}" == *"(bash 3.2):"* ]] && [[ "${PLUGIN_HAS_BASH32:-0}" -ne 1 ]]; then
    skip "macOS Bash 3.2 interpreter is not installed on $(uname -s)"
  fi

  unset CLAUDE_CONFIG_DIR CODEX_HOME COPILOT_HOME GEMINI_CLI_HOME OPENCODE_CONFIG_DIR
  export GIT_CONFIG_GLOBAL=/dev/null
  export GIT_CONFIG_NOSYSTEM=1

  TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/apm-plugin-bats.XXXXXX")"
  if git -C "${TEST_ROOT}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "Isolated temp root must not reside inside a git working tree: ${TEST_ROOT}" >&2
    return 1
  fi

  TEST_TMP="${TEST_ROOT}/tmp"
  export HOME="${TEST_ROOT}/home"
  export APM_HOME="${TEST_ROOT}/apm-home"
  export XDG_CONFIG_HOME="${TEST_ROOT}/xdg-config"
  export XDG_CACHE_HOME="${TEST_ROOT}/xdg-cache"
  export XDG_STATE_HOME="${TEST_ROOT}/xdg-state"
  export XDG_DATA_HOME="${TEST_ROOT}/xdg-data"
  export TMPDIR="${TEST_TMP}"
  export APM_E2E_TESTS=1

  mkdir -p \
    "${TEST_TMP}" \
    "${HOME}" \
    "${APM_HOME}" \
    "${XDG_CONFIG_HOME}" \
    "${XDG_CACHE_HOME}" \
    "${XDG_STATE_HOME}" \
    "${XDG_DATA_HOME}"
  export TEST_ROOT TEST_TMP
}

teardown() {
  if [[ -n "${TEST_ROOT:-}" && -d "${TEST_ROOT}" ]]; then
    rm -rf -- "${TEST_ROOT}" || true
  fi
}

expected_plugins() {
  printf '%s\n' \
    artagon-ast-grep \
    artagon-basic-memory \
    artagon-ck \
    artagon-entire-graph \
    artagon-fff \
    artagon-herdr \
    artagon-hindsight \
    artagon-minijinja \
    artagon-qmd \
    artagon-squeez \
    artagon-tgrep
}

require_apm_or_skip() {
  if [[ -z "${PLUGIN_APM_BIN:-}" ]] || [[ ! -x "${PLUGIN_APM_BIN}" ]]; then
    skip "apm CLI not installed on host (set BATS_REQUIRE_APM=1 in CI)"
  fi
}

run_apm() {
  env \
    -u CI \
    -u CLAUDE_CONFIG_DIR \
    -u CODEX_HOME \
    -u COPILOT_HOME \
    -u GEMINI_CLI_HOME \
    -u OPENCODE_CONFIG_DIR \
    GIT_CONFIG_GLOBAL=/dev/null \
    GIT_CONFIG_NOSYSTEM=1 \
    HOME="${HOME}" \
    APM_HOME="${APM_HOME}" \
    XDG_CONFIG_HOME="${XDG_CONFIG_HOME}" \
    XDG_CACHE_HOME="${XDG_CACHE_HOME}" \
    XDG_STATE_HOME="${XDG_STATE_HOME}" \
    XDG_DATA_HOME="${XDG_DATA_HOME}" \
    TMPDIR="${TEST_TMP}" \
    APM_E2E_TESTS=1 \
    "${PLUGIN_APM_BIN}" "$@"
}

# Verify Pattern 3 `resource "artagon-plugins"` commit pins in Formula/*.rb against HEAD.
verify_pattern3_formula_pins() {
  local repo_root="$1"
  "${PLUGIN_RUBY_BIN}" - "${repo_root}" <<'RUBY'
repo_root = ARGV.fetch(0)
formula_dir = File.join(repo_root, "Formula")
exit 0 unless File.directory?(formula_dir)

FORMULA_TO_PLUGIN = {
  "ast-grep-valhalla" => "artagon-ast-grep",
  "fff-mcp" => "artagon-fff",
  "minijinja-cli" => "artagon-minijinja",
  "python-minijinja" => "artagon-minijinja"
}.freeze

errors = []
Dir.glob(File.join(formula_dir, "*.rb")).sort.each do |formula_path|
  src = File.read(formula_path)
  next unless src.include?('resource "artagon-plugins"')

  formula_name = File.basename(formula_path, ".rb")
  m = src.match(%r{resource\s+"artagon-plugins"\s+do.*?url\s+"https://github\.com/artagon/homebrew-aitools/archive/([0-9a-f]{40})\.tar\.gz"}m)
  unless m
    errors << "#{formula_path}: resource \"artagon-plugins\" must pin a 40-hex archive URL on artagon/homebrew-aitools"
    next
  end
  pin_sha = m[1]

  unless system("git", "-C", repo_root, "cat-file", "-e", "#{pin_sha}^{commit}", out: File::NULL, err: File::NULL)
    errors << "#{formula_path}: pinned commit #{pin_sha} does not exist in git history"
    next
  end

  mapped = FORMULA_TO_PLUGIN.fetch(formula_name, "artagon-#{formula_name}")
  plugin_refs = src.scan(%r{plugins/(artagon-[a-z0-9-]+)}).flatten
  plugin_refs << mapped if File.directory?(File.join(repo_root, "plugins", mapped))
  plugin_refs = plugin_refs.uniq

  plugin_refs.each do |plugin_name|
    plugin_rel = File.join("plugins", plugin_name)
    unless File.directory?(File.join(repo_root, plugin_rel))
      errors << "#{formula_path}: referenced plugin directory #{plugin_rel} does not exist"
      next
    end
    pin_tree = IO.popen(["git", "-C", repo_root, "rev-parse", "#{pin_sha}:#{plugin_rel}"], err: File::NULL, &:read).strip
    head_tree = IO.popen(["git", "-C", repo_root, "rev-parse", "HEAD:#{plugin_rel}"], err: File::NULL, &:read).strip
    if pin_tree.empty? || head_tree.empty? || pin_tree != head_tree
      errors << "#{formula_path}: #{plugin_rel} tree drifted since pinned commit #{pin_sha} (pin=#{pin_tree}, head=#{head_tree})"
    end
  end
end

unless errors.empty?
  errors.each { |e| warn(e) }
  exit 1
end
RUBY
}

setup_hook_sandbox_bin() {
  local shell_bin="$1"
  local bin_dir="$2"
  rm -rf -- "${bin_dir}"
  mkdir -p -- "${bin_dir}"

  local cmd="" resolved=""
  for cmd in basename cat chmod cut date dirname env find grep head lipo mkdir mktemp mv ps rm rmdir sh sha256sum shasum sleep stat tr uname wc jq; do
    resolved="$(command -v "${cmd}" || true)"
    if [[ -n "${resolved}" ]]; then
      ln -sf "${resolved}" "${bin_dir}/${cmd}"
    fi
  done
  ln -sf "${shell_bin}" "${bin_dir}/bash"

  # Stub `tgrep` that reports a ready offline index on `status` and logs `index` invocations.
  cat >"${bin_dir}/tgrep" <<'EOF'
#!/bin/sh
case "${1:-}" in
  --version | -V)
    printf 'tgrep 1.2.9\n'
    exit 0
    ;;
  status)
    printf 'Status: Ready\n'
    exit 0
    ;;
  index)
    if [ -n "${TGREP_SPY_LOG:-}" ]; then
      printf 'tgrep %s\n' "$*" >>"${TGREP_SPY_LOG}"
    fi
    exit 0
    ;;
  *)
    exit 1
    ;;
esac
EOF
  chmod 0755 "${bin_dir}/tgrep"

  # Spy `ck` stub returning ready --status-json and logging invocations to CK_SPY_LOG.
  cat >"${bin_dir}/ck" <<'EOF'
#!/bin/sh
if [ -n "${CK_SPY_LOG:-}" ]; then
  printf 'ck %s\n' "$*" >>"${CK_SPY_LOG}"
fi
case "${1:-}" in
  --status-json)
    jq -c -n --arg path "${2:-}" '{path:$path,index_exists:true}'
    exit 0
    ;;
  --index)
    exit 0
    ;;
  *)
    exit 0
    ;;
esac
EOF
  chmod 0755 "${bin_dir}/ck"
}

run_plugin_hook() {
  local shell_bin="$1"
  local bin_dir="$2"
  local plugin_name="$3"
  local hook_event="$4"
  local work_cwd="$5"

  local plugin_dir="${PLUGIN_REPO_ROOT}/plugins/${plugin_name}"
  local hooks_json="${plugin_dir}/hooks/hooks.json"
  local raw_cmd=""
  raw_cmd="$(jq -r --arg ev "${hook_event}" '.hooks[$ev][0].hooks[0].command' "${hooks_json}")"
  # Literal "${CLAUDE_PLUGIN_ROOT}/hooks/..." token in hooks.json is matched before expansion.
  # shellcheck disable=SC2016
  if [[ "${raw_cmd}" != '"${CLAUDE_PLUGIN_ROOT}/hooks/'*'"'* ]]; then
    # shellcheck disable=SC2016
    printf 'Hook command for %s/%s must quote "${CLAUDE_PLUGIN_ROOT}/hooks/..." path (got: %s)\n' \
      "${plugin_name}" "${hook_event}" "${raw_cmd}" >&2
    return 1
  fi

  local after_open="${raw_cmd#\"}"
  local raw_script="${after_open%%\"*}"
  local raw_args="${after_open#*\"}"
  local script_path="${raw_script//\$\{CLAUDE_PLUGIN_ROOT\}/${plugin_dir}}"
  local -a cmd_tokens=("${script_path}")
  if [[ -n "${raw_args// /}" ]]; then
    local -a extra_args=()
    IFS=' ' read -r -a extra_args <<<"${raw_args}"
    cmd_tokens+=("${extra_args[@]}")
  fi

  if [[ "${#cmd_tokens[@]}" -eq 0 ]] || [[ ! -x "${cmd_tokens[0]}" ]]; then
    printf 'Missing or non-executable hook entrypoint: %s\n' "${raw_cmd}" >&2
    return 1
  fi

  local -a env_args=(
    "HOME=${HOME}"
    "TMPDIR=${TEST_TMP}"
    "XDG_CACHE_HOME=${XDG_CACHE_HOME}"
    "XDG_STATE_HOME=${XDG_STATE_HOME}"
    "PATH=${bin_dir}"
    "LC_ALL=C"
    "CLAUDE_PLUGIN_ROOT=${plugin_dir}"
    "CK_EMBEDDINGS=yes"
  )
  if [[ -n "${ARTAGON_CK_WARMUP:-}" ]]; then
    env_args+=("ARTAGON_CK_WARMUP=${ARTAGON_CK_WARMUP}")
  fi
  if [[ -n "${CK_SPY_LOG:-}" ]]; then
    env_args+=("CK_SPY_LOG=${CK_SPY_LOG}")
  fi
  if [[ -n "${TGREP_SPY_LOG:-}" ]]; then
    env_args+=("TGREP_SPY_LOG=${TGREP_SPY_LOG}")
  fi

  (
    cd "${work_cwd}" || exit 1
    env -i "${env_args[@]}" "${shell_bin}" "${cmd_tokens[@]}"
  )
}

case_herdr_guard_functional() {
  local shell_bin="$1"
  local bin_dir="${TEST_ROOT}/hook-bin"
  local work_cwd="${TEST_ROOT}/herdr-work"
  mkdir -p "${work_cwd}"
  setup_hook_sandbox_bin "${shell_bin}" "${bin_dir}"

  # 1. Safe non-herdr command exits 0 with empty stdout.
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" \
    <<<'{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"git status"}}'
  [ "${status}" -eq 0 ]
  [ -z "${output}" ]

  # 2. Unicode-escaped `\u0068erdr` bypass attempt is caught and returns `ask`.
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" \
    <<<'{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"\u0068erdr session stop"}}'
  [ "${status}" -eq 0 ]
  jq -e '.hookSpecificOutput.permissionDecision == "ask"' <<<"${output}" >/dev/null

  # 3. `rtk proxy` wrapper around destructive herdr verb returns `ask`.
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" \
    <<<'{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"rtk proxy herdr session stop"}}'
  [ "${status}" -eq 0 ]
  jq -e '.hookSpecificOutput.permissionDecision == "ask"' <<<"${output}" >/dev/null

  # 4. Global `--session <name>` option before guarded verb returns `ask`.
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" \
    <<<'{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"herdr --session swarm-1 pane close"}}'
  [ "${status}" -eq 0 ]
  jq -e '.hookSpecificOutput.permissionDecision == "ask"' <<<"${output}" >/dev/null

  # 5. Codex envelope (`turn_id`) maps `ask` fallback to `deny`.
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" \
    <<<'{"turn_id":"turn-101","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"herdr session delete"}}'
  [ "${status}" -eq 0 ]
  jq -e '.hookSpecificOutput.permissionDecision == "deny"' <<<"${output}" >/dev/null

  # 6. Gemini `BeforeTool` / `toolCall` envelope returns `{"decision":"ask",...}`.
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" \
    <<<'{"hook_event_name":"BeforeTool","tool_name":"run_shell_command","tool_input":{"command":"herdr server stop"},"toolCall":{"name":"run_command","args":{"command":"herdr server stop"}}}'
  [ "${status}" -eq 0 ]
  jq -e '.decision == "ask"' <<<"${output}" >/dev/null

  # 7. Oversized >64 KiB ASCII AND multi-byte UTF-8 stdin payloads trigger truncation -> `ask`.
  local oversized_json="${TEST_ROOT}/oversized.json"
  "${PLUGIN_RUBY_BIN}" -rjson -e '
    File.write(ARGV[0], JSON.generate({
      "hook_event_name" => "PreToolUse",
      "tool_name" => "Bash",
      "padding" => ("A" * 70_000),
      "tool_input" => { "command" => "herdr session stop" }
    }))
  ' "${oversized_json}"
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" <"${oversized_json}"
  [ "${status}" -eq 0 ]
  jq -e '(.hookSpecificOutput.permissionDecision // .decision) == "ask"' <<<"${output}" >/dev/null

  local utf8_oversized_json="${TEST_ROOT}/utf8-oversized.json"
  "${PLUGIN_RUBY_BIN}" -rjson -e '
    File.write(ARGV[0], JSON.generate({
      "hook_event_name" => "PreToolUse",
      "tool_name" => "Bash",
      "padding" => ("é" * 34_000),
      "tool_input" => { "command" => "herdr session stop" }
    }))
  ' "${utf8_oversized_json}"
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" <"${utf8_oversized_json}"
  [ "${status}" -eq 0 ]
  jq -e '(.hookSpecificOutput.permissionDecision // .decision) == "ask"' <<<"${output}" >/dev/null

  # 8. Wrapper flag, backslash/quote, and shell -c bypass hardening.
  local bypass_cmd=""
  for bypass_cmd in \
    'env -u FOO herdr session stop' \
    'sudo -u root herdr session stop' \
    'timeout 5 herdr pane close' \
    '\herdr "session" "stop"' \
    'bash -c "herdr session stop"'; do
    local bypass_payload=""
    bypass_payload="$(jq -c -n --arg cmd "${bypass_cmd}" \
      '{hook_event_name:"PreToolUse",tool_name:"Bash",tool_input:{command:$cmd}}')"
    run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" <<<"${bypass_payload}"
    [ "${status}" -eq 0 ]
    jq -e '.hookSpecificOutput.permissionDecision == "ask"' <<<"${output}" >/dev/null
  done

  # 9. Cursor preToolUse envelope emits Cursor permission: "ask" JSON.
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-herdr" "PreToolUse" "${work_cwd}" \
    <<<'{"cursor_version":"1.0","hook_event_name":"preToolUse","tool_name":"Shell","tool_input":{"command":"herdr session stop"}}'
  [ "${status}" -eq 0 ]
  jq -e '.permission == "ask"' <<<"${output}" >/dev/null
}

case_tgrep_and_ck_hooks_functional() {
  local shell_bin="$1"
  local bin_dir="${TEST_ROOT}/hook-bin"
  setup_hook_sandbox_bin "${shell_bin}" "${bin_dir}"

  # 1. tgrep-refresh-hook.sh: Read leaves `.tgrep/.dirty` absent; Edit creates `.tgrep/.dirty`,
  # runs async refresh, and releases `.tgrep/.refresh.lock` cleanly (no lock leak).
  local tgrep_proj="${TEST_ROOT}/tgrep-proj"
  mkdir -p "${tgrep_proj}/.tgrep"
  export TGREP_SPY_LOG="${TEST_ROOT}/tgrep-spy.log"
  : >"${TGREP_SPY_LOG}"

  local read_payload=""
  read_payload="$(jq -c -n --arg cwd "${tgrep_proj}" --arg fp "${tgrep_proj}/README.md" \
    '{hook_event_name:"PostToolUse",cwd:$cwd,tool_name:"Read",tool_input:{file_path:$fp}}')"
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-tgrep" "PostToolUse" "${tgrep_proj}" <<<"${read_payload}"
  [ "${status}" -eq 0 ]
  [ ! -e "${tgrep_proj}/.tgrep/.dirty" ]

  local edit_payload=""
  edit_payload="$(jq -c -n --arg cwd "${tgrep_proj}" --arg fp "${tgrep_proj}/README.md" \
    '{hook_event_name:"PostToolUse",cwd:$cwd,tool_name:"Edit",tool_input:{file_path:$fp,content:"\"cwd\":\"/nonexistent\""}}')"
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-tgrep" "PostToolUse" "${tgrep_proj}" <<<"${edit_payload}"
  [ "${status}" -eq 0 ]
  [ -f "${tgrep_proj}/.tgrep/.dirty" ]

  # Wait briefly for detached refresh worker to finish and verify lock cleanup.
  local waited=0
  while ((waited < 40)) && { [[ ! -s "${TGREP_SPY_LOG}" ]] || [[ -d "${tgrep_proj}/.tgrep/.refresh.lock" ]]; }; do
    sleep 0.1
    waited=$((waited + 1))
  done
  grep -q '^tgrep index ' "${TGREP_SPY_LOG}"
  [ ! -d "${tgrep_proj}/.tgrep/.refresh.lock" ]

  # Gemini CLI tool name (`run_shell_command`) is recognized on PostToolUse.
  rm -f "${tgrep_proj}/.tgrep/.dirty"
  local gemini_payload=""
  gemini_payload="$(jq -c -n --arg cwd "${tgrep_proj}" \
    '{hook_event_name:"AfterTool",cwd:$cwd,tool_name:"run_shell_command",tool_input:{command:"touch a"}}')"
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-tgrep" "PostToolUse" "${tgrep_proj}" <<<"${gemini_payload}"
  [ "${status}" -eq 0 ]
  [ -f "${tgrep_proj}/.tgrep/.dirty" ]

  # 2. ck-warmup-hook.sh: unset exits 0 silently without invoking ck; ARTAGON_CK_WARMUP=1
  # invokes ck --index in detached worker and cleans up its lock.
  local ck_proj="${TEST_ROOT}/ck-proj"
  export CK_SPY_LOG="${TEST_ROOT}/ck-spy.log"
  mkdir -p "${ck_proj}/.ck" "${XDG_CACHE_HOME}/ck/models"
  printf 'stub-model\n' >"${XDG_CACHE_HOME}/ck/models/stub.gguf"
  : >"${CK_SPY_LOG}"

  local ck_payload=""
  ck_payload="$(jq -c -n --arg cwd "${ck_proj}" '{hook_event_name:"SessionStart",cwd:$cwd}')"
  unset ARTAGON_CK_WARMUP
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-ck" "SessionStart" "${ck_proj}" <<<"${ck_payload}"
  [ "${status}" -eq 0 ]
  [ -z "${output}" ]
  [ ! -s "${CK_SPY_LOG}" ]

  export ARTAGON_CK_WARMUP=1
  run run_plugin_hook "${shell_bin}" "${bin_dir}" "artagon-ck" "SessionStart" "${ck_proj}" <<<"${ck_payload}"
  unset ARTAGON_CK_WARMUP
  [ "${status}" -eq 0 ]
  [ -z "${output}" ]

  waited=0
  while ((waited < 40)) && ! grep -q '^ck --index ' "${CK_SPY_LOG}"; do
    sleep 0.1
    waited=$((waited + 1))
  done
  grep -q '^ck --index ' "${CK_SPY_LOG}"

  # Wait briefly for lock directory cleanup after worker exits.
  waited=0
  while ((waited < 30)) && [[ -n "$(find "${XDG_STATE_HOME}/artagon-ck" -name lock -type d 2>/dev/null || true)" ]]; do
    sleep 0.1
    waited=$((waited + 1))
  done
  [ -z "$(find "${XDG_STATE_HOME}/artagon-ck" -name lock -type d 2>/dev/null || true)" ]
}

@test "plugins inventory matches expected 11 standalone tool plugins with zero symlinks or legacy bloat" {
  local plugins_root="${PLUGIN_REPO_ROOT}/plugins"
  [ -d "${plugins_root}" ]

  local expected_list="" actual_list=""
  expected_list="$(expected_plugins)"
  actual_list="$(find "${plugins_root}" -mindepth 1 -maxdepth 1 -exec basename {} \; | LC_ALL=C sort)"
  [ "${actual_list}" = "${expected_list}" ]

  # Zero symlinks anywhere in plugins/ or marketplace catalog directories.
  local symlinks=""
  symlinks="$(find "${plugins_root}" "${PLUGIN_REPO_ROOT}/.claude-plugin" "${PLUGIN_REPO_ROOT}/.agents/plugins" -type l 2>/dev/null || true)"
  [ -z "${symlinks}" ]

  local pkg=""
  while IFS= read -r pkg; do
    [[ -n "${pkg}" ]] || continue
    local pdir="${plugins_root}/${pkg}"
    local manifest="${pdir}/.claude-plugin/plugin.json"

    [ -d "${pdir}" ]
    [ -f "${manifest}" ]
    [ ! -L "${manifest}" ]
    [ -f "${pdir}/LICENSE" ]
    [ ! -L "${pdir}/LICENSE" ]
    [ -s "${pdir}/LICENSE" ]

    jq -e --arg pkg "${pkg}" '
      .name == $pkg
      and (.version | type == "string" and test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))
      and (.description | type == "string" and length > 0)
      and (.license | type == "string" and length > 0 and . != "Proprietary" and test("^[A-Za-z0-9.+-]+([[:space:]]+(AND|OR|WITH)[[:space:]]+[A-Za-z0-9.+-]+)*$"))
      and .repository == "https://github.com/artagon/homebrew-aitools"
      and (.skills == "./skills/" or .skills == "./skills")
      and (has("hooks") | not)
      and ((has("agents") | not) or (.agents | if type == "string" then endswith(".md") elif type == "array" then all(endswith(".md")) else false end))
    ' "${manifest}" >/dev/null

    [ -d "${pdir}/skills" ]
    local skill_count=""
    skill_count="$(find "${pdir}/skills" -mindepth 2 -maxdepth 2 -name SKILL.md -type f | wc -l | tr -d '[:space:]')"
    [ "${skill_count}" -ge 1 ]

    # Root-level forbidden files inside each plugin.
    local root_forbidden=""
    for root_forbidden in \
      "plugin.json" \
      "hooks.json" \
      "apm.yml" \
      "apm.yaml" \
      "EXTENSION.md" \
      ".mcp.json" \
      "mcp.json"; do
      if [[ -e "${pdir}/${root_forbidden}" ]]; then
        printf 'Forbidden root file in %s: %s\n' "${pkg}" "${root_forbidden}" >&2
        return 1
      fi
    done

    if [[ -d "${pdir}/assets/personas" ]]; then
      printf 'Forbidden assets/personas directory in %s\n' "${pkg}" >&2
      return 1
    fi

    # Recursive forbidden manifests, lockfiles, evals, rules, caches, and obsolete helpers.
    local bad_entries=""
    bad_entries="$(
      find "${pdir}" \( \
        -name 'apm.yml' -o \
        -name 'apm.yaml' -o \
        -name 'apm.lock*' -o \
        -name 'apm.exports.json' -o \
        -name '.codex-plugin' -o \
        -name '.copilot-plugin' -o \
        -name '.kimi-plugin' -o \
        -name 'kimi.plugin.json' -o \
        -name '.plugin' -o \
        -name 'plugin-spec.yaml' -o \
        -name 'generated-runtime-manifest.json' -o \
        -name 'capabilities.json' -o \
        -name 'evals' -o \
        -name 'rules' -o \
        -name '__pycache__' -o \
        -name '*.pyc' -o \
        -name 'agent_hook_runtime.sh' -o \
        -name 'ck.sh' -o \
        -name 'tgrep-hooks.sh' -o \
        -name 'tgrep_hooks.sh' -o \
        -name 'tgrep_hooks_templates.json' \
        \) -print
    )"
    if [[ -n "${bad_entries}" ]]; then
      printf 'Forbidden legacy/bloat entries in %s:\n%s\n' "${pkg}" "${bad_entries}" >&2
      return 1
    fi

    case "${pkg}" in
    artagon-ck | artagon-herdr | artagon-tgrep)
      [ -f "${pdir}/hooks/hooks.json" ]
      jq -e '
          (.hooks | type == "object" and length > 0)
          and ([.hooks[][].hooks[].command] | all(startswith("\"${CLAUDE_PLUGIN_ROOT}/hooks/")))
        ' "${pdir}/hooks/hooks.json" >/dev/null
      ;;
    *)
      [ ! -e "${pdir}/hooks" ]
      ;;
    esac
  done <<<"${expected_list}"

  # Cursor/6-target hook invariants on artagon-herdr and artagon-tgrep.
  jq -e '[.. | objects | has("if")] | any | not' \
    "${plugins_root}/artagon-herdr/hooks/hooks.json" >/dev/null
  jq -e '.hooks.PostToolUse[0].matcher == "Edit|Write|Bash"' \
    "${plugins_root}/artagon-tgrep/hooks/hooks.json" >/dev/null

  # Run live `claude plugin validate` when Claude CLI is available (assert 0 errors & 0 warnings).
  if command -v claude >/dev/null 2>&1; then
    run env -u CI claude plugin validate "${PLUGIN_REPO_ROOT}"
    [ "${status}" -eq 0 ]
    if printf '%s\n' "${output}" | grep -Eq 'Found [1-9][0-9]* (error|warning)'; then
      printf 'claude plugin validate reported errors or warnings:\n%s\n' "${output}" >&2
      return 1
    fi
  fi
}

@test "catalog parity holds 1:1 across apm.yml, Claude/Codex marketplaces, and plugin.json manifests" {
  local apm_yml="${PLUGIN_REPO_ROOT}/apm.yml"
  local claude_mp="${PLUGIN_REPO_ROOT}/.claude-plugin/marketplace.json"
  local codex_mp="${PLUGIN_REPO_ROOT}/.agents/plugins/marketplace.json"

  [ -f "${apm_yml}" ]
  [ -f "${claude_mp}" ]
  [ -f "${codex_mp}" ]

  local apm_json=""
  apm_json="$("${PLUGIN_RUBY_BIN}" -ryaml -rjson -e 'puts JSON.generate(YAML.safe_load(File.read(ARGV[0])))' "${apm_yml}")"

  jq -e '
    .name == "artagon-aitools"
    and .license == "MIT"
    and (has("targets") | not)
    and (has("dependencies") | not)
    and (.marketplace.packages | type == "array" and length == 11)
  ' <<<"${apm_json}" >/dev/null

  local plugins_canonical="" apm_canonical="" claude_canonical="" codex_canonical="" plugins_no_ver=""
  plugins_canonical="$(
    jq -s 'map({name: .name, source: ("./plugins/" + .name), version: .version}) | sort_by(.name)' \
      "${PLUGIN_REPO_ROOT}"/plugins/*/.claude-plugin/plugin.json
  )"
  apm_canonical="$(
    jq '.marketplace.packages | map({name: .name, source: .source, version: .version}) | sort_by(.name)' \
      <<<"${apm_json}"
  )"
  claude_canonical="$(
    jq '.plugins | map({name: .name, source: .source, version: .version}) | sort_by(.name)' \
      "${claude_mp}"
  )"
  jq -e '
    .name == "artagon-aitools"
    and (.plugins | type == "array" and length == 11)
    and ([.plugins[].source.source] | all(. == "local"))
  ' "${codex_mp}" >/dev/null
  codex_canonical="$(
    jq '.plugins | map({name: .name, source: .source.path}) | sort_by(.name)' \
      "${codex_mp}"
  )"
  plugins_no_ver="$(
    jq 'map({name: .name, source: .source}) | sort_by(.name)' <<<"${plugins_canonical}"
  )"

  [ "${apm_canonical}" = "${plugins_canonical}" ]
  [ "${claude_canonical}" = "${plugins_canonical}" ]
  [ "${codex_canonical}" = "${plugins_no_ver}" ]
}

@test "plugins contain zero forbidden coupling tokens, PII paths, model inherit, or broken relative Markdown links" {
  "${PLUGIN_RUBY_BIN}" - "${PLUGIN_REPO_ROOT}/plugins" <<'RUBY'
require "pathname"

plugins_root = Pathname.new(ARGV.fetch(0)).realpath
errors = []

FORBIDDEN_PATTERNS = [
  [/artagon-memory-stack/, "forbidden artagon-memory-stack reference"],
  [/artagon-cli-mcp/, "forbidden artagon-cli-mcp reference"],
  [/tgrep-hooks\.sh/, "forbidden tgrep-hooks.sh reference"],
  [/sync-mcp\.sh/, "forbidden sync-mcp.sh reference"],
  [%r{/Users/[^/\s"'`<>]+/}, "hardcoded macOS /Users/<name>/ host path"],
  [/\bghp_[A-Za-z0-9]{20,}\b/, "GitHub personal access token pattern"],
  [/\bgithub_pat_[A-Za-z0-9_]{20,}\b/, "GitHub fine-grained PAT pattern"],
  [%r{\.\./\.\./\.\./scripts/}, "plugin-escaping ../../../scripts/ path"],
  [/targets:\s*\[?\s*["']?agent-skills\b/, "legacy targets: [agent-skills] pin"],
  [/model\s*=\s*["']inherit["']/, "invalid Codex model = \"inherit\""]
].freeze

Dir.glob(File.join(plugins_root.to_s, "**", "*"), File::FNM_DOTMATCH).sort.each do |path|
  next unless File.file?(path)

  content = File.binread(path)
  next if content.include?("\x00")
  text = content.force_encoding("UTF-8")
  next unless text.valid_encoding?

  rel_path = Pathname.new(path).relative_path_from(plugins_root).to_s
  plugin_name = rel_path.split(File::SEPARATOR).first
  plugin_dir = plugins_root.join(plugin_name)

  FORBIDDEN_PATTERNS.each do |re, label|
    text.each_line.with_index(1) do |line, lineno|
      if line.match?(re)
        errors << "#{rel_path}:#{lineno}: #{label}"
      end
    end
  end

  if rel_path.match?(%r{\A[^/]+/agents/[^/]+\.md\z})
    if (fm = text.match(/\A---\r?\n(.*?)\r?\n---\r?\n/m))
      fm[1].each_line.with_index(2) do |line, lineno|
        if line.match?(/^\s*model\s*:\s*["']?inherit["']?\s*(?:#.*)?$/)
          errors << "#{rel_path}:#{lineno}: agent frontmatter must omit model: inherit"
        end
      end
    end
  end

  next unless path.end_with?(".md")

  in_fence = false
  fence_marker = nil
  text.each_line.with_index(1) do |raw_line, lineno|
    stripped = raw_line.lstrip
    if !in_fence && (m = stripped.match(/\A(`{3,}|~{3,})/))
      in_fence = true
      fence_marker = m[1][0] * m[1].length
      next
    elsif in_fence && stripped.start_with?(fence_marker)
      in_fence = false
      fence_marker = nil
      next
    end
    next if in_fence

    scrubbed = raw_line.gsub(/`[^`]*`/, "")
    scrubbed.scan(/!?\[[^\]]*\]\(([^)]+)\)/) do |match_arr|
      target = match_arr[0].strip
      target = target.split(/\s+/, 2).first.to_s
      target = target[1..-2] if target.start_with?("<") && target.end_with?(">")
      next if target.empty?
      next if target.start_with?("#", "http://", "https://", "mailto:", "conversation://", "file://")
      next if target.include?("{") || target.include?("<") || target.include?("$")

      clean_target = target.split("#", 2).first.to_s.split("?", 2).first.to_s
      next if clean_target.empty?

      resolved = File.expand_path(clean_target, File.dirname(path))
      unless resolved == plugin_dir.to_s || resolved.start_with?("#{plugin_dir}/")
        errors << "#{rel_path}:#{lineno}: relative Markdown link escapes #{plugin_name}: #{target}"
        next
      end
      unless File.exist?(resolved)
        errors << "#{rel_path}:#{lineno}: broken relative Markdown link: #{target}"
      end
    end
  end
end

unless errors.empty?
  errors.each { |e| warn(e) }
  exit 1
end
RUBY
}

@test "plugin shell scripts use #!/bin/bash, pass bash -n (3.2 and 5+), and contain zero Bash 4+ syntax" {
  local -a sh_files=()
  local f=""
  while IFS= read -r f; do
    [[ -n "${f}" ]] && sh_files+=("${f}")
  done < <(find "${PLUGIN_REPO_ROOT}/plugins" -type f \( -name '*.sh' -o -name '*.bash' \) | LC_ALL=C sort)

  [ "${#sh_files[@]}" -gt 0 ]

  for f in "${sh_files[@]}"; do
    if [[ "${f}" == *.sh ]]; then
      local first_line=""
      IFS= read -r first_line <"${f}" || true
      if [[ "${first_line}" != "#!/bin/bash" ]]; then
        printf 'Expected #!/bin/bash shebang in %s (got: %s)\n' "${f}" "${first_line}" >&2
        return 1
      fi
    fi

    if [[ "${f}" == */scripts/lib/*.sh || "${f}" == */ck-probe.sh || "${f}" == *.bash ]]; then
      if grep -Eq '^[[:space:]]*set[[:space:]]+-euo[[:space:]]+pipefail' "${f}"; then
        printf 'Sourced library must not set -euo pipefail: %s\n' "${f}" >&2
        return 1
      fi
    else
      if [[ ! -x "${f}" ]]; then
        printf 'Executable plugin script lacks +x permission: %s\n' "${f}" >&2
        return 1
      fi
      if [[ "${f}" == */hooks/*.sh ]] && grep -Eq '^[[:space:]]*set[[:space:]]+-euo[[:space:]]+pipefail' "${f}"; then
        printf 'Fail-open hook must not set -euo pipefail: %s\n' "${f}" >&2
        return 1
      fi
    fi

    "${PLUGIN_MODERN_BASH}" -n "${f}"
    if [[ "${PLUGIN_HAS_BASH32:-0}" -eq 1 ]]; then
      "${PLUGIN_BASH32}" -n "${f}"
    fi
  done

  "${PLUGIN_RUBY_BIN}" - "${sh_files[@]}" <<'RUBY'
BASH4_CHECKS = [
  [/\$\{[A-Za-z_][A-Za-z0-9_]*(?:,,|\^\^)/, "Bash 4+ case-modification expansion (${var,,} / ${var^^})"],
  [/\|&/, "Bash 4+ |& stderr pipe shorthand"],
  [/&>>/, "Bash 4+ &>> append redirection"],
  [/(?:^|[;\s])coproc(?:\s|$)/, "Bash 4+ coproc builtin"],
  [/shopt\s+-[A-Za-z]*s\s+globstar\b/, "Bash 4+ globstar option"],
  [/(?:^|[;\s])(?:builtin\s+|command\s+)?(?:declare|local|typeset)\s+[-+][A-Za-z]*[Angluc]/, "Bash 4+ declare/local/typeset flag"],
  [/(?:^|[;\s])(?:builtin\s+|command\s+)?(?:mapfile|readarray)(?:\s|$)/, "Bash 4+ mapfile/readarray builtin"]
].freeze

errors = []
ARGV.each do |path|
  File.readlines(path).each_with_index do |line, idx|
    next if line.lstrip.start_with?("#")

    BASH4_CHECKS.each do |re, desc|
      if line.match?(re)
        errors << "#{path}:#{idx + 1}: #{desc}"
      end
    end

    line.scan(/\[\[(.*?)\]\]/) do |m|
      if m[0].match?(/(?:^|\s|!)-v\s+[A-Za-z_]/)
        errors << "#{path}:#{idx + 1}: Bash 4.2+ [[ -v var ]] test"
      end
    end
  end
end

unless errors.empty?
  errors.each { |e| warn(e) }
  exit 1
end
RUBY
}

@test "ast-grep Bash 3.2 rules fire on plugins/**/*.sh and plugins/**/*.bash" {
  if ! command -v ast-grep >/dev/null 2>&1; then
    skip "ast-grep CLI not installed on host"
  fi

  local sg_fixture="${TEST_ROOT}/sg-fixture"
  mkdir -p "${sg_fixture}/rules/bash" "${sg_fixture}/plugins/artagon-bad/hooks" "${sg_fixture}/plugins/artagon-bad/scripts/lib"
  cp "${PLUGIN_REPO_ROOT}/sgconfig.yml" "${sg_fixture}/sgconfig.yml"
  cp "${PLUGIN_REPO_ROOT}/rules/bash/"*.yml "${sg_fixture}/rules/bash/"

  printf '#!/bin/bash\ndeclare -A bad_map=()\n' >"${sg_fixture}/plugins/artagon-bad/hooks/bad.sh"
  printf 'bad_lib() {\n  mapfile -t items < input.txt\n}\n' >"${sg_fixture}/plugins/artagon-bad/scripts/lib/bad.bash"

  run ast-grep scan --config "${sg_fixture}/sgconfig.yml" "${sg_fixture}/plugins"
  [ "${status}" -ne 0 ]
  [[ "${output}" == *"bash-no-bash4-features"* ]]
  [[ "${output}" == *"bash-no-mapfile-readarray"* ]]
}

@test "Pattern 3 formula resource pins match plugins/ on HEAD and detect drift" {
  verify_pattern3_formula_pins "${PLUGIN_REPO_ROOT}"

  # Self-test pin-drift verification in an isolated synthetic repository.
  local repo="${TEST_ROOT}/pin-repo"
  mkdir -p "${repo}/Formula" "${repo}/plugins/artagon-squeez/skills/squeez"
  git -C "${repo}" init -q -b main
  git -C "${repo}" config user.name "Test Bot"
  git -C "${repo}" config user.email "test-bot@example.invalid"

  printf 'base\n' >"${repo}/README.md"
  git -C "${repo}" add README.md
  git -C "${repo}" commit -q -m "initial base commit"
  local base_sha=""
  base_sha="$(git -C "${repo}" rev-parse HEAD)"

  printf '# Squeez skill v1\n' >"${repo}/plugins/artagon-squeez/skills/squeez/SKILL.md"
  git -C "${repo}" add -A
  git -C "${repo}" commit -q -m "add squeez plugin"
  local pin_sha=""
  pin_sha="$(git -C "${repo}" rev-parse HEAD)"

  cat >"${repo}/Formula/squeez.rb" <<EOF
class Squeez < Formula
  desc "Squeez"
  url "https://example.invalid/squeez-1.50.0.tar.gz"
  sha256 "1111111111111111111111111111111111111111111111111111111111111111"
  license "Apache-2.0"

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/${pin_sha}.tar.gz"
    sha256 "2222222222222222222222222222222222222222222222222222222222222222"
  end
end
EOF
  git -C "${repo}" add Formula/squeez.rb
  git -C "${repo}" commit -q -m "pin squeez plugin resource"
  verify_pattern3_formula_pins "${repo}"

  # Simulate `brew pr-pull` / `git am` SHA rewrite: a strictly non-ancestor sibling branch
  # with identical plugin tree hash must pass (avoiding false failures after publish.yml).
  git -C "${repo}" checkout -q -b rewritten-main "${base_sha}"
  mkdir -p "${repo}/Formula" "${repo}/plugins/artagon-squeez/skills/squeez"
  printf '# Squeez skill v1\n' >"${repo}/plugins/artagon-squeez/skills/squeez/SKILL.md"
  cat >"${repo}/Formula/squeez.rb" <<EOF
class Squeez < Formula
  desc "Squeez"
  url "https://example.invalid/squeez-1.50.0.tar.gz"
  sha256 "1111111111111111111111111111111111111111111111111111111111111111"
  license "Apache-2.0"

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/${pin_sha}.tar.gz"
    sha256 "2222222222222222222222222222222222222222222222222222222222222222"
  end
end
EOF
  git -C "${repo}" add -A
  git -C "${repo}" commit -q -m "rewritten commit with identical plugin tree"
  run git -C "${repo}" merge-base --is-ancestor "${pin_sha}" HEAD
  [ "${status}" -ne 0 ]
  verify_pattern3_formula_pins "${repo}"

  # Drift under plugins/artagon-squeez without updating Formula/squeez.rb fails closed.
  printf '# Squeez skill v2 drifted\n' >"${repo}/plugins/artagon-squeez/skills/squeez/SKILL.md"
  git -C "${repo}" add plugins/artagon-squeez/skills/squeez/SKILL.md
  git -C "${repo}" commit -q -m "drift squeez skill"
  run verify_pattern3_formula_pins "${repo}"
  [ "${status}" -ne 0 ]
  [[ "${output}" == *"tree drifted since pinned commit"* ]]

  # Unreachable 40-hex SHA fails closed.
  cat >"${repo}/Formula/squeez.rb" <<'EOF'
class Squeez < Formula
  desc "Squeez"
  url "https://example.invalid/squeez-1.50.0.tar.gz"
  sha256 "1111111111111111111111111111111111111111111111111111111111111111"
  license "Apache-2.0"

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/deadbeefdeadbeefdeadbeefdeadbeefdeadbeef.tar.gz"
    sha256 "2222222222222222222222222222222222222222222222222222222222222222"
  end
end
EOF
  git -C "${repo}" add Formula/squeez.rb
  git -C "${repo}" commit -q -m "pin unreachable sha"
  run verify_pattern3_formula_pins "${repo}"
  [ "${status}" -ne 0 ]
}

@test "herdr-guard.sh (bash 3.2): enforces ask/deny across escapes, wrappers, Codex, Gemini, and >64 KiB truncation" {
  case_herdr_guard_functional "${PLUGIN_BASH32}"
}

@test "herdr-guard.sh (bash 5+): enforces ask/deny across escapes, wrappers, Codex, Gemini, and >64 KiB truncation" {
  case_herdr_guard_functional "${PLUGIN_MODERN_BASH}"
}

@test "tgrep-refresh-hook.sh and ck-warmup-hook.sh (bash 3.2): filter Read vs Edit and gate ARTAGON_CK_WARMUP" {
  case_tgrep_and_ck_hooks_functional "${PLUGIN_BASH32}"
}

@test "tgrep-refresh-hook.sh and ck-warmup-hook.sh (bash 5+): filter Read vs Edit and gate ARTAGON_CK_WARMUP" {
  case_tgrep_and_ck_hooks_functional "${PLUGIN_MODERN_BASH}"
}

@test "apm pack --offline --check-clean and apm marketplace validate pass on HEAD" {
  require_apm_or_skip

  (
    cd "${PLUGIN_REPO_ROOT}" || exit 1
    run_apm pack --offline --check-clean
  )

  # Re-pack in an isolated copy to verify byte-for-byte reproducibility against committed catalogs.
  local pack_copy="${TEST_ROOT}/pack-copy"
  mkdir -p "${pack_copy}"
  cp "${PLUGIN_REPO_ROOT}/apm.yml" "${pack_copy}/apm.yml"
  cp -R "${PLUGIN_REPO_ROOT}/plugins" "${pack_copy}/plugins"
  (
    cd "${pack_copy}" || exit 1
    run_apm pack --offline
  )
  diff -u "${PLUGIN_REPO_ROOT}/.claude-plugin/marketplace.json" "${pack_copy}/.claude-plugin/marketplace.json"
  diff -u "${PLUGIN_REPO_ROOT}/.agents/plugins/marketplace.json" "${pack_copy}/.agents/plugins/marketplace.json"

  local head_sha=""
  head_sha="$(git -C "${PLUGIN_REPO_ROOT}" rev-parse HEAD)"
  run_apm marketplace add "${PLUGIN_REPO_ROOT}" --ref "${head_sha}" --name aitools
  run_apm marketplace validate aitools
}

@test "apm installs, audits, and uninstalls all 11 plugins across 6 targets plus global scope" {
  require_apm_or_skip

  local pkg=""
  while IFS= read -r pkg; do
    [[ -n "${pkg}" ]] || continue
    local proj_dir="${TEST_ROOT}/proj-${pkg}"
    mkdir -p "${proj_dir}"
    (
      cd "${proj_dir}" || exit 1
      run_apm install --no-policy "${PLUGIN_REPO_ROOT}/plugins/${pkg}" \
        --target claude,codex,copilot,cursor,gemini,opencode
      run_apm audit --ci --no-policy

      if [[ "${pkg}" == "artagon-qmd" ]]; then
        [ -f "${proj_dir}/.codex/agents/qmd-researcher.toml" ]
        [ -f "${proj_dir}/.codex/agents/qmd-troubleshooter.toml" ]
        if grep -Eq '^[[:space:]]*model[[:space:]]*=[[:space:]]*"inherit"' \
          "${proj_dir}/.codex/agents/qmd-researcher.toml" \
          "${proj_dir}/.codex/agents/qmd-troubleshooter.toml"; then
          printf 'Compiled Codex agent TOML contains invalid model = "inherit"\n' >&2
          exit 1
        fi
      fi

      run_apm uninstall "_local/${pkg}"
    )
  done < <(expected_plugins)

  # Global (-g) spot-check across hooked, agent-bearing, and skills-only plugins.
  local global_work="${TEST_ROOT}/global-cwd"
  mkdir -p "${global_work}"
  for pkg in artagon-ck artagon-herdr artagon-qmd artagon-squeez; do
    (
      cd "${global_work}" || exit 1
      run_apm install -g --no-policy "${PLUGIN_REPO_ROOT}/plugins/${pkg}" --target claude,copilot
    )
    (
      cd "${APM_HOME}" || exit 1
      run_apm audit --ci --no-policy
    )
    (
      cd "${global_work}" || exit 1
      run_apm uninstall -g "_local/${pkg}"
    )
  done
}

@test "apm single-skill install from hooked artagon-ck deploys zero hooks" {
  require_apm_or_skip

  local skill_proj="${TEST_ROOT}/single-skill"
  mkdir -p "${skill_proj}"
  (
    cd "${skill_proj}" || exit 1
    run_apm install --no-policy "${PLUGIN_REPO_ROOT}/plugins/artagon-ck/skills/ck-search" \
      --target claude,codex,cursor
    run_apm audit --ci --no-policy
  )

  if [[ ! -f "${skill_proj}/.claude/skills/ck-search/SKILL.md" && ! -f "${skill_proj}/.agents/skills/ck-search/SKILL.md" ]]; then
    printf 'Expected ck-search SKILL.md to be deployed\n' >&2
    return 1
  fi
  [ ! -e "${skill_proj}/.codex/hooks.json" ]
  [ ! -e "${skill_proj}/.cursor/hooks.json" ]
  [ ! -e "${skill_proj}/.claude/settings.json" ]
  [ ! -d "${skill_proj}/.agents/plugins" ]
}

@test "bundled doctor scripts pass --help and ast-grep-doctor.sh works with stock jq" {
  run "${PLUGIN_REPO_ROOT}/plugins/artagon-ck/skills/ck-setup/scripts/ck-doctor.sh" --help
  [ "${status}" -eq 0 ]
  run "${PLUGIN_REPO_ROOT}/plugins/artagon-qmd/skills/qmd-setup/scripts/qmd-doctor.sh" --help
  [ "${status}" -eq 0 ]
  run "${PLUGIN_REPO_ROOT}/plugins/artagon-ast-grep/skills/ast-grep-setup/scripts/ast-grep-doctor.sh" --help
  [ "${status}" -eq 0 ]

  # Exercise ast-grep-doctor.sh JSON output with a stubbed ast-grep and stock /usr/bin/jq when present.
  local doc_bin="${TEST_ROOT}/doctor-bin"
  mkdir -p "${doc_bin}"
  cat >"${doc_bin}/ast-grep" <<'EOF'
#!/bin/sh
case "${1:-}" in
  --version)
    printf 'ast-grep 0.51.3\n'
    exit 0
    ;;
  scan)
    printf 'effectiveRuleCount=13\n' >&2
    exit 0
    ;;
  run)
    exit 0
    ;;
  *)
    exit 0
    ;;
esac
EOF
  chmod 0755 "${doc_bin}/ast-grep"

  local jq_bin=""
  for jq_bin in /usr/bin/jq "$(command -v jq)"; do
    [[ -x "${jq_bin}" ]] || continue
    ln -sf "${jq_bin}" "${doc_bin}/jq"
    run env PATH="${doc_bin}:${PATH}" \
      "${PLUGIN_REPO_ROOT}/plugins/artagon-ast-grep/skills/ast-grep-setup/scripts/ast-grep-doctor.sh" \
      "${PLUGIN_REPO_ROOT}"
    [ "${status}" -eq 0 ]
    "${jq_bin}" -e '.active.version == "0.51.3" and .sgconfig.accepted == true and .sgconfig.rules == 13' <<<"${output}" >/dev/null
  done
}
