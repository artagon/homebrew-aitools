class Qrst < Formula
  desc "Local Markdown search CLI with keyword and vector retrieval"
  homepage "https://github.com/vectorian-rs/qrst"
  url "https://github.com/vectorian-rs/qrst/releases/download/v0.1.0/qrst-aarch64-apple-darwin.tar.gz"
  sha256 "37f08b3a7b02ef5bdd67afcb3d7044b64806f13fa1e9d958405634c2fe0f505d"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on :macos

  resource "license" do
    url "https://raw.githubusercontent.com/vectorian-rs/qrst/v0.1.0/LICENSE"
    sha256 "ddb7db4cf8c03acf8c413280e127bf5131f81c472ccae3b75c4925cfef8a0e23"
  end

  def install
    bin.install "qrst"
    resource("license").stage { prefix.install "LICENSE" }
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/qrst index <directory> and qrst search <keyword>.
      The packaged upstream release is for Apple Silicon macOS.

      Upgrade with:
        brew upgrade artagon/aitools/qrst
    EOS
  end

  test do
    (testpath/"notes").mkpath
    (testpath/"notes/cache.md").write <<~MARKDOWN
      # Cache invalidation

      Cache invalidation removes stale entries from the shared cache. Keep
      the cache bounded and verify that each entry expires after its lease.
      Record the invalidation event so operators can confirm the refresh.
    MARKDOWN
    args = ["-c", testpath/"absent.toml", "-d", testpath/"index"]
    system bin/"qrst", *args, "index", testpath/"notes"
    assert_match "cache.md", shell_output("#{bin}/qrst #{args.shelljoin} search invalidation")
  end
end
