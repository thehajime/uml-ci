#!/bin/bash
set -euo pipefail
jobs=$1
result() {
	jq -r --arg name "$1" '
	  [.jobs[] | select(.name == $name)][0] |
	  if . == null then "—" else
	    "[\(.conclusion // .status)](\(.html_url))" +
	    ([.steps[]? | select(.conclusion == "failure") | .name][0] |
	      if . then " (" + . + ")" else "" end)
	  end' "$jobs"
}
selftests() {
	local file="profile-results/$1/selftests.tsv"
	if [[ ! -f $file ]]; then
		printf '<br>selftests NOT RUN'
		return
	fi
	awk -F '\t' '{printf "<br>%s %s (P%d/F%d/S%d)", $1, $2, $3, $4, $5}' "$file"
}
mid=${MID#<}
mid=${mid%>}
encoded=$(jq -rn --arg mid "$mid" '$mid | @uri')
printf '[Patch on lore](https://lore.kernel.org/linux-um/%s/) · base `%s`\n\n' "$encoded" "$SHA"
printf 'Apply %s · ' "$(result apply)"
printf 'Checkpatch %s\n\n' "$(result checkpatch)"
echo 'Selftest counts: P = passed (including expected failures), F = failed, S = skipped.'
if ! jq -e 'any(.jobs[]; .name == "apply" and .conclusion == "success")' "$jobs" >/dev/null; then
	echo
	echo 'Kernel builds and boot tests were skipped.'
	exit 0
fi
for mode in mmu mmu-debian nommu; do
  case $mode in
  mmu) label='MMU Alpine' ;;
  mmu-debian) label='MMU Debian' ;;
  nommu) label='NOMMU Alpine' ;;
  esac
  for link in dynamic static; do
	printf '\n### %s / %s\n\nBuild %s\n\n' "$label" "$link" "$(result "build / ${mode%-debian} / $link")"
	echo '| Backend | Normal | Basic | Inf-cpu | Ext |'
	echo '|---|---|---|---|---|'
	for backend in ptrace seccomp; do
		printf '| %s |' "$backend"
		for clock in normal basic inf-cpu ext; do
			printf ' %s' "$(result "$label · $link / $backend · $clock")"
			selftests "$mode-$link-$backend-$clock"
			printf ' |'
		done
		printf '\n'
	done
done
done
