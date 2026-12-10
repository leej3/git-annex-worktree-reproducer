# DataLad and git-annex compatibility with Kenn

This experiment assesses whether DataLad datasets can use the Kenn worktree and session workflows while preserving annex content.
It complements the repository's compiled git-annex submodule discovery experiment.
The compatibility checks cover Git move and removal, kwt ownership and inventory, and the Forge and Ghosthub session-aware layers.

## Run the fixture

Use Pixi on macOS 14 or later on Apple Silicon.
The lockfile pins Python, Git, DataLad, and git-annex.
From the repository root, run:

~~~sh
pixi run --locked python experiments/kenn-lifecycle/reproduce.py
~~~

DataLad creates a private annex dataset and the runner generates a single synthetic payload.
It reads the payload through a real linked worktree, checks the specific failure from Git's move and remove commands, and verifies that the checkout and payload survived.
A second fixture registers a DataLad subdataset as a Git submodule, populates it in a linked worktree, and checks Git's independent submodule guard.

The fixtures use isolated Git identities and require no hub download.
The runner leaves the fixtures and a path-free JSON report under the requested output directory.
Use the ignored results directory in the command above to keep annex UUIDs and location logs local.

## Compare Git builds

The source builds need the Xcode Command Line Tools, Make, and network access to GitHub.
Run the build script outside the Pixi environment so it uses the macOS SDK headers and libraries.
It verifies the archive checksum and builds Git [v2.55.0](https://github.com/git/git/tree/e9019fcafe0040228b8631c30f97ae1adb61bcdc) with the same options for both variants.
The patched build applies two focused Git prototypes and their regression tests.

~~~sh
baseline=$(sh experiments/kenn-lifecycle/build-git.sh baseline results/local)
pixi run --locked python experiments/kenn-lifecycle/reproduce.py --git "$baseline"

patched=$(sh experiments/kenn-lifecycle/build-git.sh patched results/local)
pixi run --locked python experiments/kenn-lifecycle/reproduce.py --git "$patched" --patched

(
  cd "${patched%/bin-wrappers/git}/t"
  ./t2403-worktree-move.sh
  ./t2406-worktree-repair.sh
)
~~~

The patched run checks that the move preserves the .git symlink and payload, dirty removal refuses the operation, and clean removal preserves the shared payload and branch.
Both variants should refuse operations on an initialized submodule.
The [results](results/) record the tested versions and outcomes.

## Compare kwt source

With Go and its toolchain download enabled, run:

~~~sh
sh experiments/kenn-lifecycle/compare-kwt.sh results/local
~~~

The script downloads the exact kwt commit, verifies its archive checksum, and runs the added backlink test against unpatched code.
It requires the specific repository-mismatch failure.
It then applies the implementation patch and runs the whole kwt worktree package suite.
The two builds share the source's pinned Go dependencies.

## Kenn integration observations

| Component | Installed behavior | Prototype behavior |
| --- | --- | --- |
| Forge 0.11.0 at 0af191d6 | The API unregistered an annex worktree without deleting it. Disk removal returned HTTP 500 because the registration probe treated the symlink as a foreign Git directory. | The rebuilt API used patched kwt and patched Git. It refused a dirty checkout and removed a clean one. After a move, it retained the old path. Registering the new path created a second ID. |
| Ghosthub 0.12.0 helper at b124e172 | Inventory and removal rejected the worktree as belonging to a different repository. | The rebuilt helper used the existing registration fix and patched Git. It listed the worktree, refused a dirty checkout, and removed a clean one. |

The removal observations came from a loopback Forge instance and the Ghosthub helper CLI.
The Playwright case below covers the original Forge release with a live disposable tmux session.
Concurrent writers, cross-volume moves, and the Ghosthub GUI remain untested.

## Run the Forge browser check

Install Node.js and tmux.
From the repository root, install the pinned Playwright dependency and its Chromium build, then build the Git prototype:

~~~sh
npm ci
npx --no-install playwright install chromium
patched=$(sh experiments/kenn-lifecycle/build-git.sh patched results/local)
KENN_PATCHED_GIT="$patched" npx --no-install playwright test
~~~

The test downloads the Apple Silicon Forge 0.11.0 release, verifies its archive checksum and running commit, and starts it on loopback with a fresh database and isolated tmux socket.
It drives the actual New workspace picker after reload and uses same-origin API requests for the project-worktree records and their runtime sessions.
The session launches a marker and a sleep process.
It needs no agent, provider credentials, or external data.

The [browser observation](results/forge-browser-move.json) establishes that Forge kept the original ID at the old path and rejected runtime access there with HTTP 409.
The same tmux pane and process survived the move.
Re-registering the new path created a second ID with no sessions, and unregistering the stale record stopped the original pane.
The moved annexed payload kept its hash.
The test checks the pinned release behavior to preserve evidence while a fix is developed.

## Upstream candidates

- The [kwt registration patch](patches/kwt-v0.11.0-directory-symlink.prototype.patch) and [regression test](patches/kwt-v0.11.0-directory-symlink.regression-test.patch) target [kwt v0.11.0](https://github.com/kenn-io/kwt/tree/e07326dd14cbb5d4310b295bd1829a053868742c).
  They require the symlink to target the exact admin directory that links back to the checkout.
  The older Ghosthub helper accepted a backport of the prior local registration fix at 1a1160524060fb8619e283a738e78ce3f7f0be83.
- The [Git lifecycle patch](patches/git-worktree-symlink.prototype.patch) and [regression tests](patches/git-worktree-symlink.regression-tests.patch) preserve the symlink on move and require the matching registration on removal.
- The separate [ignored-file guard](patches/git-worktree-protect-ignored.prototype.patch) and [regression test](patches/git-worktree-protect-ignored.regression-test.patch) protect data that ordinary Git status hides.
  Keeping this behavior change separate lets Git maintainers review the symlink support on its own.
- Git repair still needs a recovery path for interruption after either link is rewritten.
  In a simulated interruption after the directory rename, repair refused the broken relative link.
  Moving the checkout back restored access while its original backlink was intact.
- Forge needs an in-place path update that preserves its worktree ID and session associations.
  The first fix should verify the checkout against the original Git administrative identity and update the existing worktree ID's path without stopping or moving the session.
  A regression should require one record, the same worktree and session IDs, and a runtime response at the new path after browser reload.
  Include a negative case with a second checkout on the same branch in a different repository, so branch name alone cannot authorize rebinding.

The [git-annex removal report](https://git-annex.branchable.com/bugs/git_worktree_remove_fails/) describes the baseline failure.

## Computational stack and provenance

Git tracks the runner, patches, and selected observations in this experiment directory.
The Pixi and npm lockfiles are at the repository root.
DataLad and git-annex track the generated payload within each ephemeral fixture.
The runner creates both the fixture and subdataset locally, so a fresh run can populate them without a remote.
The build and run commands above regenerate the comparison.
Git and kwt patch context retains upstream licensing.

This project uses the [STAMPED draft](https://github.com/leej3/stamped-agent-skills/blob/a723c24585799e121c3f5ba046b1f50901492719/stamped-skill-draft.md) as the project skill at `.agents/skills/stamped/SKILL.md`.
The project copy omits the draft preamble, starts with YAML front matter, and uses this repository's Markdown formatting.
The evidence covers the selected macOS stack.
Linux and Windows runs and automated Ghosthub GUI coverage remain open.
