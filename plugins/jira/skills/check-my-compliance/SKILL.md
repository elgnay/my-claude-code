# Check My Compliance Skill

You are executing the `check-my-compliance` skill for checking compliance of Jira issues assigned to the current user.

## Purpose

This skill checks compliance of all working Jira issues assigned to the current user against 8 compliance rules. It displays issues (excluding New and Closed statuses, but including Bugs and Vulnerabilities even if New) in a formatted table with status, age, sprint information, and compliance violations. Violations are flagged with codes (V1-V8) in the COMPLIANCE column, with a legend explaining triggered violations after the table.

## Parameters

No parameters required. This skill automatically fetches issues for the current Jira user.

Optional arguments:
- `--show-rules` or `--help-rules`: Display all compliance rules (does not run the compliance check)

## Instructions

1. **Execute the Script**: Run the provided shell script to check compliance:
   - Script location: `plugins/jira/skills/check-my-compliance/check-my-compliance.sh`
   - The script will:
     - Fetch all working issues assigned to the current user (status NOT IN (New, Closed)) plus Bugs and Vulnerabilities (including New status, but never Closed)
     - Sort issues by status: New, Backlog, In Progress, Review, Testing, Resolved
     - Calculate age in days from creation date to current date
     - Calculate time in current status in days from last status category change date
     - Fetch sprint information for each issue (active sprint or most recent sprint)
     - Check for compliance violations (e.g., Feature/Initiative/Epic in progress with no children in progress)
     - Display formatted output with KEY, TYPE, SUMMARY, STATUS, AGE (format: "X/Y days"), SPRINT, and COMPLIANCE columns
     - Display violation legend after the table explaining violation codes
   - Execute the script and capture the output
   - Display the captured output in a code block so it's visible and not collapsed

2. **Script Implementation Details**:
   - Uses `jira issue list --jql "assignee = currentUser() AND status != Closed AND ((status != New) OR (type IN (Bug, Vulnerability)))"`
   - Fetches all working issues assigned to current user (Backlog, In Progress, Review, Resolved, etc.) plus Bugs/Vulnerabilities including New status
   - Excludes all Closed issues regardless of type
   - Sorts issues by status order: New, Backlog, In Progress, Review, Testing, Resolved, Closed
   - Calculates age dynamically based on current date
   - Fetches sprint data from Jira custom field (customfield_10020)
   - Requires `jq` for JSON parsing
   - Age format:
     - Shows as "X/Y days" where X is days in current status and Y is total days since creation
     - Example: "6/30 days" means 6 days in current status out of 30 days total
     - Shows "-/Y days" if status change date is not available
   - Sprint format:
     - Shows active sprint if available
     - Falls back to most recent sprint if no active sprint
     - Shows "-" if no sprint assigned
   - Compliance checking:
     - V1: Issue has been in current status for longer than 2 weeks (14 days)
     - V2: Parent/child status misalignment (e.g., child working but parent in Backlog)
     - V3: Working issue (In Progress/Review/Testing) not in an active sprint
     - V4: Story in active sprint has no QE label (QE-Required or QE-NotApplicable)
     - V5: Story in active sprint has no Doc label (doc-required or doc-not-required)
     - V6: Task/Story/Epic/Spike has no parent issue
     - V7: Bug/Vulnerability has not been triaged (in New status) for more than 7 days
     - V8: Issue planned in a sprint has no story points set
     - Uses JQL `parent = {KEY}` to find children and check their statuses
     - Checks sprint state, labels, and parent field from Jira API
     - Displays violation codes in COMPLIANCE column (can show multiple codes separated by comma)
     - Shows legend after table if violations exist

