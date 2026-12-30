# Third-party extensions

This repository does not contain third-party code. `extensions/upstream.tsv` names upstream repositories, a tag and a commit; `agent-rules ext enable` downloads only the named skill folder onto the local machine. Licenses below were read from each repository at the pinned commit.

| Extension | Upstream | License at pinned commit | Commercial use |
|---|---|---|---|
| ponytail | github.com/DietrichGebert/ponytail @ v5.3.3 | MIT (`LICENSE`, Copyright (c) 2026 DietrichGebert) | Allowed |
| caveman | github.com/JuliusBrussee/caveman @ v5.1.0 | Apache-2.0 (`LICENSE`, `LICENSING.md`, `NOTICE`, Copyright 2026 Julius Brussee) | Allowed |
| hallmark | github.com/Nutlope/hallmark @ 04977e15f3df | MIT (`LICENSE`, Copyright (c) 2026 Hallmark contributors) | Allowed |

## If you ever commit copies instead of references
- **ponytail (MIT):** keep the copyright line and permission notice with the copied files.
- **caveman (Apache-2.0):** include the `LICENSE` and `NOTICE` texts, and mark any file you change.
- **hallmark (MIT):** keep the copyright line and permission notice with the copied files.

## Trademarks
- "Caveman" is a trademark of Julius Brussee (`TRADEMARKS.md` upstream). Referring to it by name ("works with Caveman") is allowed. Naming your own product or fork Caveman, or implying endorsement, needs written permission.
- Caveman Cloud (a hosted commercial service) is separate from the repository and is not used by this framework.
