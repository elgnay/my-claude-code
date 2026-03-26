# Check My Compliance Examples

## Basic Usage

Check compliance of all your Jira issues:
```
/check-my-compliance
```

Show all compliance rules without running the check:
```
./plugins/jira/skills/check-my-compliance/check-my-compliance.sh --show-rules
```

## Common Scenarios

### Daily Standup
Check for compliance violations before standup to address blockers:
```
/check-my-compliance
```

### Sprint Planning
Review compliance issues before planning to ensure clean sprint start:
```
/check-my-compliance
```

### Weekly Cleanup
Review violations on Fridays to clean up technical debt:
```
/check-my-compliance
```

## Understanding the Output

### Compliance Column
- **✓** - Issue is compliant (no violations)
- **V1** - Issue stuck in current status > 2 weeks
- **V2** - Parent/child status mismatch
- **V3** - Working issue not in active sprint
- **V4** - Story missing QE label in active sprint
- **V5** - Story missing Doc label in active sprint
- **V6** - Missing parent issue
- **V7** - Bug not triaged > 7 days
- **V8** - Issue in sprint missing story points
- **V1,V6** - Multiple violations (e.g., both V1 and V6)

### Age Format
- **X/Y days** - X = days in current status, Y = total age
- **14/30 days** - In current status for 14 days, created 30 days ago
- **-/10 days** - Status change date unavailable, created 10 days ago

### Status Order
Issues are sorted by status in workflow order:
1. New
2. Backlog
3. In Progress
4. Review
5. Testing
6. Resolved

## Tips

- Focus on violations first - issues marked with V codes need attention
- V1 violations indicate stalled work - may need help or should be moved
- V6 violations are structural - ensure proper issue hierarchy
- V2 violations indicate misalignment - update parent or child status
- Use `--show-rules` to remind yourself what each violation means
