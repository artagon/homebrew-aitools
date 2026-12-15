class FffMcp < Formula
  desc "Fast, frecency-ranked file search MCP server for AI agents"
  homepage "https://github.com/dmtrKovalenko/fff"
  license "MIT"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/fff-mcp-0.11.0_1"
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "8ae5bbcc1692112426729de03fa03e1f4628cbb3e87e6fa16a6ed580148ccb65"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "2859efb49744d18ea65f6bcaf932d8fab9a6aa69e65571334a155eb481d3fc56"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "863074c7e9982fa5ccb9bbfb622af08d95c089fa9568c7cc634777ad0f16df81"
  end

  on_macos do
    # Upstream release builds set MACOSX_DEPLOYMENT_TARGET=13.
    depends_on macos: :ventura

    on_arm do
      url "https://github.com/dmtrKovalenko/fff/releases/download/v0.12.1/fff-mcp-aarch64-apple-darwin"
      sha256 "a4516eed7c82bcfef6e72b59f63d67d09e2c8e07d010d06897962a709b76ed7a"
    end
    on_intel do
      url "https://github.com/dmtrKovalenko/fff/releases/download/v0.12.1/fff-mcp-x86_64-apple-darwin"
      sha256 "f23fad62d65c85b0f9a970e619ef4b5e66da325cc73908927b429709c77cf64d"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dmtrKovalenko/fff/releases/download/v0.12.1/fff-mcp-aarch64-unknown-linux-gnu"
      sha256 "c156bc71dca1d63c3954947806f63613c241839aea1049773b0944d42da7fd07"
    end
    on_intel do
      url "https://github.com/dmtrKovalenko/fff/releases/download/v0.12.1/fff-mcp-x86_64-unknown-linux-gnu"
      sha256 "8d2867452af8f10defa8b3c97bb2474ffcd8faed85cf0bc7a7fb0afeefa2abc3"
    end
  end

  # The release asset is a bare binary, so take upstream's license from the same tag.
  resource "license" do
    url "https://raw.githubusercontent.com/dmtrKovalenko/fff/v0.12.1/LICENSE"
    sha256 "f8264de82db188834a5711d7e348dc08c33db14f79bb587ccb42616fd694ee81"
  end

  def install
    libexec.install Dir["fff-mcp-*"].first => "fff-mcp"
    chmod 0755, libexec/"fff-mcp"
    (bin/"fff-mcp").write <<~SH
      #!/bin/bash
      # Target contract: macOS /bin/bash 3.2+ wrapper.
      set -euo pipefail

      has_flag=0
      is_info=0
      skip_next=0
      for arg in "$@"; do
        if [[ "${skip_next}" -eq 1 ]]; then
          skip_next=0
          continue
        fi
        case "${arg}" in
          --)
            break
            ;;
          --frecency-db|--history-db|--log-file|--log-level|--max-cached-files|--idle-timeout-secs)
            skip_next=1
            ;;
          --no-update-check)
            has_flag=1
            ;;
          -h|--help|-V|--version)
            is_info=1
            ;;
          *)
            ;;
        esac
      done

      if [[ "${has_flag}" -eq 0 && "${is_info}" -eq 0 ]]; then
        exec "#{libexec}/fff-mcp" --no-update-check "$@"
      fi
      exec "#{libexec}/fff-mcp" "$@"
    SH
    chmod 0755, bin/"fff-mcp"
    resource("license").stage { prefix.install "LICENSE" }
  end

  def caveats
    <<~EOS
      Homebrew manages upgrades via:
        brew upgrade artagon/aitools/fff-mcp

      Register #{opt_bin}/fff-mcp as a stdio MCP server. Startup update checks are
      disabled automatically (`--no-update-check`); pass `--frecency-db <file>` to
      rank results by frecency.
    EOS
  end

  test do
    ENV["XDG_STATE_HOME"] = (testpath/".local/state").to_s

    assert_match "fff-mcp #{version}", shell_output("#{bin}/fff-mcp --version")
    # Offline: --healthcheck returns before the update check and the MCP server start.
    (testpath/"repo").mkpath
    (testpath/"--no-update-check").mkpath
    (testpath/"state").mkpath
    output = shell_output("#{bin}/fff-mcp --healthcheck --no-update-check " \
                          "--frecency-db #{testpath}/state/frecency.db " \
                          "--history-db #{testpath}/state/history.db #{testpath}/repo")
    assert_match "All checks passed.", output
    refute_match "path not resolved", output

    delim_out = cd testpath do
      shell_output("#{bin}/fff-mcp --healthcheck " \
                   "--frecency-db #{testpath}/state/frecency2.db " \
                   "--history-db #{testpath}/state/history2.db -- --no-update-check")
    end
    assert_match "Base path: --no-update-check", delim_out
    assert_match "All checks passed.", delim_out

    assert_path_exists prefix/"LICENSE"
  end
end
