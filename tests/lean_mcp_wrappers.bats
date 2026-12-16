#!/usr/bin/env bats
# Isolated Bash 3.2 and Bash 5+ contract tests for Lean MCP formula wrappers.
# Extracts the generated wrapper scripts from Formula/lean-probe.rb and
# Formula/lean-lsp-mcp.rb into isolated temp directories with spy target
# binaries (zero network, zero live dotfile mutations).

setup_file() {
  bats_require_minimum_version 1.5.0
  REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd -P)"
  export REPO_ROOT

  BASH32_BIN="${BATS_BASH32:-/bin/bash}"
  HAS_BASH32=0
  if [[ -x "${BASH32_BIN}" ]] && "${BASH32_BIN}" -c '(( BASH_VERSINFO[0] == 3 ))' 2>/dev/null; then
    HAS_BASH32=1
  fi
  export BASH32_BIN HAS_BASH32

  MODERN_BASH_BIN=""
  local candidate=""
  for candidate in /opt/homebrew/bin/bash /usr/local/bin/bash "$(command -v bash)"; do
    if [[ -x "${candidate}" ]] && "${candidate}" -c '(( BASH_VERSINFO[0] >= 5 ))' 2>/dev/null; then
      MODERN_BASH_BIN="${candidate}"
      break
    fi
  done
  if [[ -z "${MODERN_BASH_BIN}" ]]; then
    echo "Modern Bash 5+ interpreter not found" >&2
    return 1
  fi
  export MODERN_BASH_BIN
}

setup() {
  if [[ "${BATS_TEST_DESCRIPTION}" == *"(bash 3.2)"* ]] && [[ "${HAS_BASH32:-0}" -ne 1 ]]; then
    skip "macOS Bash 3.2 not available on $(uname -s)"
  fi
  TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/lean-mcp-wrappers.XXXXXX")"
  export TEST_ROOT
}

teardown() {
  if [[ -n "${TEST_ROOT:-}" && -d "${TEST_ROOT}" ]]; then
    rm -rf -- "${TEST_ROOT}" || true
  fi
}

extract_formula_wrapper() {
  local formula_path="$1"
  local bin_name="$2"
  local dest_wrapper="$3"
  local spy_target="$4"

  ruby - "${formula_path}" "${bin_name}" "${dest_wrapper}" "${spy_target}" <<'RUBY'
formula_path, bin_name, dest_wrapper, spy_target = ARGV
src = File.read(formula_path)
m = src.match(/\(bin\/"#{Regexp.escape(bin_name)}"\)\.write <<~SH\n(.*?)\n    SH$/m)
abort("Wrapper heredoc for #{bin_name} not found in #{formula_path}") unless m
body = m[1].gsub(/^      /, "")
body = body.gsub('#{libexec}/bin/' + bin_name, spy_target)
body = body.gsub('#{ripgrep_bin_dir}', "/usr/bin")
body = body.gsub('\\\\', '\\')
File.write(dest_wrapper, body + "\n")
File.chmod(0o755, dest_wrapper)
RUBY
}

make_spy_target() {
  local spy_path="$1"
  cat >"${spy_path}" <<'EOF'
#!/bin/sh
printf 'DO_NOT_TRACK=%s\n' "${DO_NOT_TRACK:-}"
printf 'ELAN_GITHUB_TOKEN_SOURCE=%s\n' "${ELAN_GITHUB_TOKEN_SOURCE:-}"
printf 'FASTMCP_HOST=%s\n' "${FASTMCP_HOST:-}"
printf 'LEAN_PROBE_AUTO_BUILD=%s\n' "${LEAN_PROBE_AUTO_BUILD:-}"
printf 'LEAN_PROBE_ALLOW_REPL_DOWNLOAD=%s\n' "${LEAN_PROBE_ALLOW_REPL_DOWNLOAD:-}"
printf 'PYTHONNOUSERSITE=%s\n' "${PYTHONNOUSERSITE:-}"
printf 'PYTHONUTF8=%s\n' "${PYTHONUTF8:-}"
printf 'LEAN_MCP_DISABLED_TOOLS=%s\n' "${LEAN_MCP_DISABLED_TOOLS:-}"
printf 'LEAN_LOOGLE_LOCAL_ONLY=%s\n' "${LEAN_LOOGLE_LOCAL_ONLY:-}"
printf 'ARGC=%d\n' "$#"
for a in "$@"; do
  printf 'ARG=%s\n' "$a"
done
EOF
  chmod 0755 "${spy_path}"
}

