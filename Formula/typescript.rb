class Typescript < Formula
  desc "Native TypeScript compiler and stdio language server"
  homepage "https://www.typescriptlang.org/"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/typescript-7.0.2"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "cf90e032aae5e7d3a41ca5413331d1e9c1bd0363969ec40b39aca61829ac5c06"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "177346d40f2b3c28f688617ec29155ecf17536ad8bacceb72c0c8e29254b6ddb"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "6fcddb505a4eb3eee499e80bc15181dad1a594a27d870bed6279e9b288126a41"
  end

  on_macos do
    depends_on macos: :monterey
    on_arm do
      url "https://github.com/microsoft/TypeScript/releases/download/v7.0.2/typescript-darwin-arm64.tgz"
      sha256 "902e2fe1cf0799198ef902c6b8c310a450fef629a6baba41d45641ef75c04ebd"
    end
    on_intel do
      url "https://github.com/microsoft/TypeScript/releases/download/v7.0.2/typescript-darwin-x64.tgz"
      sha256 "eba158cb54050f723d5ff781438f33de5640054440bb4f2bd170cfe9bc2eb551"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/microsoft/TypeScript/releases/download/v7.0.2/typescript-linux-arm64.tgz"
      sha256 "c83d931ac9dd7549cde6e71246aa9d6a9812843023df3e277fe3b5dcf41dd0ea"
    end
    on_intel do
      url "https://github.com/microsoft/TypeScript/releases/download/v7.0.2/typescript-linux-x64.tgz"
      sha256 "7ecad6f67377e831856367ab062ef394f21506a611405bf8ac0ff039348637d3"
    end
  end

  def install
    libexec.install "lib"
    chmod 0755, libexec/"lib/tsc"
    bin.install_symlink libexec/"lib/tsc"
    prefix.install "LICENSE", "NOTICE.txt"
  end

  def caveats
    <<~EOS
      Configure the editor to run #{opt_bin}/tsc --lsp --stdio.

      Upgrade with:
        brew upgrade artagon/aitools/typescript
    EOS
  end

  test do
    require "open3"

    assert_match version.to_s, shell_output("#{bin}/tsc --version")
    (testpath/"sample.ts").write "const title: string = 'notes';\n"
    system bin/"tsc", "sample.ts"
    assert_match "const title", (testpath/"sample.js").read

    project_uri = "file://#{testpath}"
    request = {
      jsonrpc: "2.0", id: 1, method: "initialize",
      params: {
        processId: nil, rootUri: project_uri,
        capabilities: { workspace: { didChangeWatchedFiles: { dynamicRegistration: true } } },
        workspaceFolders: [{ uri: project_uri, name: "fixture" }]
      }
    }.to_json
    Open3.popen3(bin/"tsc", "--lsp", "--stdio") do |input, output, _err, proc|
      input.write "Content-Length: #{request.bytesize}\r\n\r\n#{request}"
      input.flush
      response = loop do
        content_length = Integer(output.readline.split(": ").last)
        assert_empty output.readline.strip
        message = JSON.parse(output.read(content_length))
        break message if message["id"] == 1
      end
      assert response.dig("result", "capabilities"), response.inspect
    ensure
      Process.kill("TERM", proc.pid) if proc.alive?
    end
  end
end
