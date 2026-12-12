#!/bin/bash
# Use the submitted kernel's tests, including any changes made by the series.
set -euo pipefail
root=$1
compiler=$2
tests=$PWD/linux/tools/testing/selftests
mkdir -p "$root/kselftests"
for name in mmap mremap; do
	source="$tests/nommu/nommu_${name}_test.c"
	if [[ ! -f $source || ! -f $tests/nommu/nommu.h ]]; then
		echo "Kernel tree has no nommu_${name}_test source" > "$root/kselftests/$name.skip"
		continue
	fi
	"$compiler" -O2 -fPIE -pie -I"$tests" "$source" -o "$root/kselftests/$name"
done
