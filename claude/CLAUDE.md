# Git conventions

- Use Conventional Commits (https://www.conventionalcommits.org) for commit messages: `type(scope): summary`, lowercase imperative summary, optional bullet-point body.
  - Types: `feat`, `fix`, `chore`, `docs`, `refactor`, `perf`, `test`, `build`, `ci`, `style`, `revert`. Mark breaking changes with `!` (e.g. `feat(api)!: ...`).
- Pull request titles follow the same format, since PRs are squash-merged and the title becomes the commit message.
- Branch names use the type as a prefix: `type/short-description` (e.g. `chore/upgrade-deps`, `fix/footer-year`).
- Before pushing a branch or opening a PR, fetch and bring the branch up to date with `origin/main` (in a Claude Desktop worktree, use the `sync_with_base_branch` tool), resolve any conflicts, and re-run checks. Do this again before any follow-up push if `main` has moved. Never open a PR that conflicts with `main`.
- Never add Claude attribution (Co-Authored-By trailers, "Generated with Claude Code") to commits or PRs.
