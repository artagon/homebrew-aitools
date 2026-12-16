class LeanLspMcp < Formula
  desc "MCP server for Lean 4 theorem proving via Language Server Protocol"
  homepage "https://github.com/oOo0oOo/lean-lsp-mcp"
  url "https://github.com/oOo0oOo/lean-lsp-mcp/archive/refs/tags/v0.33.0.tar.gz"
  sha256 "6cb5a4f6103d8de68929e990c049c1d2f3a1577b65a6012194ec5a4f9b6ded12"
  license "MIT"
  head "https://github.com/oOo0oOo/lean-lsp-mcp.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/lean-lsp-mcp-0.33.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "49216f6e284557f4fae107c1bb9529fcf77672f16108fccdc299bf5f24ccb124"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "8dc83b301e1844bf3dd142342e96e7f1c097fc0c585216c4a88d2b9deb8dfa78"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "47a01dbae6e24419bb577fffca6b74bbdf214258cb47fb7bcc4cabc8ae464995"
  end

  depends_on "uv" => :build
  depends_on "ripgrep"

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
    system "uv", "build", "--wheel",
           "--python", python_arg,
           "--exclude-newer", exclude_newer,
           "--no-cache",
           "--out-dir", wheels_dir,
           "."

    lean_lsp_mcp_whl = wheels_dir.glob("lean_lsp_mcp-*.whl").fetch(0)
    system "uv", "tool", "install", lean_lsp_mcp_whl,
           "--python", python_arg,
           "--exclude-newer", exclude_newer,
           "--no-cache"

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

    ripgrep_bin_dir = formula_opt_bin("ripgrep")

    (bin/"lean-lsp-mcp").write <<~SH
      #!/bin/bash
      # Target contract: macOS /bin/bash 3.2+ wrapper; local-first Lean LSP MCP server.
      set -euo pipefail

      export PATH="${PATH:-/usr/bin:/bin}:#{ripgrep_bin_dir}"
      export DO_NOT_TRACK="${DO_NOT_TRACK:-1}"
      export PYTHONNOUSERSITE="${PYTHONNOUSERSITE:-1}"
      export PYTHONUTF8="${PYTHONUTF8:-1}"

      trim_ws() {
        local s="$1"
        s="${s#"${s%%[![:space:]]*}"}"
        s="${s%"${s##*[![:space:]]}"}"
        printf '%s' "${s}"
      }

      parse_opt_in() {
        local primary_name="$1"
        local primary_val="$2"
        local fallback_name="$3"
        local fallback_val="$4"
        local raw=""
        local var_name=""

        primary_val="$(trim_ws "${primary_val}")"
        fallback_val="$(trim_ws "${fallback_val}")"
        if [[ -n "${primary_val}" ]]; then
          raw="${primary_val}"
          var_name="${primary_name}"
        elif [[ -n "${fallback_val}" ]]; then
          raw="${fallback_val}"
          var_name="${fallback_name}"
        else
          return 1
        fi

        case "${raw}" in
          1 | [Tt][Rr][Uu][Ee] | [Yy][Ee][Ss] | [Oo][Nn])
            return 0
            ;;
          0 | [Ff][Aa][Ll][Ss][Ee] | [Nn][Oo] | [Oo][Ff][Ff])
            return 1
            ;;
          *)
            printf "Warning: ignoring invalid boolean %s='%s' (failing closed).\\n" "${var_name}" "${raw}" >&2
            return 1
            ;;
        esac
      }

      union_disabled_tools() {
        local rest="${1//[[:space:]]/,},"
        local result="lean_leansearch,lean_leanfinder,lean_hammer_premise,lean_loogle"
        local tok=""

        while [[ -n "${rest}" ]]; do
          tok="${rest%%,*}"
          rest="${rest#*,}"
          [[ -z "${tok}" ]] && continue
          if [[ ",${result}," != *",${tok},"* ]]; then
            result="${result},${tok}"
          fi
        done

        printf '%s' "${result}"
      }

      is_loopback_host() {
        case "$1" in
          127.0.0.1 | localhost | ::1 | "[::1]")
            return 0
            ;;
          *)
            return 1
            ;;
        esac
      }

      is_host_flag() {
        local f="$1"
        [[ "${#f}" -ge 4 && "--host" == "${f}"* ]]
      }

      is_disable_tools_flag() {
        local f="$1"
        [[ "${#f}" -ge 3 && "--disable-tools" == "${f}"* ]]
      }

      reject_non_loopback() {
        printf "Error: non-loopback --host '%s' is disabled by default. " "$1" >&2
        printf "Set HOMEBREW_LEAN_LSP_MCP_ALLOW_NON_LOOPBACK=1 or LEAN_LSP_MCP_ALLOW_NON_LOOPBACK=1 to override.\\n" >&2
        exit 2
      }

      remote_search_enabled=0
      if parse_opt_in \\
        "HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH" "${HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH:-}" \\
        "LEAN_LSP_MCP_REMOTE_SEARCH" "${LEAN_LSP_MCP_REMOTE_SEARCH:-}"; then
        remote_search_enabled=1
      fi

      allow_non_loopback=0
      if parse_opt_in \\
        "HOMEBREW_LEAN_LSP_MCP_ALLOW_NON_LOOPBACK" "${HOMEBREW_LEAN_LSP_MCP_ALLOW_NON_LOOPBACK:-}" \\
        "LEAN_LSP_MCP_ALLOW_NON_LOOPBACK" "${LEAN_LSP_MCP_ALLOW_NON_LOOPBACK:-}"; then
        allow_non_loopback=1
      fi

      if [[ "${remote_search_enabled}" -eq 0 ]]; then
        disabled_tools="$(union_disabled_tools "${LEAN_MCP_DISABLED_TOOLS:-}")"
        export LEAN_MCP_DISABLED_TOOLS="${disabled_tools}"
        export LEAN_LOOGLE_LOCAL_ONLY="true"
      fi

      args=()
      expect_val=""
      stop_scan=0

      for arg in "$@"; do
        if [[ "${stop_scan}" -eq 1 ]]; then
          args+=("${arg}")
          continue
        fi

        if [[ "${expect_val}" == "host" ]]; then
          if [[ "${allow_non_loopback}" -eq 0 ]] && ! is_loopback_host "${arg}"; then
            reject_non_loopback "${arg}"
          fi
          args+=("${arg}")
          expect_val=""
          continue
        elif [[ "${expect_val}" == "disable-tools" ]]; then
          if [[ "${remote_search_enabled}" -eq 0 && -n "${arg}" ]]; then
            merged_tools="$(union_disabled_tools "${arg}")"
            args+=("${merged_tools}")
          else
            args+=("${arg}")
          fi
          expect_val=""
          continue
        elif [[ "${expect_val}" == "other" ]]; then
          args+=("${arg}")
          expect_val=""
          continue
        fi

        case "${arg}" in
          --)
            stop_scan=1
            args+=("${arg}")
            ;;
          --*=*)
            flag="${arg%%=*}"
            val="${arg#*=}"
            if is_host_flag "${flag}"; then
              if [[ "${allow_non_loopback}" -eq 0 ]] && ! is_loopback_host "${val}"; then
                reject_non_loopback "${val}"
              fi
              args+=("${arg}")
            elif is_disable_tools_flag "${flag}"; then
              if [[ "${remote_search_enabled}" -eq 0 && -n "${val}" ]]; then
                merged_tools="$(union_disabled_tools "${val}")"
                args+=("${flag}=${merged_tools}")
              else
                args+=("${arg}")
              fi
            else
              args+=("${arg}")
            fi
            ;;
          --transport | --port | --lean-project-path | --tool-descriptions | --instructions | --loogle-cache-dir | --repl-timeout)
            expect_val="other"
            args+=("${arg}")
            ;;
          --*)
            if is_host_flag "${arg}"; then
              expect_val="host"
            elif is_disable_tools_flag "${arg}"; then
              expect_val="disable-tools"
            fi
            args+=("${arg}")
            ;;
          *)
            args+=("${arg}")
            ;;
        esac
      done

      exec "#{libexec}/bin/lean-lsp-mcp" ${args[@]+"${args[@]}"}
    SH
    chmod 0755, bin/"lean-lsp-mcp"
  end

  def caveats
    <<~EOS
      Homebrew manages upgrades via:
        brew upgrade artagon/aitools/lean-lsp-mcp

      Prerequisite: Lean 4 projects require `elan` (`lean` and `lake`) on `PATH`:
        brew install elan-init

      Hardened local-first defaults in `lean-lsp-mcp`:
        - Remote search tools (`lean_leansearch`, `lean_leanfinder`,
          `lean_hammer_premise`, `lean_loogle`) are always unioned into
          `LEAN_MCP_DISABLED_TOOLS` and `LEAN_LOOGLE_LOCAL_ONLY=true` is enforced.
          Opt in to remote search backends with:
            HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH=1
          or:
            LEAN_LSP_MCP_REMOTE_SEARCH=1
        - Non-loopback `--host` values (anything other than `127.0.0.1`,
          `localhost`, `::1`, or `[::1]`) are rejected (`exit 2`).
          Opt in to non-loopback binds with:
            HOMEBREW_LEAN_LSP_MCP_ALLOW_NON_LOOPBACK=1
          or:
            LEAN_LSP_MCP_ALLOW_NON_LOOPBACK=1

      Register the local stdio MCP server with:
        #{opt_bin}/lean-lsp-mcp

      This formula does not modify any agent configuration file during install.
    EOS
  end

  test do
    require "open3"
    require "timeout"

    ENV["HOME"] = testpath.to_s
    ENV.delete("HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH")
    ENV.delete("LEAN_LSP_MCP_REMOTE_SEARCH")
    ENV.delete("HOMEBREW_LEAN_LSP_MCP_ALLOW_NON_LOOPBACK")
    ENV.delete("LEAN_LSP_MCP_ALLOW_NON_LOOPBACK")
    ENV.delete("LEAN_MCP_DISABLED_TOOLS")
    ENV.delete("LEAN_LOOGLE_LOCAL_ONLY")

    help_out = shell_output("#{bin}/lean-lsp-mcp --help")
    assert_match "Lean LSP MCP Server", help_out
    assert_match "--transport", help_out
    assert_match "--host", help_out
    assert_match "--port", help_out
    assert_match version.to_s, shell_output("#{bin}/lean-lsp-mcp --version")

    remote_tools = %w[
      lean_leansearch
      lean_leanfinder
      lean_hammer_premise
      lean_loogle
    ]

    init_req = {
      jsonrpc: "2.0",
      id:      1,
      method:  "initialize",
      params:  {
        protocolVersion: "2025-06-18",
        capabilities:    {},
        clientInfo:      { name: "homebrew", version: "1" },
      },
    }.to_json
    inited_notif = { jsonrpc: "2.0", method: "notifications/initialized" }.to_json
    list_req = { jsonrpc: "2.0", id: 2, method: "tools/list" }.to_json

    list_tools = lambda do |extra_args = [], env = {}|
      tools = nil
      stage = "start"
      err_buf = +""
      Open3.popen3(env, (bin/"lean-lsp-mcp").to_s, *extra_args) do |stdin, stdout, stderr, wait_thr|
        err_thread = Thread.new do
          while (line = stderr.gets)
            err_buf << line
          end
        end
        Timeout.timeout(30) do
          stage = "init_write"
          stdin.puts init_req
          stdin.flush
          stage = "init_read"
          init_line = stdout.gets
          assert init_line, "Expected initialize response; stderr: #{err_buf}"
          assert_equal 1, JSON.parse(init_line)["id"]

          stage = "list_write"
          stdin.puts inited_notif
          stdin.puts list_req
          stdin.flush
          stage = "list_read"
          list_line = stdout.gets
          assert list_line, "Expected tools/list response; stderr: #{err_buf}"
          list_msg = JSON.parse(list_line)
          assert_equal 2, list_msg["id"]
          tools = list_msg.dig("result", "tools").map { |tool| tool["name"] }

          stage = "close_wait"
          stdin.close
          wait_thr.value
          err_thread.join(2)
        end
      rescue Timeout::Error
        flunk "Timed out at stage=#{stage} env=#{env.inspect} stderr=#{err_buf.inspect}"
      ensure
        if wait_thr.alive?
          Process.kill("KILL", wait_thr.pid)
          wait_thr.value
        end
        err_thread&.join(1)
      end
      tools
    end

    # 1. Default (unset and empty LEAN_MCP_DISABLED_TOOLS): remote tools disabled,
    #    and LEAN_LOOGLE_LOCAL_ONLY=true is enforced even if env has an invalid value.
    [
      { "LEAN_LOOGLE_LOCAL_ONLY" => "bogus" },
      { "LEAN_MCP_DISABLED_TOOLS" => "" },
    ].each do |env|
      default_tools = list_tools.call([], env)
      assert_includes default_tools, "lean_goal"
      assert_includes default_tools, "lean_local_search"
      remote_tools.each { |t| refute_includes default_tools, t }
    end

    # 2. Partial user LEAN_MCP_DISABLED_TOOLS is unioned with the 4 remote tools.
    partial_tools = list_tools.call([], { "LEAN_MCP_DISABLED_TOOLS" => "lean_loogle, lean_build" })
    assert_includes partial_tools, "lean_goal"
    refute_includes partial_tools, "lean_build"
    remote_tools.each { |t| refute_includes partial_tools, t }

    # 3. Malformed/whitespace-separated LEAN_MCP_DISABLED_TOOLS is unioned cleanly without globbing.
    malformed_tools = list_tools.call(
      [],
      { "LEAN_MCP_DISABLED_TOOLS" => " , lean_build   lean_run_code , , * , " },
    )
    assert_includes malformed_tools, "lean_goal"
    refute_includes malformed_tools, "lean_build"
    refute_includes malformed_tools, "lean_run_code"
    remote_tools.each { |t| refute_includes malformed_tools, t }

    # 4. CLI --disable-tools cannot bypass the default remote-tool exclusions.
    cli_disabled_tools = list_tools.call(["--disable-tools", "lean_build"])
    assert_includes cli_disabled_tools, "lean_goal"
    refute_includes cli_disabled_tools, "lean_build"
    remote_tools.each { |t| refute_includes cli_disabled_tools, t }

    # 5. Invalid opt-in value fails closed.
    fail_closed_tools = list_tools.call([], { "HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH" => "maybe" })
    remote_tools.each { |t| refute_includes fail_closed_tools, t }

    # 6. Explicit opt-in enables the 4 remote search tools and stops forcing LEAN_LOOGLE_LOCAL_ONLY.
    %w[HOMEBREW_LEAN_LSP_MCP_REMOTE_SEARCH LEAN_LSP_MCP_REMOTE_SEARCH].each do |env_key|
      opted_in_tools = list_tools.call([], { env_key => "1" })
      remote_tools.each { |t| assert_includes opted_in_tools, t }
    end
    _out, err, status = Open3.capture3(
      { "LEAN_LSP_MCP_REMOTE_SEARCH" => "1", "LEAN_LOOGLE_LOCAL_ONLY" => "bogus" },
      (bin/"lean-lsp-mcp").to_s,
      stdin_data: "",
    )
    refute_predicate status, :success?
    assert_match "LEAN_LOOGLE_LOCAL_ONLY", err

    # 7. Non-loopback --host rejection and explicit opt-in override.
    assert_match "non-loopback --host", shell_output("#{bin}/lean-lsp-mcp --host 0.0.0.0 2>&1", 2)
    assert_match "non-loopback --host", shell_output("#{bin}/lean-lsp-mcp --host=0.0.0.0 2>&1", 2)
    assert_match "non-loopback --host", shell_output("#{bin}/lean-lsp-mcp --host :: 2>&1", 2)
    assert_match "non-loopback --host", shell_output("#{bin}/lean-lsp-mcp --ho 0.0.0.0 2>&1", 2)

    %w[127.0.0.1 localhost ::1 [::1]].each do |host|
      assert_match version.to_s, shell_output("#{bin}/lean-lsp-mcp --host #{host} --version")
      assert_match version.to_s, shell_output("#{bin}/lean-lsp-mcp --host=#{host} --version")
    end

    %w[HOMEBREW_LEAN_LSP_MCP_ALLOW_NON_LOOPBACK LEAN_LSP_MCP_ALLOW_NON_LOOPBACK].each do |env_key|
      with_env({ env_key => "1" }) do
        assert_match version.to_s, shell_output("#{bin}/lean-lsp-mcp --host 0.0.0.0 --version")
        assert_match version.to_s, shell_output("#{bin}/lean-lsp-mcp --host=0.0.0.0 --version")
      end
    end

    # 8. CLI flag scanning stops at `--`.
    stop_scan_out = shell_output("#{bin}/lean-lsp-mcp -- --host 0.0.0.0 2>&1", 2)
    refute_match "non-loopback --host", stop_scan_out
    assert_match "unrecognized arguments", stop_scan_out
  end
end
