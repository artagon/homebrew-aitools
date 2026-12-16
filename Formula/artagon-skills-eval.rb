class ArtagonSkillsEval < Formula
  desc "Subscription-first multi-CLI skill and harness evaluation suite"
  homepage "https://github.com/artagon/artagon-skills-eval"
  url "https://github.com/artagon/artagon-skills-eval/archive/refs/tags/v0.2.0.tar.gz"
  sha256 "d8b170ee449cc836ba2b760f5f8cc4a7d12c205428be9ba87c21d7b9512d1e71"
  license "MIT"
  head "https://github.com/artagon/artagon-skills-eval.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/artagon-skills-eval-0.2.0"
    sha256 cellar: :any, arm64_tahoe:  "805ad17e2e96e1ff9e802caaf22735eaa2cda1d59b3385c32567059078c32ceb"
    sha256 cellar: :any, arm64_linux:  "7eabe44e2819f6710f48589ed62b343bf20fd93f5993102506f0c01fab15bde9"
    sha256 cellar: :any, x86_64_linux: "139d8e052977d4d3794378576060187015172dc72a2e69ede6762aea4e36bdd2"
  end

  depends_on "uv" => :build

  on_linux do
    depends_on "python@3.13"
  end

  preserve_rpath

  def install
    buildpath.glob("**/.python-version").each { |file| rm(file) }

    python_arg = if OS.mac?
      ENV["UV_PYTHON_PREFERENCE"] = "only-managed"
      ENV["UV_PYTHON_INSTALL_DIR"] = libexec/"python"
      "3.13"
    else
      ENV["UV_PYTHON_PREFERENCE"] = "only-system"
      (formula_opt_bin("python@3.13")/"python3.13").to_s
    end
    ENV["UV_TOOL_DIR"] = libexec/"tools"
    ENV["UV_TOOL_BIN_DIR"] = libexec/"bin"

    exclude_newer = "2026-12-16T00:00:00Z"
    wheels_dir = buildpath/"wheels"

    %w[
      artagon-eval-core
      artagon-eval-skills
      artagon-eval-waza
      artagon-eval-skillspec
      artagon-skills-eval
    ].each do |pkg|
      system "uv", "build", "--wheel",
             "--package", pkg,
             "--python", python_arg,
             "--exclude-newer", exclude_newer,
             "--no-cache",
             "--out-dir", wheels_dir,
             "."
    end

    umbrella_whl = wheels_dir.glob("artagon_skills_eval-*.whl").fetch(0)
    core_whl = wheels_dir.glob("artagon_eval_core-*.whl").fetch(0)
    skills_whl = wheels_dir.glob("artagon_eval_skills-*.whl").fetch(0)
    waza_whl = wheels_dir.glob("artagon_eval_waza-*.whl").fetch(0)
    skillspec_whl = wheels_dir.glob("artagon_eval_skillspec-*.whl").fetch(0)

    system "uv", "tool", "install", umbrella_whl,
           "--python", python_arg,
           "--exclude-newer", exclude_newer,
           "--no-cache",
           "--find-links", wheels_dir,
           "--with", core_whl,
           "--with", skills_whl,
           "--with", waza_whl,
           "--with", skillspec_whl

    (libexec/"tools").glob("**/direct_url.json").each { |file| rm(file) }
    (libexec/"tools").glob("**/uv-receipt.toml").each { |file| rm(file) }

    os_tag = OS.mac? ? "darwin" : "linux"
    arch_tag = Hardware::CPU.arm? ? "arm64" : "x64"
    native_tag = "#{os_tag}-#{arch_tag}"
    (libexec/"tools").glob("**/prebuilds/*").each do |entry|
      entry_name = entry.basename.to_s
      next if entry_name == native_tag || entry_name.start_with?("#{native_tag}.")

      entry.directory? ? rm_r(entry) : rm(entry)
    end
    (libexec/"tools").glob("**/pydevd_attach_to_process").each { |dir| rm_r(dir) if dir.directory? }

    # Normalize bundled dylib IDs (including hidden directories) to @rpath so
    # preserve_rpath prevents Mach-O header overflow during bottle relocation.
    if OS.mac?
      libexec.glob("**/*.dylib", File::FNM_DOTMATCH).each do |dylib|
        next if dylib.symlink? || !dylib.file?

        change_dylib_id dylib, "@rpath/#{dylib.basename}"
      end
    end

    prefix.install "NOTICE"

    apm_dir = pkgshare/"apm/#{name}"
    (apm_dir/"skills").mkpath
    %w[harness-eval harness-eval-author harness-eval-trace].each do |skill|
      cp_r buildpath/"skills"/skill, apm_dir/"skills"/skill
    end
    (apm_dir/"apm.yml").write <<~YAML
      name: artagon-skills-eval
      version: "#{version}"
      description: "Subscription-first multi-CLI skill and harness evaluation suite, protocol authoring, static linter, and 4-layer DuckDB trace analytics."
      author: Artagon
      license: MIT
      dependencies:
        apm: []
        mcp: []
        lsp: []
      includes:
        - skills
    YAML
    pkgshare.install_symlink apm_dir/"skills" => "skills"
    pkgshare.install "schemas"

    (doc/"AGENTS.md").write <<~MARKDOWN
      # `artagon-skills-eval` (`artagon/aitools/artagon-skills-eval`)

      - **Binaries:** `harness-eval`, `skill-eval`, `skill-lint`, `skillopt-runner`, `harness-eval-nix-check`
      - **Bundled adapters:** `waza` (benchmark + outcome sink), `skillspec` (benchmark + optimizer)
      - **Passive assets:** `#{opt_pkgshare}/skills`, `#{opt_pkgshare}/apm/artagon-skills-eval`, `#{opt_pkgshare}/schemas`
      - **Hardened defaults:** Subscription-first evaluation policy (`skill-eval` enforces subscription-only auth), loopback-default OTLP export, `DO_NOT_TRACK=1`, `PYTHONNOUSERSITE=1`, `PYTHONUTF8=1`, and in-place `update`/`self-update`/`upgrade` blocked (`exit 2`)
      - **Opt-in skill registration:** `aitools-skills sync --tap artagon/aitools --formula artagon-skills-eval` or `apm install "#{opt_pkgshare}/apm/artagon-skills-eval"`
      - **Upgrade:** `brew upgrade artagon/aitools/artagon-skills-eval`
    MARKDOWN

    %w[
      harness-eval
      skill-eval
      skill-lint
      skillopt-runner
      harness-eval-nix-check
    ].each do |cmd|
      (bin/cmd).write <<~SH
        #!/bin/bash
        # Target contract: macOS /bin/bash 3.2+ wrapper.
        set -euo pipefail

        export DO_NOT_TRACK="${DO_NOT_TRACK:-1}"
        export PYTHONNOUSERSITE="${PYTHONNOUSERSITE:-1}"
        export PYTHONUTF8="${PYTHONUTF8:-1}"

        expect_val=0
        seen_subcmd=0
        for arg in "$@"; do
          if [[ "${expect_val}" -eq 1 ]]; then
            expect_val=0
            continue
          fi

          case "${arg}" in
            --)
              break
              ;;
            --output | --repo-root | --config-dir | --skills-dir | --work-dir | --cli-overlay | --operator-cache | --plugin-dir)
              if [[ "${seen_subcmd}" -eq 0 ]]; then
                expect_val=1
              fi
              ;;
            -*)
              ;;
            *)
              if [[ "${seen_subcmd}" -eq 0 ]]; then
                seen_subcmd=1
                case "${arg}" in
                  update | self-update | upgrade)
                    printf "Error: in-place '%s' is disabled. Run 'brew upgrade artagon/aitools/artagon-skills-eval' instead.\\n" "${arg}" >&2
                    exit 2
                    ;;
                esac
              fi
              ;;
          esac
        done

        exec "#{libexec}/bin/#{cmd}" "$@"
      SH
      chmod 0755, bin/cmd
    end
  end

  def caveats
    <<~EOS
      Homebrew manages upgrades; do not run `update`, `self-update`, or `upgrade`
      subcommands (blocked with exit code 2). Use:
        brew upgrade artagon/aitools/artagon-skills-eval

      Installed CLIs (with bundled `waza` and `skillspec` adapters):
        harness-eval  skill-eval  skill-lint  skillopt-runner  harness-eval-nix-check

      Skill evaluation is subscription-only by default; metered API keys require
      explicit operator authorization and a finite budget.

      Passive operator skills and OpenAPM package are staged under:
        #{opt_pkgshare}/skills
        #{opt_pkgshare}/apm/artagon-skills-eval
        #{opt_pkgshare}/schemas

      Register bundled skills explicitly via:
        aitools-skills sync --tap artagon/aitools --formula artagon-skills-eval

      Read the bundled agent guide offline at:
        #{opt_share}/doc/artagon-skills-eval/AGENTS.md

      This formula does not modify any agent configuration file during install.
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/".config").to_s
    ENV["XDG_CACHE_HOME"] = (testpath/".cache").to_s
    ENV["XDG_DATA_HOME"] = (testpath/".local/share").to_s
    ENV["XDG_STATE_HOME"] = (testpath/".local/state").to_s

    harness_ver = JSON.parse(shell_output("#{bin}/harness-eval version"))
    assert_equal true, harness_ver["ok"]
    assert_equal version.to_s, harness_ver.dig("data", "version")

    skill_ver = JSON.parse(shell_output("#{bin}/skill-eval version"))
    assert_equal true, skill_ver["ok"]
    assert_equal version.to_s, skill_ver.dig("data", "version")

    adapters = JSON.parse(shell_output("#{bin}/harness-eval adapters"))
    assert_equal true, adapters["ok"]
    assert_includes adapters.dig("data", "benchmarks"), "waza"
    assert_includes adapters.dig("data", "benchmarks"), "skillspec"
    assert_includes adapters.dig("data", "sinks"), "waza-outcome"
    assert_includes adapters.dig("data", "optimizers"), "skillspec"

    assert_match "usage", shell_output("#{bin}/skill-lint --help").downcase
    assert_match "skillopt", shell_output("#{bin}/skillopt-runner --help").downcase
    assert_match "nix", shell_output("#{bin}/harness-eval-nix-check --help").downcase

    # Run skill-lint offline on a minimal valid skill tree.
    sample_repo = testpath/"sample-repo"
    sample_skill = sample_repo/"skills/demo-skill"
    sample_skill.mkpath
    (sample_skill/"SKILL.md").write <<~MARKDOWN
      ---
      name: demo-skill
      description: Use when running an isolated Homebrew formula smoke check for skill-lint.
      ---

      # Demo Skill

      Run the deterministic check and report the result.
    MARKDOWN
    lint_out = shell_output("#{bin}/skill-lint --repo-root #{sample_repo} --skills-dir skills")
    assert_match '"ok": true', lint_out

    # Self-updater guard & -- stop-scan.
    %w[update self-update upgrade].each do |subcmd|
      assert_match "brew upgrade artagon/aitools/artagon-skills-eval",
                   shell_output("#{bin}/harness-eval #{subcmd} 2>&1", 2)
    end
    stop_out = shell_output("#{bin}/harness-eval -- update 2>&1", 2)
    refute_match "in-place 'update' is disabled", stop_out

    assert_path_exists pkgshare/"skills/harness-eval/SKILL.md"
    assert_path_exists pkgshare/"skills/harness-eval-author/SKILL.md"
    assert_path_exists pkgshare/"skills/harness-eval-trace/SKILL.md"
    assert_path_exists pkgshare/"apm/artagon-skills-eval/apm.yml"
    assert_path_exists pkgshare/"schemas"
    assert_path_exists doc/"AGENTS.md"
    assert_path_exists prefix/"NOTICE"
  end
end
