# scripts/ — release and checks

`coverage.py` (the coverage tables and the 85% floor), `check_docs.py` (every name the docs quote is still in the code), `build_release.sh` and `release_tool.py` (a build to TestFlight and the site), `site_handoff.sh`, `release.env.example`.

1. **Never run `build_release.sh` and never upload to TestFlight without the owner's go-ahead.**
2. **Never read, print, edit or stage `release.local.env`**: it holds the owner's keys. `release.env.example` is the template.
3. **`coverage.py` is the check that a file either draws or decides**: run it on every change's result bundle; a logic file under 85% fails. An allowance (`ALLOWED_UNDER`) needs a reason and a line in `docs/todos.md`.
4. **A script says why at its top** and is documented where it is used.

Detail: [`docs/process/releases.md`](../docs/process/releases.md), [`docs/process/testing.md`](../docs/process/testing.md).
