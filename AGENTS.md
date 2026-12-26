# Repository guidelines

- Keep command usage low to reduce token use. Batch related checks, limit output to relevant details, and run verification appropriate to the change. Avoid repeating checks without a reason.
- Update documentation only when explicitly requested. Handle documentation updates separately from code changes.
- Keep documentation concise. Preserve essential details and omit filler, repetition, and tangents.
- Follow Conventional Commits. Use `type(scope): description` with an optional scope and a short, imperative description. Use `feat` for features, `fix` for bug fixes, and `docs` for documentation-only changes. Mark breaking changes with `!` before the colon or a `BREAKING CHANGE:` footer.
