#!/usr/bin/env bats
# Isolated Bash 3.2 and Bash 5+ contract tests for Formula/artagon-skills-eval.rb
# wrappers across all five CLI entrypoints (zero network, zero live dotfile edits).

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
  TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/artagon-skills-eval-wrapper.XXXXXX")"
  export TEST_ROOT
}

teardown() {
  if [[ -n "${TEST_ROOT:-}" && -d "${TEST_ROOT}" ]]; then
    rm -rf -- "${TEST_ROOT}" || true
  fi
}

extract_wrapper() {
  local dest_wrapper="$1"
  local spy_target="$2"

  ruby - "${REPO_ROOT}/Formula/artagon-skills-eval.rb" "${dest_wrapper}" "${spy_target}" <<'RUBY'
formula_path, dest_wrapper, spy_target = ARGV
src = File.read(formula_path)
m = src.match(/\(bin\/cmd\)\.write <<~SH\n(.*?)\n      SH$/m)
abort("Wrapper heredoc not found in #{formula_path}") unless m
body = m[1].gsub(/^        /, "")
body = body.gsub('#{libexec}/bin/#{cmd}', spy_target)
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
printf 'PYTHONNOUSERSITE=%s\n' "${PYTHONNOUSERSITE:-}"
printf 'PYTHONUTF8=%s\n' "${PYTHONUTF8:-}"
printf 'ARGC=%d\n' "$#"
for a in "$@"; do
  printf 'ARG=%s\n' "$a"
done
EOF
  chmod 0755 "${spy_path}"
}

exercise_wrapper() {
  local shell_bin="$1"
  local spy="${TEST_ROOT}/spy-eval"
  local wrapper="${TEST_ROOT}/harness-eval"
  make_spy_target "${spy}"
  extract_wrapper "${wrapper}" "${spy}"

  "${shell_bin}" -n "${wrapper}"

  # Zero-arg safety & default telemetry/Python isolation exports.
  run env -i PATH="/usr/bin:/bin" HOME="${TEST_ROOT}/home" "${shell_bin}" "${wrapper}"
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"DO_NOT_TRACK=1"* ]]
  [[ "${output}" == *"PYTHONNOUSERSITE=1"* ]]
  [[ "${output}" == *"PYTHONUTF8=1"* ]]
  [[ "${output}" == *"ARGC=0"* ]]

  # Top-level self-updater subcommands blocked with exit 2.
  local sub=""
  for sub in update self-update upgrade; do
    run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" "${sub}"
    [ "${status}" -eq 2 ]
    [[ "${output}" == *"brew upgrade artagon/aitools/artagon-skills-eval"* ]]
  done

  # Value-taking global flags do not misclassify path argument named "update" as subcommand.
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" --repo-root update version
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"ARG=--repo-root"* ]]
  [[ "${output}" == *"ARG=update"* ]]
  [[ "${output}" == *"ARG=version"* ]]

  # Global flag followed by blocked subcommand still exits 2.
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" --output json upgrade
  [ "${status}" -eq 2 ]

  # Flag scan stops cleanly at --.
  run env -i PATH="/usr/bin:/bin" "${shell_bin}" "${wrapper}" -- update
  [ "${status}" -eq 0 ]
  [[ "${output}" == *"ARG=--"* ]]
  [[ "${output}" == *"ARG=update"* ]]
}

@test "artagon-skills-eval wrapper (bash 3.2): enforces isolation exports, self-updater block, value-flag skip, and -- stop-scan" {
  exercise_wrapper "${BASH32_BIN}"
}

@test "artagon-skills-eval wrapper (bash 5+): enforces isolation exports, self-updater block, value-flag skip, and -- stop-scan" {
  exercise_wrapper "${MODERN_BASH_BIN}"
}
