#!/bin/bash
set -euo pipefail
mkdir -p results
git init -q linux
if ! git -C linux fetch --depth=1 "$UPSTREAM" "$SHA"; then
	git -C linux fetch --depth=1 https://github.com/kernelorg-mirror/linux_kernel_git_uml_linux "$SHA"
fi
git -C linux checkout -q --detach FETCH_HEAD
test "$(git -C linux rev-parse HEAD)" = "$SHA"
