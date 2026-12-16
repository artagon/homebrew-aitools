# Dafny CLI, `dfyconfig.toml`, and Compilation Backends

## 1. CLI Subcommands & Exit Codes

| Command | Role | Useful Flags |
| :--- | :--- | :--- |
| `dafny resolve` | Parse, name, and type check without SMT | `--find-project` |
| `dafny verify` | Boogie + Z3 verification | `--verification-time-limit <s>`, `--resource-limit <N>`, `--cores <N>`, `--isolate-assertions`, `--filter-symbol <sym>`, `--solver-path <path>`, `--error-limit <N>` |
| `dafny audit` | Soundness audit for trust assumptions (skips verification!) | `--report-format`, `--compare-report` |
| `dafny build` | Verify, translate, and compile executable/library | `-t cs\|java\|js\|go\|py\|rs\|cpp\|lib`, `-o <out>`, `--standard-libraries`, `--library <doo>` |
| `dafny run` | Verify, build, and execute | `--input <file>`, `-- <program args>` |
| `dafny translate <lang>` | Emit target source without compiling | `cs`, `java`, `js`, `go`, `py`, `rs`, `cpp` |
| `dafny format` | Re-indent `.dfy` files | `--check`, `--print`, `--stdin` |
| `dafny measure-complexity` | Random-seed mutation brittleness probe | `--mutations <N>`, `--random-seed <N>`, `--log-format csv` |
| `dafny find-dead-code` | Flag unreachable basic blocks | Useful for detecting vacuous branches |

Exit codes (`Dafny UserGuide`):
- `0`: success
- `1`: CLI usage or internal error
- `2`: parse, resolution, or type error
- `3`: compilation error
- `4`: verification error

## 2. `dfyconfig.toml` Structure

```toml
includes = ["src/**/*.dfy"]
excludes = ["build/**"]

[options]
enforce-determinism = true
verification-time-limit = 30
```

CLI flags override `dfyconfig.toml`; in `dafny server`, `dfyconfig.toml`
overrides server startup flags. Avoid legacy `/compile:` syntax when using
`dfyconfig.toml`.

## 3. Target Backend Maturity

| Target | Status | Required Toolchain | Known Constraints |
| :--- | :--- | :--- | :--- |
| `cs` | Stable (default) | `.NET 10` (or `.NET 8` on 4.11.0) | Fullest language feature support |
| `java` | Stable | JDK >= 8 (`javac`, `jar`, `java`) | Missing iterators and method synthesis |
| `js` | Stable | Node >= 16 + `bignumber.js` | Large stdout hang fixed on `.NET 10` master |
| `go` | Stable | Go >= 1.18 + `goimports` | Supports modules and legacy `GOPATH` |
| `py` | Stable | Python >= 3.7 | Stable in `PythonBackend.cs` |
| `rs` | Internal/Active | `cargo` + `rustc` | Missing `real` and codatatypes |
| `cpp` | Legacy | `g++ -std=c++17` | No `BigInteger`, traits, coinductive types, or stdlibs |
