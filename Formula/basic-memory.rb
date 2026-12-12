class BasicMemory < Formula
  desc "Local-first knowledge graph and stdio MCP server for AI agents"
  homepage "https://github.com/basicmachines-co/basic-memory"
  url "https://github.com/basicmachines-co/basic-memory/archive/refs/tags/v1.1.0.tar.gz"
  sha256 "1095af6fed433a8ca94a4045f270748d8284e13943e1c76d3f2534eeb5bcc167"
  license "AGPL-3.0-or-later"
  head "https://github.com/basicmachines-co/basic-memory.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/basic-memory-1.1.0"
    sha256 cellar: :any, arm64_tahoe:  "ea4684890aa02213c420a10adccc01bd41c76f0741dba03b31cbb022cf1fa5de"
    sha256 cellar: :any, arm64_linux:  "50acd4a1975eb6591b3152c2a2efd0700967f82745692edaddff4ffc17df72be"
    sha256 cellar: :any, x86_64_linux: "ea374741adc7daab4206a40443daf2138483c7395e2b73215371f8fe61100d66"
  end

  depends_on "uv" => :build

  on_linux do
    depends_on "patchelf" => :build
    depends_on "python@3.13"
    depends_on "zlib-ng-compat"
  end

  preserve_rpath

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/a5991662d1904fae839527a0f184222967280c71.tar.gz"
    sha256 "295342f5e14cdb13f3d7827f6a819d689622d902fe71213e4370d15d5609b9ca"
  end

  def install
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
    ENV["UV_DYNAMIC_VERSIONING_BYPASS"] = version.to_s

    # Python 3.13 is required for onnxruntime/fastembed wheels.
    system "uv", "tool", "install", ".", "--python", python_arg,
           "--exclude-newer", "2026-12-11T00:00:00Z", "--no-cache"

    # Set @rpath dylib IDs on bundled wheel dylibs (e.g. Pillow's PIL/.dylibs) on macOS,
    # and append HOMEBREW_PREFIX/lib to Linux wheel shared objects needing libz.so.1.
    if OS.mac?
      libexec.glob("**/*.dylib", File::FNM_DOTMATCH).each do |dylib|
        next if dylib.symlink? || !dylib.file?

        change_dylib_id dylib, "@rpath/#{dylib.basename}"
      end
    else
      lib_dir = (HOMEBREW_PREFIX/"lib").to_s
      libexec.glob("**/*.so*", File::FNM_DOTMATCH).each do |so|
        next if so.symlink? || !so.file? || so.binread(4) != "\x7fELF"

        needed = Utils.safe_popen_read("patchelf", "--print-needed", so).lines(chomp: true)
        next if needed.exclude?("libz.so.1")

        entries = Utils.safe_popen_read("patchelf", "--print-rpath", so).chomp.split(":").reject(&:empty?)
        next if entries.include?(lib_dir)

        entries << lib_dir
        system "patchelf", "--set-rpath", entries.join(":"), so
      rescue ErrorDuringExecution
        next
      end
    end

    apm_dir = pkgshare/"apm/#{name}"
    (apm_dir/"skills").mkpath
    Dir["skills/memory-*"].each do |skill_dir|
      cp_r skill_dir, apm_dir/"skills"/File.basename(skill_dir)
    end
    resource("artagon-plugins").stage do
      cp_r "plugins/artagon-basic-memory/skills/basic-memory", apm_dir/"skills/basic-memory"
      (pkgshare/"plugins").mkpath
      cp_r "plugins/artagon-basic-memory", pkgshare/"plugins/artagon-basic-memory"
    end
    (apm_dir/"apm.yml").write <<~YAML
      name: basic-memory
      version: "#{version}"
      description: "Local-first Markdown knowledge graph workflows, bm CLI commands, and local-stdio-only MCP setup for basic-memory."
      author: Basic Machines
      license: AGPL-3.0-or-later
      dependencies:
        apm: []
        mcp: []
        lsp: []
      includes:
        - skills
    YAML
    pkgshare.install_symlink apm_dir/"skills" => "skills"

    %w[basic-memory bm].each do |cmd|
      (bin/cmd).write <<~SH
        #!/bin/bash
        # Target contract: macOS /bin/bash 3.2+ wrapper; local stdio JSON-RPC only.
        set -euo pipefail

        export BASIC_MEMORY_AUTO_UPDATE="false"
        export BASIC_MEMORY_NO_PROMOS="1"
        export BASIC_MEMORY_CLOUD_PROMO_OPT_OUT="true"
        export BASIC_MEMORY_FORCE_LOCAL="true"
        export BASIC_MEMORY_EXPLICIT_ROUTING="true"
        export BASIC_MEMORY_LOGFIRE_ENABLED="false"
        export BASIC_MEMORY_LOGFIRE_SEND_TO_LOGFIRE="false"

        expect_val=""
        seen_subcmd=0
        for arg in "$@"; do
          if [[ "${expect_val}" = "--transport" ]]; then
            if [[ "${arg}" != "stdio" ]]; then
              printf "Error: basic-memory HTTP/SSE transports ('%s') are disabled; only '--transport stdio' is permitted.\\n" "${arg}" >&2
              exit 2
            fi
            expect_val=""
            continue
          elif [[ -n "${expect_val}" ]]; then
            expect_val=""
            continue
          fi

          case "${arg}" in
            --)
              break
              ;;
            --cloud | --cloud=*)
              printf '%s\\n' "Error: basic-memory cloud routing ('--cloud') is disabled in this Homebrew build (local stdio only)." >&2
              exit 2
              ;;
            --transport)
              expect_val="--transport"
              ;;
            --transport=stdio)
              ;;
            --transport=*)
              printf "Error: basic-memory HTTP/SSE transports ('%s') are disabled; only '--transport=stdio' is permitted.\\n" "${arg}" >&2
              exit 2
              ;;
            -p | --project | --config)
              if [[ "${seen_subcmd}" -eq 0 ]]; then
                expect_val="${arg}"
              fi
              ;;
            -*)
              ;;
            *)
              if [[ "${seen_subcmd}" -eq 0 ]]; then
                seen_subcmd=1
                case "${arg}" in
                  cloud)
                    printf '%s\\n' "Error: basic-memory cloud mode is disabled in this Homebrew build (local stdio only)." >&2
                    exit 2
                    ;;
                  update)
                    printf '%s\\n' "Error: Homebrew manages basic-memory upgrades. Run: brew upgrade artagon/aitools/basic-memory" >&2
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
      Homebrew manages upgrades; do not run `basic-memory update` or `bm update`. Use:
        brew upgrade artagon/aitools/basic-memory

      This build enforces local stdio JSON-RPC only:
        - `cloud`, `--cloud`, `streamable-http`, and `sse` transports are disabled
        - startup auto-updates, promos, and telemetry are disabled

      Register the stdio MCP server with:
        #{opt_bin}/basic-memory mcp

      Bundled agent skills, OpenAPM package, and plugin are installed under:
        #{opt_pkgshare}/skills
        #{opt_pkgshare}/apm/#{name}
        #{opt_pkgshare}/plugins/artagon-basic-memory

      This formula does not modify any agent configuration file.
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["BASIC_MEMORY_CONFIG_DIR"] = (testpath/".basic-memory").to_s
    ENV["BASIC_MEMORY_HOME"] = (testpath/"notes").to_s

    assert_match version.to_s, shell_output("#{bin}/basic-memory --version")
    assert_match version.to_s, shell_output("#{bin}/bm --version")

    assert_match "cloud mode is disabled", shell_output("#{bin}/basic-memory cloud login 2>&1", 2)
    assert_match "cloud routing ('--cloud') is disabled", shell_output("#{bin}/bm status --cloud 2>&1", 2)
    assert_match "HTTP/SSE transports", shell_output("#{bin}/basic-memory mcp --transport sse 2>&1", 2)
    assert_match "HTTP/SSE transports", shell_output("#{bin}/bm mcp --transport=streamable-http 2>&1", 2)
    assert_match "brew upgrade artagon/aitools/basic-memory", shell_output("#{bin}/bm update 2>&1", 2)

    # Positional arguments named "cloud" or "update" on local commands must NOT be blocked by the wrapper.
    (testpath/"notes").mkpath
    (testpath/"notes/design.md").write("# Architecture\nLocal notes mentioning cloud and update terms.\n")
    refute_match "disabled in this Homebrew build", shell_output("#{bin}/bm tool search-notes cloud 2>&1 || true")

    requests = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"brew","version":"1"}}}
    JSON
    assert_match "protocolVersion", pipe_output("#{bin}/basic-memory mcp", requests, 0)

    assert_path_exists pkgshare/"skills/memory-notes/SKILL.md"
    assert_path_exists pkgshare/"skills/basic-memory/SKILL.md"
    assert_path_exists pkgshare/"apm/#{name}/apm.yml"
    refute_path_exists pkgshare/"apm/#{name}/apm.lock.yaml"
    assert_match "version: \"#{version}\"", (pkgshare/"apm/#{name}/apm.yml").read
    assert_match "license: AGPL-3.0-or-later", (pkgshare/"apm/#{name}/apm.yml").read
    refute_match(/^targets:/, (pkgshare/"apm/#{name}/apm.yml").read)
    assert_path_exists pkgshare/"apm/#{name}/skills"
    refute_predicate pkgshare/"apm/#{name}/skills", :symlink?
    assert_empty (pkgshare/"apm/#{name}").glob("**/*", File::FNM_DOTMATCH).select(&:symlink?)
    assert_path_exists pkgshare/"apm/#{name}/skills/memory-notes/SKILL.md"
    assert_path_exists pkgshare/"apm/#{name}/skills/basic-memory/SKILL.md"
    assert_path_exists pkgshare/"plugins/artagon-basic-memory/.claude-plugin/plugin.json"
  end
end
