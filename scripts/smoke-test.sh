#!/bin/sh
# Smoke test: --help works as non-root; build + run the hello-world image inside the container.
set -eu
export MSYS_NO_PATHCONV=1  # Git Bash on Windows would otherwise rewrite /app/... paths

IMG="${IMG:-minidocker:smoke}"

[ "${SKIP_BUILD:-0}" = "1" ] || docker build -t "$IMG" .

docker run --rm "$IMG" --help | grep -q "Usage:" || { echo "FAIL: --help"; exit 1; }

uid="$(docker run --rm --entrypoint id "$IMG" -u)"
[ "$uid" != "0" ] || { echo "FAIL: default user is root"; exit 1; }

# Creating namespaces and chrooting needs root with two capabilities, so only this step uses them.
out="$(timeout 120 docker run --rm --user root --cap-add SYS_ADMIN --cap-add SYS_CHROOT --entrypoint sh "$IMG" -c \
  '/app/minidocker build images/hello-world/Dockerfile.minidocker hello-world && /app/minidocker images && /app/minidocker run hello-world')" \
  || { echo "FAIL: build/run session"; exit 1; }

printf '%s\n' "$out" | grep -q "Container PID: 1"           || { echo "FAIL: not PID 1 in the new namespace"; exit 1; }
printf '%s\n' "$out" | grep -q "Demonstration successful!"  || { echo "FAIL: container program did not finish"; exit 1; }

echo "PASS: smoke test (default uid=$uid)"
