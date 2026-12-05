---
name: greenpt-true-up
description: True up GreenPT model costs and limits in the user's harness configs (Kilo's kilo.jsonc first; VS Code's chatLanguageModels.json if present; any other harness config the user names) against docs.greenpt.ai pricing, and flag new or removed models on GreenPT's recommended catalog. Use when the user mentions GreenPT pricing, cost sync, or model true-up.
---

# GreenPT cost true-up

## Targets
Edit only the files below that exist, and only their GreenPT sections. Never touch API keys, secret references, or other providers.
- **Kilo:** the global `kilo.jsonc` (default `~/.config/kilo/kilo.jsonc`; `kilo debug paths` shows the config dir). The section is `provider["greenpt-2"].models`, and each model's `cost` has `input`, `output`, `cache_read` in USD per 1M tokens. It is JSONC: edit only the numbers and keep the formatting.
- **VS Code (only if the file exists):** `~/.config/Code/User/chatLanguageModels.json` (on Windows `%APPDATA%\Code\User\`; on macOS `~/Library/Application Support/Code/User/`), the custom endpoint with `"name": "GreenPT"`, `"vendor": "customendpoint"`.
- **Any other harness config the user names:** find its GreenPT provider section and map the same fields. If the format is unclear, show the user the section before editing it.

## Steps
1. **New-model source:** fetch https://docs.greenpt.ai/model-cards and use **only the Catalog section** (EU filter), the cards with capability badges. The "Not recommended model ids" and "Deprecated model ids" sections are never sources: never flag, add or mention ids from them as new. A model counts as new or available only when it appears in the Catalog.
2. **Prices:** fetch https://docs.greenpt.ai/pricing. The EU tables (between "EU endpoint" and "US endpoint") carry EUR prices (chat: Input, Cached input and Output per 1M; embedding and rerank: input only). Skip the US tables and the per-hour speech-to-text rows.
3. **FX:** fetch https://api.frankfurter.app/latest?from=EUR&to=USD and note its `date`. USD = EUR × rate, rounded to 5 decimals.
4. **Kilo costs:** update the `cost` of every configured GreenPT model.
5. **VS Code endpoint (if present):** the file is plain JSON with no cost fields, so true up the models instead:
   - Touch only the entries in that endpoint's `models` array, never its `apiKey` reference or any other endpoint.
   - Update `maxInputTokens` / `maxOutputTokens` from the model card's context and max-output values.
   - For a new Catalog chat model, add an entry: `"id"` = the model id, `"name"` = "GreenPT <model id>", `"url"` stays `https://api.greenpt.ai/v1`, and `toolCalling`, `vision` and the token limits come from its card's badges and specs. Non-chat Catalog models (embedding, rerank, speech-to-text, `metis`) are never added here.
6. **New chat model in the Catalog (Kilo):** add an entry modeled on the existing `kimi-k3.1-pro` / `minimax-m3` entries, with `limit` (context, output), `modalities`, `reasoning` and `tool_call` taken from its card, and `cost` from step 2. Configure only what GreenPT's pages state and what the existing entries already use.
7. **Non-chat Catalog models** (embedding, reranking, speech-to-text, or the decision model `metis`, called via /v1/systemone): report them only, never add them as chat models. Leave the existing `green-embedding` entry as it is, apart from its `cost`.
8. **A configured model that has disappeared from the Catalog:** report it and suggest removing or disabling it, using whatever the harness's config supports. Ask before making that change.
9. **Report** a short table: model, EUR (in/cached/out), USD (in/cached/out), FX rate and date, and what changed in each file (including VS Code model additions and limit updates). New or removed recommended models are the highlight. If, and only if, nothing changed, reply with a single line.
