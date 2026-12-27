#!/usr/bin/env bash
set -euo pipefail

ref=refs/heads/gh-pages
case $1 in
    restore)
        mkdir pages
        refs=$(git ls-remote --heads origin "$ref")
        if [[ -n $refs ]]; then
            git fetch --no-tags origin "$ref"
            git rev-parse FETCH_HEAD > previous
            git archive FETCH_HEAD | tar -x -C pages
        else
            : > previous
        fi
        ;;
    save)
        # One parentless snapshot keeps all old binaries out of the branch history.
        git add -f pages
        tree=$(git write-tree --prefix=pages/)
        previous=$(cat previous)
        if [[ -n $previous && $(git rev-parse "$previous^{tree}") == "$tree" ]]; then exit 0; fi
        commit=$(git -c user.name='github-actions[bot]' \
            -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
            commit-tree "$tree" -m "APT: publish $TAG")
        git push --force-with-lease="$ref:$previous" origin "$commit:$ref"
        ;;
    *) exit 1 ;;
esac
