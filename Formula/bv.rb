class Bv < Formula
  desc "Graph-aware terminal viewer and triage engine for Beads projects"
  homepage "https://github.com/Dicklesworthstone/beads_viewer"
  # MIT License with OpenAI/Anthropic Rider; full text installed to prefix/LICENSE.
  license :cannot_represent

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/bv-0.29.1"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "206eeaf9224b96a11039d1be3b93a688a67cd253b76ce949cc40f7f094fbfe07"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "4539ce0802d12830bbab5110aaf7dd887cd81a33c90e336b5997033428a60a60"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "82633b795423229f31bb5f56784c9b4471c83bb60fe0d7a0d8c0fef0c5472c77"
  end

  on_macos do
    on_arm do
      url "https://github.com/Dicklesworthstone/beads_viewer/releases/download/v0.29.1/bv_0.29.1_darwin_arm64.tar.gz"
      sha256 "ab7f37418d972ca30d4160736e1f03792340dffe3b64c7a8fb02cea3e0c8617c"
    end
    on_intel do
      url "https://github.com/Dicklesworthstone/beads_viewer/releases/download/v0.29.1/bv_0.29.1_darwin_amd64.tar.gz"
      sha256 "9c43a830cb7fdc893719564a11036f5c86763cc1c18fe61794601ef66a01a184"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/Dicklesworthstone/beads_viewer/releases/download/v0.29.1/bv_0.29.1_linux_arm64.tar.gz"
      sha256 "a070ae2ad47df8607cbe4337820d0fc70b9f24dda3ee5383ff37c1a675a0dde6"
    end
    on_intel do
      url "https://github.com/Dicklesworthstone/beads_viewer/releases/download/v0.29.1/bv_0.29.1_linux_amd64.tar.gz"
      sha256 "08a1098406d8f3ef81ac2b692118a8cc59e8c36b4adcf86b1e3612e27887ca4b"
    end
  end

  conflicts_with "beads_viewer", because: "both install `bv` binaries"

  def install
    bin.install "bv"
    doc.install "README.md"
    prefix.install "LICENSE"
    generate_completions_from_executable(bin/"bv", shell_parameter_format: :cobra)
  end

  def caveats
    <<~EOS
      Homebrew manages this installation. Do not run `bv --update`; upgrade with:
        brew upgrade artagon/aitools/bv
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/"config").to_s

    assert_match "v#{version}", shell_output("#{bin}/bv --version")
    assert_match "failed to read beads directory",
                 shell_output("#{bin}/bv --robot-insights 2>&1", 1)

    (testpath/".beads/issues.jsonl").write <<~JSON
      {"id":"bv-1","title":"Verify Homebrew triage","status":"open","priority":1,"issue_type":"task","created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}
    JSON
    assert_match "Verify Homebrew triage", shell_output("#{bin}/bv --robot-triage")
    assert_path_exists prefix/"LICENSE"
  end
end
