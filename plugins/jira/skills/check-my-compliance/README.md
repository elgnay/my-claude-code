# Check My Compliance

Check compliance of all Jira issues assigned to you against 8 compliance rules.

## Prerequisites

This skill requires:
- **Jira plugin** installed (see [../../README.md](../../README.md))
- **Jira CLI** (`jira`) installed and configured
- **jq** installed for JSON parsing
- Authenticated to your Jira instance

## Installation

This skill is included in the `jira` plugin. Install the plugin to use this skill:

```bash
# Add marketplace (if not already added)
/marketplace add /path/to/my-claude-code

# Install jira plugin
/plugin install jira
```

After installation, the skill will be available as `/check-my-compliance`.

## Usage

```
/check-my-compliance
```

Or show all compliance rules:
```
./plugins/jira/skills/check-my-compliance/check-my-compliance.sh --show-rules
```

## Description

This skill checks your Jira issues for compliance violations and displays them in a formatted table with:
- Issue key, type, and summary
- Status and age (time in current status / total age)
- Sprint information
- **Compliance violations** flagged with codes (V1-V8)

### Compliance Rules

- **V1**: Issue in current status > 2 weeks
- **V2**: Parent/child status misalignment
- **V3**: Working issue not in active sprint
- **V4**: Story in active sprint missing QE label
- **V5**: Story in active sprint missing Doc label
- **V6**: Task/Story/Epic/Spike missing parent
- **V7**: Bug/Vulnerability in New > 7 days
- **V8**: Issue in sprint missing story points

## Requirements

- Jira CLI (`jira`) must be installed and configured
- `jq` for JSON parsing
- Must be authenticated to your Jira instance

## Example Output

```
KEY         TYPE        SUMMARY                                                                                 STATUS         AGE                 SPRINT              COMPLIANCE
=========================================================================================================================================================================================
ACM-31624   Bug         Imported cluster(s) not become Ready on the new hub after restore                       New            0/0 days            -                   ✓
ACM-31249   Task        TLS Profile consistency - cluster-proxy                                                 Backlog        7/7 days            -                   V6
ACM-31233   Task        TLS Profile consistency - clusterlifecycle-state-metrics                                In Progress    7/7 days            SF-Sprint-38        V6,V8
ACM-29822   Bug         [mce-2.10] Managed clusters go into unknown state after update to 2.13.4                Review         48/48 days          SF-Sprint-38        V1,V8

Total: 25 issues, 23 with violations (67s)

COMPLIANCE VIOLATIONS:
  V1 - Issue has been in current status for longer than 2 weeks
  V6 - Task/Story/Epic/Spike has no parent issue
  V8 - Issue planned in a sprint has no story points set
```

## Notes

- Shows all working issues: status NOT IN (New, Closed) for all types, PLUS Bugs/Vulnerabilities in New status (never Closed)
- Sorted by status (New, Backlog, In Progress, Review, Testing, Resolved), then by age (newest first), then by key
- ✓ indicates compliant issues (no violations)
- Age format: X/Y days (X = days in current status, Y = total days since creation)
