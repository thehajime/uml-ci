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
mid=${MID#<}
mid=${mid%>}
encoded=$(jq -rn --arg mid "$mid" '$mid | @uri')
printf '[Patch on lore](https://lore.kernel.org/linux-um/%s/) · base `%s`\n\n' "$encoded" "$SHA"
printf 'Apply %s · ' "$(result apply)"
printf 'Checkpatch %s\n' "$(result checkpatch)"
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
			printf ' %s |' "$(result "$label · $link / $backend · $clock")"
		done
		printf '\n'
	done
done
done
