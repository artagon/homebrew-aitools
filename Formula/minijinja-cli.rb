class MinijinjaCli < Formula
  desc "Render Jinja2 templates directly from the command-line to stdout"
  homepage "https://github.com/mitsuhiko/minijinja"
  url "https://github.com/mitsuhiko/minijinja/archive/refs/tags/3.1.0.tar.gz"
  sha256 "6eddec4714167d07dd29a68c7d1489777e81f6cbc7f164710607b1e9a87837bc"
  license "Apache-2.0"
  revision 1
  head "https://github.com/mitsuhiko/minijinja.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/artagon/homebrew-aitools/releases/download/minijinja-cli-3.1.0_1"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "99e15f3d529e58ae9e71b11967fe8b6031e7c6ed0e2b66745dd39853c2c732af"
    sha256 cellar: :any,                 arm64_linux:  "eba21799727fcade55eea4816813ad0210e91e1c21a28232fcbcd44e0d254800"
    sha256 cellar: :any,                 x86_64_linux: "31408f4d58cd687235a81ba17d54d678e7ac294145d1a7a2b782e96ab0bde8cc"
  end

  depends_on "rust" => :build

  resource "artagon-plugins" do
    url "https://github.com/artagon/homebrew-aitools/archive/a5991662d1904fae839527a0f184222967280c71.tar.gz"
    sha256 "295342f5e14cdb13f3d7827f6a819d689622d902fe71213e4370d15d5609b9ca"
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    assets = buildpath/"assets"
    assets.mkpath
    ENV["ASSET_OUT_DIR"] = assets.to_s

    system "cargo", "install", *std_cargo_args(path: "minijinja-cli")
    man1.install assets/"man/minijinja-cli.1"
    generate_completions_from_executable(
      bin/"minijinja-cli",
      "--generate-completion",
      shells: [:bash, :zsh, :fish, :pwsh],
    )

    apm_dir = pkgshare/"apm/#{name}"
    (apm_dir/"skills").mkpath
    resource("artagon-plugins").stage do
      cp_r "plugins/artagon-minijinja/skills/minijinja-cli", apm_dir/"skills/minijinja-cli"
      (pkgshare/"plugins").mkpath
      cp_r "plugins/artagon-minijinja", pkgshare/"plugins/artagon-minijinja"
    end
    (apm_dir/"apm.yml").write <<~YAML
      name: minijinja-cli
      version: "#{version}"
      description: "Render Jinja2 templates and evaluate expressions from the command line with minijinja-cli."
      author: Artagon
      license: MIT
      dependencies:
        apm: []
        mcp: []
        lsp: []
      includes:
        - skills
    YAML
    pkgshare.install_symlink apm_dir/"skills" => "skills"
  end

  def caveats
    <<~EOS
      Homebrew core also provides a `minijinja-cli` formula. Use the tap-qualified
      name to install or upgrade this tap's build:
        brew install artagon/aitools/minijinja-cli
        brew upgrade artagon/aitools/minijinja-cli

      Companion agent skill, OpenAPM package, and passive multi-agent plugin
      are staged under:
        #{opt_pkgshare}/skills/minijinja-cli
        #{opt_pkgshare}/apm/#{name}
        #{opt_pkgshare}/plugins/artagon-minijinja
      Note: `plugins/artagon-minijinja` is the shared combined MiniJinja plugin
      staged by both `minijinja-cli` and `python-minijinja`; pass only one
      formula's path when running `apm install` directly on it.

      Installing or upgrading artagon/aitools/minijinja-cli never modifies any
      agent or user configuration file.
    EOS
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/"config").to_s

    assert_match "minijinja-cli #{version}", shell_output("#{bin}/minijinja-cli --version")

    (testpath/"base.json").write('{"project":{"name":"aitools"},"count":1}')
    (testpath/"override.toml").write("owner = \"artagon\"\n")
    (testpath/"hello.j2").write("{{ project.name }}/{{ owner }}/{{ label }}/{{ n + 1 }}")

    rendered = shell_output(
      "#{bin}/minijinja-cli hello.j2 base.json override.toml -D label=cli -D n:=2",
    )
    assert_equal "aitools/artagon/cli/3\n", rendered

    selected = shell_output(
      "#{bin}/minijinja-cli -t '{{ name }}' '' base.json --select project",
    )
    assert_equal "aitools\n", selected

    expr_json = JSON.parse(
      shell_output("#{bin}/minijinja-cli --expr 'project.name | upper' --expr-out json - base.json"),
    )
    assert_equal "AITOOLS", expr_json

    shell_output("#{bin}/minijinja-cli --strict -t '{{ missing }}' 2>&1", 1)

    (testpath/"part.j2").write("secret")
    (testpath/"main.j2").write('{% include "part.j2" %}')
    shell_output("#{bin}/minijinja-cli --no-include main.j2 2>&1", 1)

    assert_path_exists man1/"minijinja-cli.1"
    assert_path_exists pkgshare/"skills/minijinja-cli/SKILL.md"
    apm_yml = pkgshare/"apm/#{name}/apm.yml"
    assert_path_exists apm_yml
    assert_match "license: MIT", apm_yml.read
    refute_match(/^targets:/, apm_yml.read)
    refute_path_exists pkgshare/"apm/#{name}/apm.lock.yaml"
    assert_path_exists pkgshare/"apm/#{name}/skills/minijinja-cli/SKILL.md"
    refute_predicate pkgshare/"apm/#{name}/skills", :symlink?
    refute_predicate pkgshare/"apm/#{name}/skills/minijinja-cli", :symlink?
    assert_empty (pkgshare/"apm/#{name}").glob("**/*", File::FNM_DOTMATCH).select(&:symlink?)
    refute_path_exists pkgshare/"apm/#{name}/skills/minijinja-python"
    refute_path_exists pkgshare/"apm/#{name}/skills/minijinja-rust"
    assert_path_exists pkgshare/"plugins/artagon-minijinja/.claude-plugin/plugin.json"
    refute_path_exists testpath/".claude"
    refute_path_exists testpath/".codex"
    refute_path_exists testpath/".gemini"
    refute_path_exists testpath/".agents"
  end
end
