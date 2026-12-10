# STAMPED evidence map

This is an implementation-oriented self-assessment, not a human-reviewed certification.
It uses STAMPED principles version 0.2.0 from the [principles schema repository](https://github.com/stamped-principles/stamped-principles-schema/tree/2c7c3a7442b2f63649ff70a1893db7557ac19461).
The reference JSON and immutable lock are included in `references/`.

| Principle | Application and evidence |
| --- | --- |
| Self-contained (S.1) | One repository contains the upstream source archive, patch, fixtures, environment definition, executable procedure, and selected results. External image and package components are reachable through pinned public references. |
| Tracked (T.1–T.5) | Git tracks the research object. SHA-256 manifests identify source, patch, and procedures. Results record actual installed packages, binary hashes, image identity, and commands encoded by the runner. Git history records authored changes and agent provenance. |
| Actionable (A.1–A.2) | `python3 scripts/run-experiment.py` compiles and compares both variants. Defined expected outcomes distinguish target reproduction, successful correction, and unrelated setup failures. |
| Modular (M.1–M.2, M.4) | Source, patch, tests, documentation, references, and results are separate components. Private host execution logs remain outside the repository; selected public evidence contains no credential or host-environment dump. |
| Portable (P.1–P.3) | A digest-pinned Debian base and timestamped package snapshot specify the build environment. Both binaries share compiler, dependencies, and flags. Python's standard library orchestrates an explicitly selected Linux amd64 container platform. |
| Ephemeral (E.1) | Fixtures use temporary directories, test containers use `--rm`, and the compilation occurs inside container build stages. Durable evidence is recorded separately from disposable execution state. |
| Distributable (D.1–D.2) | Source and procedures are available in the public repository. Upstream licenses and STAMPED attribution are preserved. Image digest and package snapshot support reconstruction without a moving package solve. |

## Completed observation

[The recorded comparison](../results/compiled-comparison.json) ties the successful run to its Git commit, source and procedure hashes, installed packages, and distinct binary hashes.
The original reproducer fails on baseline and succeeds with the patch.
All 17 regression observations match their expected outcomes; four upstream path properties and six mandatory initialization/add checks pass.
The [attempt history](build-attempts.md) preserves failed setup and harness attempts without treating them as patch validation.

## Limits

The experiment verifies behavioral reproduction, not byte-identical rebuilds.
Compiler timestamps, paths, and binary layout can affect binary hashes.
Only the recorded platform and selected regression/property tests are claimed.
Building requires external registry and Debian snapshot availability and sufficient disk.
The exploratory standalone image uses a moving download and is retained only as historical procedure; it is not the pinned comparison environment.

No raw host execution logs, private conversation, or unreviewed upstream comments are published.
Workshop evidence remains separately classified.
This research object contains a proposed patch and executable evidence, not an upstream release.

The source build disables optional assistant, D-Bus, libmagic, Botan, BLAKE3, XXH3, OsPath, and TAP support.
The snapshot supplies file-io 0.1.5, below the source's OsPath requirement of 0.2.0, and lacks tasty-tap.
Both variants use the same fallback filename API and build flags.
The non-OsPath path therefore is the compiled regression scope; the earlier standalone reproduction used upstream's own build configuration.

## Kenn lifecycle and candidate audit

The [Kenn lifecycle experiment](../experiments/kenn-lifecycle/README.md) and [upstream candidates](../experiments/kenn-lifecycle/candidates/README.md) extend the research object.

| Principle | Verdict and evidence |
| --- | --- |
| Self-contained and tracked | Pass for source, fixtures, and candidate inputs. The [replay script](../experiments/kenn-lifecycle/candidates/replay.sh) fetches pinned public revisions and applies tracked patches. Pixi and Playwright versions are locked. Apple provides the documented Xcode and Metal prerequisites. |
| Actionable | Pass for the native candidate tests and Forge release browser test. The Ghosthub release sidebar comparison is documented as a manual check. The review guide identifies behavior that still needs end-to-end validation. |
| Modular | Pass. Candidate regressions use the targeted upstream test suites. The DataLad fixture and release comparisons remain in the research repository. |
| Portable | Partial. Replay is documented for Apple Silicon macOS. Ghosthub uses Xcode 26.0.1. Cross-platform behavior has no recorded validation. |
| Ephemeral | Pass for the replay. Generated source and builds go under ignored `results/local/`. The suites use disposable repositories, annex fixtures, and tmux state. |
| Distributable | Pass for tracked source inputs and patches. Exact public revisions and the vendor toolchain are documented. Raw workstation logs and annex metadata stay local. |