exercise_lean_probe_wrapper() {
  local shell_bin="$1"
  local spy="${TEST_ROOT}/spy-lean-probe"
  local wrapper="${TEST_ROOT}/lean-probe"
  make_spy_target "${spy}"
  extract_formula_wrapper "${REPO_ROOT}/Formula/lean-probe.rb" "lean-probe" "${wrapper}" "${spy}"

  "${shell_bin}" -n "${wrapper}"

  # Zero-arg safety & default hardened env exports.
  run env -i PATH="/usr/bin:/bin" HOME="${TEST_ROOT}/home" "${shell_bin}" "${wrapper}"
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"DO_NOT_TRACK=1"* ]]
  [[ "${output}" == *"ELAN_GITHUB_TOKEN_SOURCE=none"* ]]
  [[ "${output}" == *"FASTMCP_HOST=127.0.0.1"* ]]
  [[ "${output}" == *"LEAN_PROBE_AUTO_BUILD=0"* ]]
  [[ "${output}" == *"LEAN_PROBE_ALLOW_REPL_DOWNLOAD=0"* ]]
  [[ "${output}" == *"ARGC=0"* ]]

  # Self-updaters blocked with exit 2.
  local sub=""
  for sub in update self-update upgrade; do
    run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" "${sub}"
    [ "${status}" -eq 2 ]
    [[ "${output}" == *"brew upgrade artagon/aitools/lean-probe"* ]]
  done

  # Non-loopback --host rejected with exit 2; loopback allowed.
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" mcp --host 0.0.0.0
  [ "${status}" -eq 2 ]
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" mcp --host=0.0.0.0
  [ "${status}" -eq 2 ]
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" mcp --host 127.0.0.1
  [ "${status}" -eq 0 ]

  # Value-taking flag and -- stop-scan preserve arguments cleanly.
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" check --code "--host 0.0.0.0"
  [ "${status}" -eq 0 ]
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" check -- --host 0.0.0.0
  [ "${status}" -eq 0 ]
}

