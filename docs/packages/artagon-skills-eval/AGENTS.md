# `artagon-skills-eval` (`artagon/aitools/artagon-skills-eval`) — Agent Guide

- **Kind:** Homebrew Formula (`Formula/artagon-skills-eval.rb`)
- **Upstream:** `https://github.com/artagon/artagon-skills-eval` (`MIT`)
- **Binaries:** `harness-eval`, `skill-eval`, `skill-lint`, `skillopt-runner`, `harness-eval-nix-check`
- **Bundled adapters:** `waza` (benchmark + outcome sink), `skillspec` (benchmark + optimizer)
- **Passive assets:** `$(brew --prefix artagon/aitools/artagon-skills-eval)/share/artagon-skills-eval/{skills,apm/artagon-skills-eval,schemas}` and `share/doc/artagon-skills-eval/AGENTS.md`

`artagon-skills-eval` evaluates Agent Skills and compares multi-CLI harness campaigns across Claude Code, OpenAI Codex, Antigravity (`agy`), and GitHub Copilot CLI using a subscription-first policy, Tier-0 `agentskills.io` static linting (`skill-lint`), and read-only DuckDB trace analytics.

## Defaults: Upstream vs. Tap-Hardened

| Behavior | Upstream Default | Tap (`artagon/aitools`) Default |
| :--- | :--- | :--- |
| Billing & auth mode | `skill-eval` is subscription-only; `harness-eval` defaults to subscription auth | Preserved unchanged; metered API keys require explicit opt-in and finite budget |
| OTLP trace export | Defaults to loopback (`127.0.0.1`) | Preserved unchanged |
| Telemetry & Python isolation | Unset | Wrappers export `DO_NOT_TRACK=1`, `PYTHONNOUSERSITE=1`, `PYTHONUTF8=1` |
| In-place self-updaters | Not provided | Wrappers block accidental top-level `update`, `self-update`, and `upgrade` (`exit 2`, stopping flag scan at `--`) |
| Bundled skills & OpenAPM package | Ships `skills/harness-eval{,-author,-trace}` + `apm.yml` (`targets: [agent-skills]`) | Passively staged under `pkgshare/skills` and symlink-free `pkgshare/apm/artagon-skills-eval` (without `targets:` or lockfile); zero live agent-config edits on install |

## Opt-In Setup & Skill Evaluation Workflow

1. **Install with attestation verification:**
   ```sh
   HOMEBREW_VERIFY_ATTESTATIONS=1 brew install artagon/aitools/artagon-skills-eval
   ```
2. **Lint plugin skills statically (zero mutations):**
   ```sh
   skill-lint --repo-root . --plugin-dir plugins/<plugin>
   skill-eval lint --repo-root . --all-plugins
   ```
3. **Check subscription readiness and discovered adapters:**
   ```sh
   harness-eval --repo-root . auth status
   harness-eval adapters
   ```
4. **Register bundled operator skills (`harness-eval`, `harness-eval-author`, `harness-eval-trace`) explicitly:**
   ```sh
   # Via Homebrew tap registrar or OpenAPM:
   aitools-skills sync --tap artagon/aitools --formula artagon-skills-eval
   apm install "$(brew --prefix artagon/aitools/artagon-skills-eval)/share/artagon-skills-eval/apm/artagon-skills-eval"

   # Or install native multi-CLI plugins directly from artagon/artagon-skills-eval:
   agy plugin install https://github.com/artagon/artagon-skills-eval
   claude plugin marketplace add artagon/artagon-skills-eval && claude plugin install artagon-skills-eval@artagon-skills-eval
   codex plugin marketplace add artagon/artagon-skills-eval --ref v0.2.0 && codex plugin add artagon-skills-eval@artagon-skills-eval
   copilot plugin install artagon/artagon-skills-eval
   ```
5. **Upgrade strictly through Homebrew:** Run `brew upgrade artagon/aitools/artagon-skills-eval`.
