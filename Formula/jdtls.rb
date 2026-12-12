class Jdtls < Formula
  include Language::Python::Shebang

  desc "Eclipse Java language server for Maven and Gradle workspaces"
  homepage "https://github.com/eclipse-jdtls/eclipse.jdt.ls"
  url "https://download.eclipse.org/jdtls/milestones/1.64.0/jdt-language-server-1.64.0-202612071418.tar.gz"
  version "1.64.0"
  sha256 "3621cbc4649c676873676bfde8bcf07bf3ed08da19e04bd98ab8aff5debdf6fd"
  license "EPL-2.0"

  livecheck do
    url "https://download.eclipse.org/jdtls/milestones/"
    regex(%r{href=.*?/v?(\d+(?:\.\d+)+)/?["' >]}i)
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/jdtls-1.64.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "bdb53b00f0661d1b13aa206b22ec648bdcd001d96f080f2642b258aae806b573"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "4cf63c48924054b3bb1a5b2fec0fb85580364a76a246248fd654d9ebcca76a04"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "1a2fe75fc2d2449df30ebd024ec47aba84416f81627a42b931e7a4fa25419142"
  end

  depends_on "openjdk"

  uses_from_macos "python"

  deny_network_access!

  def install
    libexec.install buildpath.glob("*") - buildpath.glob("config*win*")
    rewrite_shebang detected_python_shebang(use_python_from_path: true), libexec/"bin/jdtls"
    java = Language::Java.java_home("25+")
    (bin/"jdtls").write_env_script libexec/"bin/jdtls", JAVA_HOME: "${JDTLS_JAVA_HOME:-#{java}}"
  end

  def caveats
    <<~EOS
      Run #{opt_bin}/jdtls for stdio LSP. The server JVM requires JDK 25+.
      To select another server JVM, set JDTLS_JAVA_HOME.
      Pass a separate -data directory per worktree.

      Upgrade with:
        brew upgrade artagon/aitools/jdtls
    EOS
  end

  test do
    require "open3"

    ENV["JAVA_HOME"] = (testpath/"project-jdk").to_s
    ENV.delete("JDTLS_JAVA_HOME")
    message = { jsonrpc: "2.0", id: 1, method: "initialize",
                params: { rootUri: nil, capabilities: {} } }.to_json
    args = ["-configuration", testpath/"config", "-data", testpath/"data"]
    Open3.popen3(bin/"jdtls", *args) do |input, output, _err, proc|
      input.write "Content-Length: #{message.bytesize}\r\n\r\n#{message}"
      input.flush
      assert_match(/^Content-Length: \d+/i, output.readline)
    ensure
      Process.kill("TERM", proc.pid) if proc.alive?
    end
  end
end
