<details>
<summary><strong>Subscription-only OAuth onboarding (`magpie`, `omp`, & `pi-agent-rust`)</strong></summary>

```sh
# 1. Authenticate flat-rate CLI subscriptions in local Magpie (127.0.0.1:3425):
magpie accounts add claude
magpie accounts add codex
magpie accounts add copilot
magpie accounts add gemini
magpie serve

# 2. Authenticate omp directly via OAuth or route through Magpie:
omp auth-broker login anthropic
omp auth-broker login openai-codex
magpie oh-my-pi group/sub-coder
```

</details>
