# Testing and screenshots

- While working, run the narrowest tests that cover the change (one file, test name or module), and only when needed to verify it.
- Do not run the full suite routinely: CI runs it on every pull request.
- Run the full suite locally before opening a PR only for major changes (schema or migrations, shared infrastructure, auth or security, large refactors), and say why.
- Report results as they are, with the command used, including failures and skips.
- Retake affected screenshots once before the PR, not after every edit, unless the project's notes say otherwise.
