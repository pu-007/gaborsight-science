Development uses one writer per repository and a fresh worktree from the latest `origin/main`. After [validation](../docs/maintenance.md), recheck the remote and fast-forward with `git push origin HEAD:main`. Do not open or merge a PR for this workflow. Record the following evidence against the pushed SHA and its main-branch CI run.

## Change and scope

Link the task and base commit. State the affected users, behavior and compatibility impact.

## Evidence

- Reproduction, expected result and independent reference
- Commands, versions, measurements, tolerances and failures
- Relevant API diff, proof report or reviewed screenshots
- Remaining limits, follow-up and recovery plan

Use synthetic examples. Keep personal data and local credentials out of attachments. Record independent review separately from the author's checks.
