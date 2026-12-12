#!/bin/bash
# The MMU kernel and selftest sources are produced by build.sh.
set -euo pipefail
guest=$(cd "$(dirname "$0")/../tests" && pwd)
image=debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0
bash "$(dirname "$0")/pull-image.sh" "$image"
cid=$(docker create --pull=never "$image" /bin/sh)
trap 'docker rm "$cid" >/dev/null' EXIT
mkdir -p debian-root/{bin,lib64,lib/x86_64-linux-gnu,etc,dev,proc,tests,tmp} debian-image/build
docker cp -L "$cid:/bin/dash" debian-root/bin/sh
docker cp -L "$cid:/lib64/ld-linux-x86-64.so.2" debian-root/lib64/
docker cp -L "$cid:/lib/x86_64-linux-gnu/libc.so.6" debian-root/lib/x86_64-linux-gnu/
docker cp -L "$cid:/etc/os-release" debian-root/etc/os-release
install -m755 /bin/busybox debian-root/bin/busybox
install -m755 "$guest/guest-init" debian-root/init
install -m755 "$guest"/*.sh debian-root/tests/
tests=tools/testing/selftests/vDSO
gcc -O2 "$guest/smoke.c" -o debian-root/smoke
gcc -O2 -I"$tests" "$guest/vdso-clock.c" "$tests/parse_vdso.c" -o debian-root/vdso-clock
cp root/vdso-test debian-root/
bash "$(dirname "$0")/build-selftests.sh" debian-root gcc
truncate -s 32M debian-image/root.ext4
mkfs.ext4 -q -F -d debian-root debian-image/root.ext4
ln build/linux debian-image/build/linux
cp release debian-image/
