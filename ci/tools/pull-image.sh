#!/bin/bash
set -euo pipefail
image=$1
attempt=0
for delay in 0 15 30 60; do
	if (( delay > 0 )); then
		echo "Retrying image pull in $delay seconds: $image" >&2
		sleep "$delay"
	fi
	attempt=$((attempt + 1))
	echo "Pull image (attempt $attempt/4): $image"
	if docker pull "$image"; then
		exit 0
	fi
done
echo "Image pull failed after 4 attempts: $image" >&2
exit 1
