# Issue tracker

Specs and tickets live in GitHub Issues for `gavinliu/heroui-flutter`. Use `gh`
and pass `--repo gavinliu/heroui-flutter` to issue and PR commands.

## Issue operations

- Publish a spec or ticket with `gh issue create --title "..." --body-file <file>`.
- Fetch a ticket by number or URL with
  `gh issue view <issue> --json number,title,body,labels,comments,author,state,createdAt,updatedAt`.
- List tickets with `gh issue list`. Use `--label`, `--state`, and `--limit` as needed.
- Comment with `gh issue comment <issue> --body-file <file>`.
- Apply or remove a label with `gh issue edit <issue> --add-label <label>`
  or `--remove-label <label>`. Use the mapping in `triage-labels.md`.
- Close an issue by posting the explanation, then running `gh issue close <issue>`.

## Relationships

- Create a child with `gh issue create --parent <parent> ...` or link an
  existing child with `gh issue edit <parent> --add-sub-issue <child>`.
  If sub-issues are unavailable, put `Part of #<parent>` in the child body.
- Add blockers with `gh issue create --blocked-by <blockers> ...` or
  `gh issue edit <child> --add-blocked-by <blocker>`. If native dependencies
  are unavailable, record `Blocked by: #<n>, #<n>` in the child body.
- Read dependencies with `gh issue view <issue> --json blockedBy`. A ticket
  is unblocked when all its blockers are closed.

## Pull requests as a triage surface

**PRs as a request surface: no.**

If enabled, use the same triage labels and states for PRs. For discovery,
include PRs from authors outside the owner, member, and collaborator roles.
Read the body, comments, and diff with `gh pr view`, `gh pr view --comments`,
and `gh pr diff`. For a bare number, try `gh pr view` before `gh issue view`.

## Wayfinding operations

- Create the map as an issue labelled `wayfinder:map`. Create each decision
  ticket as a child issue and label it `wayfinder:<type>`. If sub-issues
  are unavailable, also list the children in a task list in the map body.
- Find open, unassigned children with all blockers closed. Read native
  children with `gh issue view <map> --json subIssues`.
- Claim a ticket with `gh issue edit <ticket> --add-assignee @me`.
- Resolve it by posting the answer, closing the ticket, and adding a
  short summary and link to the map's Decisions so far section.