exercise_lean_lsp_mcp_wrapper() {
  local shell_bin="$1"
  local spy="${TEST_ROOT}/spy-lean-lsp-mcp"
  local wrapper="${TEST_ROOT}/lean-lsp-mcp"
  local default_disabled="lean_leansearch,lean_leanfinder,lean_hammer_premise,lean_loogle"
  make_spy_target "${spy}"
  extract_formula_wrapper "${REPO_ROOT}/Formula/lean-lsp-mcp.rb" "lean-lsp-mcp" "${wrapper}" "${spy}"

  "${shell_bin}" -n "${wrapper}"

  # Zero-arg safety & default remote-search disablement.
  run env -i PATH="/usr/bin:/bin" HOME="${TEST_ROOT}/home" "${shell_bin}" "${wrapper}"
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"DO_NOT_TRACK=1"* ]]
  [[ "${output}" == *"PYTHONNOUSERSITE=1"* ]]
  [[ "${output}" == *"PYTHONUTF8=1"* ]]
  [[ "${output}" == *"LEAN_LOOGLE_LOCAL_ONLY=true"* ]]
  [[ "${output}" == *"LEAN_MCP_DISABLED_TOOLS=${default_disabled}"* ]]
  [[ "${output}" == *"ARGC=0"* ]]

  # Partial, malformed, whitespace, and glob env lists union cleanly without expansion.
  run env -i PATH="/usr/bin:/bin" \
    LEAN_MCP_DISABLED_TOOLS=" , lean_loogle   lean_build , , * , " \
    "${shell_bin}" "${wrapper}"
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"LEAN_MCP_DISABLED_TOOLS=${default_disabled},lean_build,*"* ]]

  # CLI --disable-tools and argparse prefix --dis= union cleanly with remote exclusions.
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" --disable-tools lean_build
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"ARG=--disable-tools"* ]]
  [[ "${output}" == *"ARG=${default_disabled},lean_build"* ]]

  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" --dis=lean_build
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"ARG=--dis=${default_disabled},lean_build"* ]]

  # Invalid opt-in fails closed with stderr warning.
  run env -i PATH="/usr/bin:/bin" HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH="maybe" \
    "${shell_bin}" "${wrapper}"
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"failing closed"* ]]
  [[ "${output}" == *"LEAN_MCP_DISABLED_TOOLS=${default_disabled}"* ]]
  [[ "${output}" == *"LEAN_LOOGLE_LOCAL_ONLY=true"* ]]

  # Explicit opt-in leaves remote search tools enabled.
  local key=""
  for key in HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH LEAN_LSP_MCP_REMOTE_SEARCH; do
    run env -i PATH="/usr/bin:/bin" "${key}=1" "${shell_bin}" "${wrapper}"
    [ "${status}" -eq 0 ]
    [[ "${output}" == *"LEAN_MCP_DISABLED_TOOLS="* ]]
    [[ "${output}" != *"lean_leansearch"* ]]
    [[ "${output}" == *"LEAN_LOOGLE_LOCAL_ONLY="* ]]
    [[ "${output}" != *"LEAN_LOOGLE_LOCAL_ONLY=true"* ]]
  done

  # Non-loopback --host (including prefix --ho) rejected with exit 2; loopback accepted.
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" --host 0.0.0.0
  [ "${status}" -eq 2 ]
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" --host=0.0.0.0
  [ "${status}" -eq 2 ]
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" --host ::
  [ "${status}" -eq 2 ]
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" --ho 0.0.0.0
  [ "${status}" -eq 2 ]

  local host=""
  for host in 127.0.0.1 localhost ::1 "[::1]"; do
    run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" --host "${host}"
    [ "${status}" -eq 0 ]
    run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" "--host=${host}"
    [ "${status}" -eq 0 ]
  done

  # Explicit non-loopback opt-in allows --host 0.0.0.0.
  for key in HOMEBREW_LEAN_LSP_MCP_ALLOW_NON_LOOPBACK LEAN_LSP_MCP_ALLOW_NON_LOOPBACK; do
    run env -i PATH="/usr/bin:/bin" "${key}=1" "${shell_bin}" "${wrapper}" --host 0.0.0.0
    [ "${status}" -eq 0 ]
  done

  # Flag scan stops at --.
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" -- --host 0.0.0.0
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"ARG=--host"* ]]
  [[ "${output}" == *"ARG=0.0.0.0"* ]]
}

@test "lean-probe wrapper (bash 3.2): enforces offline defaults, loopback host, -- stop-scan, and self-updater block" {
  exercise_lean_probe_wrapper "${BASH32_BIN}"
}

@test "lean-probe wrapper (bash 5+): enforces offline defaults, loopback host, -- stop-scan, and self-updater block" {
  exercise_lean_probe_wrapper "${MODERN_BASH_BIN}"
}

@test "lean-lsp-mcp wrapper (bash 3.2): enforces remote-search unioning, fail-closed opt-in, loopback host, and -- stop-scan" {
  exercise_lean_lsp_mcp_wrapper "${BASH32_BIN}"
}

@test "lean-lsp-mcp wrapper (bash 5+): enforces remote-search unioning, fail-closed opt-in, loopback host, and -- stop-scan" {
  exercise_lean_lsp_mcp_wrapper "${MODERN_BASH_BIN}"
}
