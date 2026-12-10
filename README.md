# DataLad and git-annex compatibility with Kenn

This repository investigates how DataLad datasets backed by git-annex can use the same worktree and session workflows as ordinary Git projects in kwt, Forge, and Ghosthub.
The goal is to preserve annex content, let Git safely manage linked checkouts, and keep live sessions associated with their worktree when its path changes.

## What we know

| Layer | What happens | Fix or boundary |
| --- | --- | --- |
| git-annex submodule discovery | The original report showed that git-annex could resolve the wrong directory inside a submodule in a linked worktree. | **Fixed upstream in git-annex 10.20261113.** The [original experiment](docs/submodule-experiment.md) preserves the reproducer and compiled comparison. |
| kwt project inventory | The tested version rejects the directory symlink git-annex uses for a linked checkout's .git entry. | The tested [kwt patch](experiments/kenn-lifecycle/patches/kwt-v0.11.0-directory-symlink.prototype.patch) accepts the link only when it matches the worktree's registered admin directory and backlink. |
| Ghosthub sidebar | Ghosthub 0.15.0 shows the registered annex project but omits the linked checkout. The ordinary project remains usable for inventory. | The [native app comparison](experiments/kenn-lifecycle/README.md#check-ghosthub-on-macos) restored the worktree row and its actions by changing only the helper's registration logic. |
| Git worktree move and removal | Git recognizes the checkout but refuses to move or remove it with the directory symlink in place. | The tested [Git prototype](experiments/kenn-lifecycle/patches/git-worktree-symlink.prototype.patch) validates the link and preserves it on move. A [separate patch](experiments/kenn-lifecycle/patches/git-worktree-protect-ignored.prototype.patch) protects ignored files during removal. Recovery after an interrupted move remains open. |
| Forge session association | After a move, Forge keeps the old path and rejects runtime access there. Registering the new path creates an empty record. Removing the old record stops its still-running pane. | A path update must verify the checkout's identity and preserve its original worktree ID. The [browser test](experiments/kenn-lifecycle/forge-move.spec.mjs) records the behavior against the pinned release. |
| Populated submodules | Git refuses to move or remove a worktree containing an initialized submodule. | Both Git variants preserved this safeguard in the DataLad subdataset control. |

## Choose an experiment

- [Kenn worktree and session lifecycle](experiments/kenn-lifecycle/README.md) covers synthetic DataLad fixtures, the pinned Git and kwt comparisons, the Forge browser test, and the Ghosthub observations.
  Follow its commands from the repository root.
  Generated fixtures, builds, logs, and browser reports go under ignored `results/local/`.
- [Original git-annex submodule discovery](docs/submodule-experiment.md) covers the historical failure, its source trace, and the Docker-based compiled comparison.
  Its build inputs, checked-in observations, and [STAMPED evidence map](docs/stamped.md) remain available.

The [patches and regression tests](experiments/kenn-lifecycle/README.md#upstream-candidates) are organized by the component that owns the behavior, so each can be reviewed independently.
The [project STAMPED skill](.agents/skills/stamped/SKILL.md) documents how to capture reproducible evidence.
