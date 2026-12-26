# Repository guidelines

## Scope and inspection

- Each top-level game directory is an independent project. Before modifying
  any game, read its nearest AGENTS.md. Game-specific instructions supplement
  these rules. Check the relevant README, project context, implementation,
  test commands, Git status and local changes before editing.
- Keep game code, dependencies, assets, tests, documentation and outputs in
  that game. Keep shared editor configuration and repository policies at the
  root. Scope any workflows to the affected game. Avoid cross-game dependencies
  and shared frameworks without a demonstrated need.
- Plan cross-module changes in writing, including dependencies and regression
  risks. Make the smallest complete change. Preserve existing functionality
  unless explicitly asked to change it. Report discrepancies between code and
  documentation.

## Data and verification

- Protect user edits, ignored files, databases, saved policies, checkpoints,
  experiments and credentials. Check destinations before moving files. Never
  delete research data or run destructive migrations without explicit permission.
- Use each project's documented working directory and installed tools. Run
  targeted checks proportionate to the change and review Git diffs, status and
  new files. Check paths and links for documentation changes. Avoid unrelated
  builds or long experiments. Report actual results and distinguish unverified
  behavior and pre-existing failures.

## Token and command efficiency

- Read only relevant files/sections; search for a symbol before opening big files.
- Batch related reads/checks in one call; limit output to the useful slice.
- Don't re-read unchanged files, rescan the repo, or narrate every step.
- No temp scripts/docs without a clear purpose. Minimum sufficient verification.
- Efficiency never excuses skipping a needed correctness check.

## Documentation and Git

- Update docs **only when explicitly requested**, in a separate change from code.
  Keep the root overview concise and detailed instructions in game directories.
- Conventional Commits: `type(scope): description` (imperative, lowercase);
  `feat`, `fix`, `docs`; breaking change = `!` before `:` or a
  `BREAKING CHANGE:` footer.
- Never revert/overwrite unrelated user changes; no destructive git commands.
  Do not commit, push, or rewrite history unless explicitly asked.
- Never commit secrets, generated builds, dependency directories, local data or experiment artifacts.

## Reporting completion

Keep the final reply short. Include only sections that apply:

- **Summary:** what changed.
- **Changes:** important files/modules touched.
- **Verification:** checks actually run and their real results (incl. pre-existing failures).
- **Manual testing:** steps for the owner, if applicable.
- **Limitations:** unverified behaviour, assumptions, known gaps.
