class Hashline < Formula
  desc "Hash-anchored line editing for AI coding agents"
  homepage "https://github.com/quangdang46/hashline"
  url "https://github.com/quangdang46/hashline/archive/refs/tags/v0.10.0.tar.gz"
  sha256 "4b58560bdc54140ba458288d9233ab24c23319f4abcd7bb82667edaf2ecf0d49"
  license any_of: ["MIT", "Apache-2.0"]
  head "https://github.com/quangdang46/hashline.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/hashline-0.10.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "62b9bc966be95fce01e54e631e267266308fb6d5a78b2118f1aff5ba790bf844"
    sha256 cellar: :any,                 arm64_linux:  "b511b049f9e41fa88a42c741e7db8a4674b9c3b563e6a6d03c5423ac0166c1bd"
    sha256 cellar: :any,                 x86_64_linux: "c6a9b9b91109b9ddab2362de342223ea0e22726b8ec40124c9c664a2692a1c50"
  end

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args(path: "crates/core", root: libexec)
    # The notice opt-out does not disable the explicit self-updater.
    (bin/"hashline").write <<~SH
      #!/bin/bash
      set -euo pipefail
      if [[ "${1:-}" == update ]]; then
        echo "Homebrew manages hashline upgrades. Run: brew upgrade artagon/aitools/hashline" >&2
        exit 2
      fi
      export HASHLINE_NO_UPDATE_CHECK=1
      exec "#{libexec}/bin/hashline" "$@"
    SH
    chmod 0755, bin/"hashline"

    (pkgshare/"skills/hashline/SKILL.md").write <<~EOS
      ---
      name: hashline
      description: Edit existing files with hash-anchored patches through the hashline tool. Use when you change a file that already exists.
      ---

      # Editing with hashline

      1. Read the file with hashline before you edit it: `hashline read <file>`, or the MCP tool `read`.
      2. Use only the anchors from your most recent hashline read of that file.
      3. Put all changes to one file in one patch: `hashline patch <file> '<patch>'`, or the MCP tool `patch`.
      4. If the patch fails because the content changed, read the file again and try one more time.
      5. After two failures on the same file, use your built-in edit tool and say so in your report.
      6. Create a new file with your built-in write tool.
      7. After any edit that did not go through hashline, or after a formatter run, read the file again before the next patch.
      8. Do not remove or rename a file through hashline unless the user asked for that change.

      Run `hashline guide` for the full patch language. It always matches the installed version.
    EOS
  end

  def caveats
    <<~EOS
      Homebrew manages this copy. Do not run `hashline update`. Use:
        brew upgrade artagon/aitools/hashline

      To register the MCP server, use the path that stays valid after an upgrade:
        #{opt_bin}/hashline mcp
      Example for Claude Code:
        claude mcp add hashline -- #{opt_bin}/hashline mcp

      An agent skill file is in:
        #{opt_pkgshare}/skills/hashline
      Copy or link that directory into the skill directory of your agent.

      This formula does not change any agent configuration file.
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/hashline --version")
    assert_match "brew upgrade artagon/aitools/hashline", shell_output("#{bin}/hashline update --check 2>&1", 2)
    assert_path_exists pkgshare/"skills/hashline/SKILL.md"
    (testpath/"sample.txt").write("alpha\nbeta\n")
    assert_match "alpha", shell_output("#{bin}/hashline read sample.txt")
    system bin/"hashline", "patch", "sample.txt", "DEL 2"
    refute_match "beta", (testpath/"sample.txt").read
  end
end
