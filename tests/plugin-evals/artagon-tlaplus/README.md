# `artagon-tlaplus` Evaluation & Negative-Control Suite

Offline-first routing/behavior evals (`evals.json`, `trigger-evals.json`) and
deterministic `.tla`/`.cfg` fixtures verifying `tla-doctor.sh` and
`tla-flip-check.sh` across macOS `/bin/bash` 3.2 and Bash 5+.

## Run

```bash
/bin/bash tests/plugin-evals/artagon-tlaplus/run-negative-controls.sh
/opt/homebrew/bin/bash tests/plugin-evals/artagon-tlaplus/run-negative-controls.sh
```

Pass `--live` to additionally exercise `tla-flip-check.sh` against a
host-installed `tlc` binary when present on `PATH`.
