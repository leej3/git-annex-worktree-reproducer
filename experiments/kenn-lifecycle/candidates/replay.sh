#!/bin/sh
set -eu

root=$(pwd -P)
here="$root/experiments/kenn-lifecycle/candidates"
if [ ! -f "$here/replay.sh" ]; then
    echo "Run from the research repository root." >&2
    exit 2
fi
case "${1:-}" in
    git|kwt|forge|forge-annex|ghosthub) target=$1 ;;
    *) echo "Usage: sh replay.sh git|kwt|forge|forge-annex|ghosthub" >&2; exit 2 ;;
esac
if [ "$(uname -s)" = Darwin ] && [ -n "${DEVELOPER_DIR:-}" ]; then
    SDKROOT=$(/usr/bin/xcrun --sdk macosx --show-sdk-path)
    export SDKROOT
fi
mkdir -p results/local
run=$(mktemp -d "$root/results/local/candidate.XXXXXX")
printf 'Replay directory: %s\n' "$run"

source_at() {
    name=$1
    remote=$2
    commit=$3
    git init -q "$run/$name"
    git -C "$run/$name" fetch --depth=1 "$remote" "$commit"
    git -C "$run/$name" checkout -q --detach FETCH_HEAD
    test "$(git -C "$run/$name" rev-parse HEAD)" = "$commit"
}

prepare_kwt() {
    source_at kwt https://github.com/kenn-io/kwt.git fb10b1556ccdfbba8da4e51b71eabab1a734fd20
    git -C "$run/kwt" apply "$here/kwt.patch"
}

prepare_git() {
    source_at git https://github.com/git/git.git 03b41523c576f26ad34085378717a0c1b287470f
    for patch in "$here/git/"*.patch; do
        git -C "$run/git" apply "$patch"
    done
    make -C "$run/git" -j "${JOBS:-4}" all NO_RUST=YesPlease NO_GETTEXT=YesPlease
}

annex_executable() {
    (cd "$root" && pixi run --locked sh -c 'command -v git-annex')
}

case "$target" in
    git)
        prepare_git
        cd "$run/git/t"
        ./t2403-worktree-move.sh
        ./t2405-worktree-submodule.sh
        ./t2406-worktree-repair.sh
        ;;
    kwt)
        prepare_kwt
        cd "$run/kwt"
        (cd tools/testbootstrap && go test ./...)
        go test ./worktree ./internal/git ./internal/lifecycle
        ;;
    forge|forge-annex)
        source_at forge https://github.com/kenn-io/forge.git 81d62533e831950e0f2fd824a74daf3811eb9e5e
        cd "$run/forge"
        git apply "$here/forge.patch"
        if [ "$target" = forge ]; then
            go test -count=1 -run '^TestRegisterMovedProjectWorktreeKeepsSessions$' ./internal/server/workspaceapi
            go test ./internal/db/projecttest
        else
            annex=$(annex_executable)
            prepare_git
            prepare_kwt
            git apply "$here/forge-annex-fixture.patch"
            cp go.mod replay.mod
            cp go.sum replay.sum
            go mod edit -modfile=replay.mod -replace="go.kenn.io/kwt=$run/kwt"
            PATH="$run/git/bin-wrappers:${annex%/*}:$PATH" \
                go test -mod=mod -modfile=replay.mod -count=1 \
                -run '^TestRegisterMovedProjectWorktreeKeepsSessions$' ./internal/server/workspaceapi
        fi
        ;;
    ghosthub)
        : "${DEVELOPER_DIR:?Set DEVELOPER_DIR to Xcode 26.0.1 Contents/Developer}"
        : "${LIBGHOSTTY_ZIG:?Set LIBGHOSTTY_ZIG to the Zig 0.17.0 executable}"
        annex=$(annex_executable)
        prepare_kwt
        (cd "$run/kwt" && go build -o "$run/kwt-candidate" ./cmd/kwt)
        source_at ghosthub https://github.com/kenn-io/ghosthub.git 606097a9b45e4db08d1081239c0cb90ff17a1022
        cd "$run/ghosthub"
        git apply "$here/ghosthub.patch"
        GHOSTHUB_TEST_GIT_ANNEX="$annex" make test-kwt-contract \
            KWT_BINARY_PATH="$run/kwt-candidate" LIBGHOSTTY_ZIG="$LIBGHOSTTY_ZIG"
        ;;
esac
