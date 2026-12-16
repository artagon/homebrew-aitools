# `artagon-code-proof` Evaluation & Clean-Room Verification Suite

Offline-first routing/behavior evals (`evals.json`, `trigger-evals.json`) and
deterministic clean-room MIT + zero-write tests verifying `code-proof-doctor.sh`
never executes upstream `preflight.sh` across macOS `/bin/bash` 3.2 and Bash 5+.

## Run

```bash
/bin/bash tests/plugin-evals/artagon-code-proof/run-negative-controls.sh
/opt/homebrew/bin/bash tests/plugin-evals/artagon-code-proof/run-negative-controls.sh
```
