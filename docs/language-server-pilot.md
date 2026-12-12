# Language server navigation pilot

The [language server reference](../README.md#language-server-reference)
lists each launch command and the features behind the recommendations.
This pilot measured how long a client waited for the right definition in
a small project. It also checked whether the result stayed available.

## Results

Each row covers five fresh processes and 50 repeated requests on an
Apple M2 Pro running macOS 27.2.1. Times are medians in milliseconds.
The first two columns of times start at process launch. Repeat latency
includes only requests that returned the expected file and declaration line.

| Server | Version | Initialize | First correct definition | Repeat | Correct repeats |
| --- | --- | ---: | ---: | ---: | ---: |
| rust-analyzer | 2026-12-07 | 85 | 3,070 | 0.155 | 40/50 |
| Rust Glancer | 0.5.3 | 133 | 2,258 | 0.658 | 50/50 |
| ty | 1.4.0 | 119 | 167 | 0.189 | 50/50 |
| Pyrefly | 1.5.3 | 87 | 236 | 0.083 | 50/50 |
| gopls | 0.25.0 | 149 | 470 | 0.238 | 50/50 |
| rs-gopls | 0.1.1 | 80 | 816 | 0.101 | 50/50 |
| TypeScript | 7.0.2 | 110 | 148 | 0.121 | 50/50 |
| Eclipse JDT LS | 1.64.0 | 1,961 | 3,217 | 2.132 | 50/50 |
| java-index | 0.1.4 | 355 | 419 | 0.528 | 50/50 |

**Go and Python.** The official Go server and ty reached the first
definition sooner than their alternatives. The order reversed for repeat
latency. Small differences in submillisecond lookups can reflect the client
and machine load.

**Java and TypeScript.** Java-index returned a definition sooner than JDT LS.
Use JDT LS when build imports, diagnostics or refactoring matter. The
TypeScript 7 measurement covers the native stdio server only.

**Rust.** One rust-analyzer session returned the correct location early,
then missed all ten repeats. Its log also reported a worker error during
workspace reload. In a separate run, the client requested the
[rust-analyzer status extension](https://rust-analyzer.github.io/book/contributing/lsp-extensions.html)
and waited for `experimental/serverStatus` with `health: "ok"` and
`quiescent: true`. The first correct definition took 3,390 ms at the
median. All 50 repeats across five fresh sessions succeeded. Rust Glancer
needs [local TCP connections to its engine](https://github.com/rust-glancer/rust-glancer/blob/v0.5.3/crates/lsp/server/src/engine_process.rs#L56-L80).

## Method and limits

1. Create an isolated home, cache and project for each process. Allow
   loopback traffic and block external networking. Use Rust 1.100.1,
   Go 1.27.5, Python 3.13.18 and OpenJDK 27. Use a dedicated java-index
   process with `--no-daemon` and fresh JDT LS configuration and data paths.
2. Use a single source file defining a function or method named `sample`
   that returns 1. A second function or method calls it. Use a minimal
   Cargo package, Go module, Python project, TypeScript project or plain
   Java source tree. No third-party dependencies are needed.
3. Vary launch order across five rounds. Start the timer before launching
   the sandboxed process. Record the stdio LSP `initialize` response, send
   `initialized`, then open the file with `textDocument/didOpen`.
4. Send `textDocument/definition` at the call. Retry an empty result after
   50 ms until the expected source file and declaration line arrive. Record
   elapsed time. After one second, repeat the request ten times and check
   each response without retries.

The OS file cache stayed warm between runs. These fixtures do not measure
multi-module builds, project-wide reference accuracy, completion quality
or memory usage. Repeat the check on representative projects before
choosing a server solely for speed.
