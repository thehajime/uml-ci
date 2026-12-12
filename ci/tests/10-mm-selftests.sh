#!/bin/sh
# Each binary emits TAP. Exit 4 means the complete binary was skipped.
status=0
for name in mmap mremap; do
	if [ -r "/kselftests/$name.skip" ]; then
		/bin/busybox cat "/kselftests/$name.skip"
		echo "UML-KSELFTEST $name SKIP 0 0 1"
		continue
	fi
	log="/tmp/kselftest-$name.log"
	rc=0
	/bin/busybox timeout -s KILL 30 "/kselftests/$name" > "$log" 2>&1 || rc=$?
	/bin/busybox cat "$log"
	counts=$(/bin/busybox awk '
		/^# Totals:/ {
			for (i = 3; i <= NF; i++) {
				split($i, field, ":")
				count[field[1]] = field[2]
			}
			printf "%d %d %d", count["pass"] + count["xfail"],
				count["fail"] + count["error"] + count["xpass"], count["skip"]
		}' "$log")
	result=FAIL
	if [ "$rc" -eq 4 ] && /bin/busybox grep -Eq '^1\.\.0 # SKIP' "$log"; then
		counts="0 0 1"
		result=SKIP
	elif [ -z "$counts" ]; then
		counts="0 1 0"
	elif [ "$rc" -eq 0 ]; then
		result=PASS
	elif [ "$rc" -eq 4 ]; then
		result=SKIP
	fi
	echo "UML-KSELFTEST $name $result $counts"
	if [ "$result" = FAIL ]; then
		status=1
		echo "FAIL kselftest $name (exit $rc)"
	fi
done
exit "$status"
