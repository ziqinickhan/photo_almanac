# Project Rules

- Never mention AI or automated authorship in commits, tags, or release notes.
- Commit cohesive, verified changes; fold trivial follow-ups into the related commit.
- Use concise Conventional Commit messages. Use `release: vX.Y.Z` only for releases.
- Review the diff before committing. Do not include secrets, build output, or user-specific Xcode files.
- Push only at a completed milestone or when requested. Never force-push without permission.
- Keep `main` stable; use focused `codex/` branches for substantial work.
- Update `CHANGELOG.md` for meaningful changes. Bump the app version and matching Git tag only for a release.
- Preserve unrelated user changes and existing commits.
