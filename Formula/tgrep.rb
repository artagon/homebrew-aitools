class Tgrep < Formula
  desc "Trigram-indexed grep for fast regex search in large codebases"
  homepage "https://github.com/microsoft/tgrep"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/tgrep-1.3.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "4e9a399f4bba3e9360a4164a23a02020f2257a98544f95746b08fbc5eeda1b2e"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "6173ac7e9b09f9bc9a76b4b4966080c7aad821f95bef519bd036166adee1a881"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "e23576628744fad7108f99e144ea801c75de8703e0dce6a1eda32324d6be4349"
  end

  on_macos do
    on_arm do
      url "https://github.com/microsoft/tgrep/releases/download/v1.3.0/tgrep-v1.3.0-aarch64-apple-darwin.tar.gz"
      sha256 "86e91a3d59d5c38af2ea49a2739dd4c06d1d7b119552732b2e37992adf8eebb3"
    end
    on_intel do
      url "https://github.com/microsoft/tgrep/releases/download/v1.3.0/tgrep-v1.3.0-x86_64-apple-darwin.tar.gz"
      sha256 "9e35b9972f44c6c4416106dc5fa5a33d894b2b4bab02a8bac2f1db088b58e4ee"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/microsoft/tgrep/releases/download/v1.3.0/tgrep-v1.3.0-aarch64-unknown-linux-musl.tar.gz"
      sha256 "4d1cf675791e6ed7352c88b99c36bb99552e8551ad5be2e0b84f42f14f7df68c"
    end
    on_intel do
      url "https://github.com/microsoft/tgrep/releases/download/v1.3.0/tgrep-v1.3.0-x86_64-unknown-linux-musl.tar.gz"
      sha256 "9d6966e6234243f9afc05d8e9c6644acbcc4c8f8b0d910c378adacc5921803b1"
    end
  end

  def install
    bin.install "tgrep"
    doc.install "README.md"
  end

  def caveats
    <<~EOS
      To build a trigram index for a repository:
        tgrep index .

      To run a search server in the background:
        tgrep serve . &

      To check index and server status:
        tgrep status .

      For AI coding agent guidelines, see:
        https://github.com/microsoft/tgrep/blob/main/AGENTS.md
    EOS
  end

  test do
    assert_match "tgrep #{version}", shell_output("#{bin}/tgrep --version")

    (testpath/"src/main.rs").write <<~EOS
      fn greet(name: &str) -> String {
          format!("Hello, {}!", name)
      }

      fn main() {
          println!("{}", greet("tgrep"));
      }
    EOS

    assert_path_exists doc/"README.md"

    # Test direct scan without index
    assert_match "Hello, {}!", shell_output("#{bin}/tgrep --no-index 'Hello' #{testpath}/src")

    # Test building trigram index and querying through index
    system bin/"tgrep", "index", testpath/"src"
    assert_path_exists testpath/"src/.tgrep"

    status_output = shell_output("#{bin}/tgrep status #{testpath}/src")
    assert_match "Trigrams:", status_output
    assert_match "Hidden coverage: complete", status_output

    search_output = shell_output("#{bin}/tgrep 'greet' #{testpath}/src")
    assert_match "greet(name: &str)", search_output
    assert_match "println!(\"{}\", greet(\"tgrep\"))", search_output
  end
end
