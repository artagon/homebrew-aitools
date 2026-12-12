class Qrst < Formula
  desc "Local Markdown search CLI with keyword and vector retrieval"
  homepage "https://github.com/vectorian-rs/qrst"
  url "https://github.com/vectorian-rs/qrst/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "5cd5f329a21f930c37dd2fc7ad898d7a7243c453c3add507292919596b5fae94"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/qrst-0.1.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "d446df93ead8a61ce78ffcd2939800bb8eae6a46abdbfce7681063c8679b9640"
    sha256 cellar: :any,                 arm64_linux:  "79388a8adeeac82deed627014e20090c4d0f2a11be0493d2b2ed432c9885453d"
    sha256 cellar: :any,                 x86_64_linux: "efd4a1b8db3368f012b689c2555f13b0b91fa909e3f6d4b988f605f85b70f722"
  end

  on_macos do
    depends_on arch: :arm64
    on_arm do
      url "https://github.com/vectorian-rs/qrst/releases/download/v0.1.0/qrst-aarch64-apple-darwin.tar.gz"
      sha256 "37f08b3a7b02ef5bdd67afcb3d7044b64806f13fa1e9d958405634c2fe0f505d"
    end
  end

  on_linux do
    depends_on "openssl@3" => :build
    depends_on "pkgconf" => :build
    depends_on "rust" => :build
  end

  resource "license" do
    url "https://raw.githubusercontent.com/vectorian-rs/qrst/v0.1.0/LICENSE"
    sha256 "ddb7db4cf8c03acf8c413280e127bf5131f81c472ccae3b75c4925cfef8a0e23"
  end

  deny_network_access! :test

  def install
    if OS.mac?
      bin.install "qrst"
    else
      # ort-sys verifies the static ONNX Runtime archive against its pinned digest.
      ENV["XDG_CACHE_HOME"] = (buildpath/".cache").to_s
      ENV["CARGO_PROFILE_RELEASE_DEBUG"] = "0"
      system "cargo", "install", *std_cargo_args(path: "crates/qrst")
    end
    resource("license").stage { prefix.install "LICENSE" }
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/qrst index <directory> and qrst search <keyword>.
      The Apple Silicon macOS package uses the upstream release binary.
      Linux builds are compiled from the pinned source release.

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
