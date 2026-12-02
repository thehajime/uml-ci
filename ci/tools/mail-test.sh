#!/bin/bash
set -euo pipefail
[[ $RUN_ID =~ ^[0-9]+$ ]]
: "${SMTP_FROM:?Configure SMTP_FROM}"
[[ $SMTP_FROM =~ ^[^[:space:]\<\>@]+@[^[:space:]\<\>@]+$ ]]
gh api "repos/$GITHUB_REPOSITORY/actions/runs/$RUN_ID" > run.json
jq -e '.path == ".github/workflows/uml-series.yml" and .status == "completed"' run.json >/dev/null
gh api --paginate "repos/$GITHUB_REPOSITORY/actions/runs/$RUN_ID/jobs?per_page=100" > jobs.json
{
	printf 'From: UML CI <%s>\n' "$SMTP_FROM"
	printf 'To: thehajime@gmail.com\n'
	printf 'Subject: [uml-ci test] CI result for run %s\n' "$RUN_ID"
	printf 'Date: %s\n' "$(LC_ALL=C date -R)"
	printf 'Message-ID: <uml-ci-test-%s-%s@%s>\n' "$GITHUB_RUN_ID" "$GITHUB_RUN_ATTEMPT" "${SMTP_FROM##*@}"
	printf 'MIME-Version: 1.0\nContent-Type: text/plain; charset=UTF-8\nContent-Transfer-Encoding: 8bit\n\n'
	jq -r '"UML CI report delivery test\n\n" + .display_title +
		"\nResult: " + .conclusion + "\n" + .html_url + "\n"' run.json
	jq -r '.jobs[] | select(.name != "Report summary" and .name != "prepare") |
		.name + ": " + (.conclusion // .status) + "\n" + .html_url +
		([.steps[]? | select(.conclusion == "failure") | .name][0] |
		 if . then "\nFailed step: " + . else "" end) + "\n"' jobs.json
} > report.eml
{
	echo '### Test email preview'
	echo
	sed 's/^/    /' report.eml
} >> "$GITHUB_STEP_SUMMARY"
