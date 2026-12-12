class Agentsync < Formula
  desc "Sync AI agent configurations and MCP servers via symbolic links"
  homepage "https://github.com/dallay/agentsync"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/agentsync-1.54.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "aaefd1b24e355c0da5dc8efa5f69aff41e72a16d79f738a8824bcd0301068415"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "150cd11c560e112c28e76d14eeadccf501ca762de26a1e6fe73b9923d94d70d7"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "6a850841aac092381f532fe1ab93d2ff41d317faefd08ca0fc68b4b37fffec0a"
  end

  on_macos do
    on_arm do
      url "https://github.com/dallay/agentsync/releases/download/v1.54.0/agentsync-1.54.0-aarch64-apple-darwin.tar.gz"
      sha256 "21dbe41da183ee4c24067c96f6ef3940db759be5cee61651121e2310752fdddf"
    end
    on_intel do
      url "https://github.com/dallay/agentsync/releases/download/v1.54.0/agentsync-1.54.0-x86_64-apple-darwin.tar.gz"
      sha256 "f381e89ca406c8c6db4916fb89b851fc4bf57a6174486bc47ecf2c9125af8848"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dallay/agentsync/releases/download/v1.54.0/agentsync-1.54.0-aarch64-unknown-linux-musl.tar.gz"
      sha256 "c097b308b8b5fd5e70bab4fc7ac5a5810bc699931f0277069b1fd76fbdd59483"
    end
    on_intel do
      url "https://github.com/dallay/agentsync/releases/download/v1.54.0/agentsync-1.54.0-x86_64-unknown-linux-musl.tar.gz"
      sha256 "1956f5d9a5952d52f72c27d53992d6bc8d6e665155a41ba34def590b1961299a"
    end
  end

  def install
    libexec.install "agentsync"
    chmod 0755, libexec/"agentsync"
    (bin/"agentsync").write_env_script libexec/"agentsync", AGENTSYNC_NO_UPDATE_CHECK: "1"
    doc.install "README.md"
    prefix.install "LICENSE"
  end

  def caveats
    <<~EOS
      Automatic upstream update checks are disabled.
      Use Homebrew to upgrade instead of an upstream updater:
        brew upgrade artagon/aitools/agentsync
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/"config").to_s
    assert_match version.to_s, shell_output("#{bin}/agentsync --version")
    system bin/"agentsync", "init"
    assert_path_exists testpath/".agents/agentsync.toml"
    assert_path_exists prefix/"LICENSE"
  end
end
