#!/bin/bash
# Exercise missing, malformed and partial results so failures cannot become PASS.
set -euo pipefail
parser=$(dirname "$0")/collect-selftests.awk
valid='UML-KSELFTEST mmap PASS 6 0 0
UML-KSELFTEST mremap PASS 5 0 2'
out=$(printf '%s\n' "$valid" | awk -f "$parser")
[[ $out == $'mmap\tPASS\t6\t0\t0\nmremap\tPASS\t5\t0\t2' ]]
out=$(printf '%s\n' 'UML-KSELFTEST mmap SKIP 0 0 1' 'UML-KSELFTEST mremap SKIP 0 0 7' | awk -f "$parser")
[[ $out == $'mmap\tSKIP\t0\t0\t1\nmremap\tSKIP\t0\t0\t7' ]]
for records in '' 'UML-KSELFTEST mmap PASS 6 0 0' \
	"${valid/PASS 6 0/PASS 5 1}" "${valid/PASS 6 0 0/PASS 0 0 0}" \
	"${valid/PASS 6 0 0/SKIP 6 0 0}" \
	"$valid"$'\nUML-KSELFTEST mmap PASS 6 0 0' \
	"${valid/PASS 6 0 0/FAIL 6 0 0}" \
	"${valid/PASS 6 0 0/PASS invalid 0 0}"; do
	if printf '%s\n' "$records" | awk -f "$parser" >/dev/null; then
		echo 'Incorrectly accepted failed or incomplete selftest output' >&2
		exit 1
	fi
done
