#!/bin/sh
set -eu

tool=$1
shift

if [ ! -f node_modules/.package-lock.json ]; then
    # Serialize installs in this checkout when both frontend jobs run.
    lock_dir="$(git rev-parse --absolute-git-dir)/lefthook-web-npm.lock"
    while ! mkdir "$lock_dir" 2>/dev/null; do sleep 0.5; done
    trap 'rmdir "$lock_dir"' EXIT
    if [ ! -f node_modules/.package-lock.json ]; then
        npm ci --no-audit --no-fund
    fi
    rmdir "$lock_dir"
    trap - EXIT
fi

case "$tool:${LEFTHOOK_CHECK_ONLY:-}" in
    prettier:1) exec npx --no-install prettier --check --ignore-unknown -- "$@" ;;
    prettier:*) exec npx --no-install prettier --write --ignore-unknown -- "$@" ;;
    eslint:1) exec npx --no-install eslint -- "$@" ;;
    eslint:*) exec npx --no-install eslint --fix -- "$@" ;;
esac
