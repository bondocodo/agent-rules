---
name: greenpt-true-up
description: True up GreenPT model costs in ~/.config/opencode/opencode.json and ~/Downloads/kilo.jsonc, and sync the GreenPT endpoint models in VS Code's ~/.config/Code/User/chatLanguageModels.json, against docs.greenpt.ai pricing, and flag new or removed models on GreenPT's recommended catalog. Use when the user mentions GreenPT pricing, cost sync, or model true-up.
---

# GreenPT cost true-up

1. New-model source: fetch https://docs.greenpt.ai/model-cards and use **only the Catalog section** (EU filter) — the cards with capability badges. The "Not recommended model ids" and "Deprecated model ids" sections are never sources: never flag, add, or mention ids from them as new. A model only counts as new/available when it appears in the Catalog.
2. Prices: fetch https://docs.greenpt.ai/pricing — the EU tables (between "EU endpoint" and "US endpoint") carry EUR prices (chat: Input / Cached input / Output per 1M; embedding/rerank: input-only). Skip the US tables and per-hour speech-to-text rows.
3. FX: fetch https://api.frankfurter.app/latest?from=EUR&to=USD, note its `date`. USD = EUR × rate, rounded to 5 decimals.
4. Update the `cost` of every configured model in both files:
   - `~/.config/opencode/opencode.json` → `providers.greenpt.models` (opencode V2 format: `input`, `output`, `cache.read`)
   - `~/Downloads/kilo.jsonc` → `providers["greenpt-2"].models` (JSONC — edit only the numbers, keep the file's formatting)
5. VS Code endpoint: `~/.config/Code/User/chatLanguageModels.json` → the custom endpoint with `"name": "GreenPT"` (`"vendor": "customendpoint"`). Plain JSON with no cost fields, so true up the models instead:
   - only touch the entries in that GreenPT endpoint's `models` array; never edit the `apiKey` secret reference or other endpoints
   - update `maxInputTokens` / `maxOutputTokens` from the model card's context / max-output
   - a new Catalog chat model → add an entry: `"id"` set to the model id, `"name"` set to "GreenPT <model id>", `"url"` stays `https://api.greenpt.ai/v1`, and `toolCalling` / `vision` / token limits from its card's badges and specs. Non-chat Catalog models (embedding, rerank, speech-to-text, `metis`) are never added here
   - a model removed from the Catalog → report it and ask before deleting or flagging the entry
6. A new chat model in the Catalog → add an entry modeled on the existing `kimi-k3.1-pro` / `minimax-m3` entries, using context/max-output and badges from its card, and accepted `reasoning_effort` values from https://docs.greenpt.ai/reasoning. Configure only what those pages state.
7. Catalog models that are not chat models (embedding, reranking, speech-to-text, or the decision model `metis` — called via /v1/systemone) → report only, never add as session models; green-embedding stays as `"type": "embedding"`.
8. A configured model that disappeared from the Catalog (recommended) → report it and suggest `"disabled": true`; ask before making that change.
9. Report a short table: model, EUR (in/cached/out), USD (in/cached/out), FX rate + date, and what changed (including VS Code model additions/limit updates). New or removed recommended models are the highlight. If and only if nothing changed, reply with a single line.
