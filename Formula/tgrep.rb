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
      url "https://github.com/microsoft/tgrep/releases/download/v1.3.4/tgrep-v1.3.4-aarch64-apple-darwin.tar.gz"
      sha256 "405f71fe110b9cc373a602cd65aade77a7f77941238c95cbabda2dd8e4c33189"
    end
    on_intel do
      url "https://github.com/microsoft/tgrep/releases/download/v1.3.4/tgrep-v1.3.4-x86_64-apple-darwin.tar.gz"
      sha256 "19490041b12c372b15193f6022b4198dfad09100fddf85e21db9b039d6e76e8a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/microsoft/tgrep/releases/download/v1.3.4/tgrep-v1.3.4-aarch64-unknown-linux-musl.tar.gz"
      sha256 "5e6a5ff1c51d3b1ef8630263888a1ad92255548d6d6ee099a6eed87bf7185c6a"
    end
    on_intel do
      url "https://github.com/microsoft/tgrep/releases/download/v1.3.4/tgrep-v1.3.4-x86_64-unknown-linux-musl.tar.gz"
      sha256 "ff43165d8922ea9263660a9793b138efc8918e33bbf52ab473471437b4ac6823"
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
