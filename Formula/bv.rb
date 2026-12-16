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
      url "https://github.com/Dicklesworthstone/beads_viewer/releases/download/v0.30.0/bv_0.30.0_darwin_arm64.tar.gz"
      sha256 "e1405d205223dd4f638af1d6589d70894e99c022cad9bb059bfe1b93418af966"
    end
    on_intel do
      url "https://github.com/Dicklesworthstone/beads_viewer/releases/download/v0.30.0/bv_0.30.0_darwin_amd64.tar.gz"
      sha256 "993cb448454eb87a230802aaea80211219867b859c5d26504229e01979820885"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/Dicklesworthstone/beads_viewer/releases/download/v0.30.0/bv_0.30.0_linux_arm64.tar.gz"
      sha256 "020f9bddcadfdcc38560dfa9209e998aff92fa53d643046a6ed5d3d7270d4237"
    end
    on_intel do
      url "https://github.com/Dicklesworthstone/beads_viewer/releases/download/v0.30.0/bv_0.30.0_linux_amd64.tar.gz"
      sha256 "057bf712c4fa4992fcba0ffba9cdd4b07388d5c572c59e218ab1db6faf1a1b51"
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
