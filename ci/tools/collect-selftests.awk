# Collect only complete suite records. Missing or duplicate results fail.
$1 == "UML-KSELFTEST" && ($2 == "mmap" || $2 == "mremap") {
	name = $2
	seen[name]++
	if (NF == 6 && $3 ~ /^(PASS|FAIL|SKIP)$/ &&
	    $4 ~ /^[0-9]+$/ && $5 ~ /^[0-9]+$/ && $6 ~ /^[0-9]+$/) {
		state[name] = $3
		passed[name] = $4
		failed[name] = $5
		skipped[name] = $6
	}
}
END {
	for (i = 1; i <= 2; i++) {
		name = (i == 1 ? "mmap" : "mremap")
		if (seen[name] != 1 || state[name] == "" ||
		    failed[name] > 0 || passed[name] + skipped[name] == 0 ||
		    (state[name] == "PASS" && passed[name] == 0) ||
		    (state[name] == "SKIP" && passed[name] > 0))
			state[name] = "FAIL"
		printf "%s\t%s\t%d\t%d\t%d\n", name, state[name],
			passed[name], failed[name], skipped[name]
		if (state[name] == "FAIL")
			status = 1
	}
	exit status
}