3. **Output Format**: The script displays issues in a table format with:
   - KEY: Issue key (e.g., ACM-31233)
   - TYPE: Issue type (e.g., Task, Epic, Feature)
   - SUMMARY: Issue summary (truncated to 86 characters if needed)
   - STATUS: Current issue status (e.g., In Progress, Review, Backlog, Resolved)
   - AGE: Combined age showing "days_in_status/total_days days" (e.g., "6/30 days")
   - SPRINT: Sprint name (truncated to 18 characters if needed)
   - COMPLIANCE: Violation codes (e.g., "V1") or blank if compliant

4. **Script Reference**: The implementation is in `check-my-compliance.sh` with the following key functions:
   - `calculate_age_days()`: Calculates age in days from creation date
   - `get_sprint()`: Fetches sprint name from Jira API using customfield_10020
   - `get_status_duration_days()`: Calculates time in current status category in days from statuscategorychangedate field
   - `pad_string()`: Handles UTF-8 string padding for proper alignment
   - `has_children_in_progress()`: Checks if an issue has any child issues in progress
   - `is_parent_type()`: Identifies if issue is Feature/Initiative/Epic
   - Main loop: Processes each issue, formats output, and collects uncompliant issues

## Output Format

**IMPORTANT**: Execute the script, then display the output in a markdown code block so it's visible (bash tool output gets collapsed by the UI). Do NOT add any commentary, summary, or analysis beyond displaying the output.

The script produces:
- Header row with column names (KEY, TYPE, SUMMARY, STATUS, AGE, SPRINT, COMPLIANCE)
- Separator line
- One row per issue with left-aligned columns
- Clean, readable spacing
- All working issues: status NOT IN (New, Closed) for all types, PLUS Bugs/Vulnerabilities in New status (never Closed)
- Sorted by status: New, Backlog, In Progress, Review, Testing, Resolved
- AGE column shows "X/Y days" format
- COMPLIANCE column shows violation codes, or ✓ if compliant
- Total count and timing summary
- Violation legend appears after the table (only for violations that occurred)

## Example Output

```
KEY            TYPE           SUMMARY                                             STATUS         AGE                 SPRINT            COMPLIANCE
============================================================================================================================================
ACM-31624      Bug            Imported cluster(s) not become Ready on hub         New            0/0 days            -                 ✓
ACM-31249      Task           TLS Profile consistency - cluster-proxy             Backlog        6/6 days            -                 V6
ACM-31233      Task           TLS Profile consistency - clusterlifecycle-sta      In Progress    6/6 days            SF-Sprint-38      V6,V8
ACM-31232      Task           TLS Profile consistency - multicloud-operators      In Progress    1/6 days            SF-Sprint-38      V6,V8
ACM-30627      Story          Clarify taints and tolerations in the placement     Review         6/14 days           SF-Sprint-38      V8
ACM-30504      Initiative     Server Foundation Internal Technical Debts – A      In Progress    6/21 days           -                 ✓
ACM-27242      Feature        Multicluster IAM Experience at the hub (Phase       In Progress    60/90 days          -                 V1

Total: 7 issues, 5 with violations (45s)

COMPLIANCE VIOLATIONS:
  V1 - Issue has been in current status for longer than 2 weeks
  V6 - Task/Story/Epic/Spike has no parent issue
  V8 - Issue planned in a sprint has no story points set
```

## Notes

- Requires the `jira` CLI tool to be installed and configured
- Requires `jq` for JSON parsing (sprint data)
- Uses macOS date command format (`date -j -f`)
- All columns are left-aligned
- Summary and sprint are truncated to fit in their column widths (86 and 18 characters respectively)
- Sprint data is fetched via Jira API (customfield_10020)
- AGE shows "X/Y days" where X is days in current status and Y is total days
- Status duration is calculated from statuscategorychangedate field (tracks time in current status category: To Do, In Progress, or Done)
- Working issues = all issues NOT IN (New, Closed) statuses, plus Bugs and Vulnerabilities (including New status, but never Closed)
- Issues are sorted by status in order: New, Backlog, In Progress, Review, Testing, Resolved
