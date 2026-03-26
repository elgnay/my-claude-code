#!/bin/bash

# Check My Compliance
# Checks compliance of Jira issues assigned to the current user against 8 compliance rules

# Parse arguments
if [[ "$1" == "--show-rules" || "$1" == "--help-rules" ]]; then
    echo "COMPLIANCE RULES:"
    echo "  V1 - Issue has been in current status for longer than 2 weeks"
    echo "  V2 - Parent/child status misalignment (e.g., child working but parent in Backlog)"
    echo "  V3 - Working issue (In Progress/Review/Testing) not in an active sprint"
    echo "  V4 - Story in active sprint has no QE label (QE-Required or QE-NotApplicable)"
    echo "  V5 - Story in active sprint has no Doc label (doc-required or doc-not-required)"
    echo "  V6 - Task/Story/Epic/Spike has no parent issue"
    echo "  V7 - Bug/Vulnerability has not been triaged (in New status) for more than 7 days"
    echo "  V8 - Issue planned in a sprint has no story points set"
    exit 0
fi

# Record start time
start_time=$(date +%s)

# Function to calculate age in days from creation date
calculate_age_days() {
    local created="$1"
    local created_epoch=$(date -j -f "%Y-%m-%d %H:%M:%S" "$created" +%s 2>/dev/null)

    # If date parsing fails, return -1
    if [ $? -ne 0 ]; then
        echo "-1"
        return
    fi

    # Use current date
    local today_epoch=$(date +%s)
    local diff_days=$(( (today_epoch - created_epoch) / 86400 ))

    echo "$diff_days"
}

# Function to get all issue metadata at once
get_issue_metadata() {
    local key="$1"
    local data=$(get_cached_issue_data "$key")

    # Get sprint name
    local sprint=$(echo "$data" | jq -r '
        .fields.customfield_10020 // [] |
        if type == "array" and length > 0 then
            (map(select(.state == "active")) | .[0].name) // .[0].name
        else
            "-"
        end' 2>/dev/null)
    [ -z "$sprint" ] || [ "$sprint" = "null" ] && sprint="-"

    # Check if has active sprint
    local has_active=$(echo "$data" | jq -r '
        .fields.customfield_10020 // [] |
        if type == "array" and length > 0 then
            if (map(select(.state == "active")) | length > 0) then "yes" else "no" end
        else
            "no"
        end' 2>/dev/null)

    # Get sprint state (for the sprint being displayed)
    local sprint_state=$(echo "$data" | jq -r '
        .fields.customfield_10020 // [] |
        if type == "array" and length > 0 then
            (map(select(.state == "active")) | .[0].state) // .[0].state // "-"
        else
            "-"
        end' 2>/dev/null)
    [ -z "$sprint_state" ] || [ "$sprint_state" = "null" ] && sprint_state="-"

    # Get labels
    local labels=$(echo "$data" | jq -r '.fields.labels // [] | join(",")' 2>/dev/null)

    # Check QE label
    local has_qe="no"
    echo "$labels" | grep -qE "(^|,)(QE-Required|QE-NotApplicable)(,|$)" && has_qe="yes"

    # Check doc label
    local has_doc="no"
    echo "$labels" | grep -qE "(^|,)(doc-required|doc-not-required)(,|$)" && has_doc="yes"

    # Check if has parent and get parent key
    local has_parent=$(echo "$data" | jq -r 'if .fields.parent then "yes" else "no" end' 2>/dev/null)
    local parent_key=$(echo "$data" | jq -r '.fields.parent.key // "-"' 2>/dev/null)
    [ -z "$parent_key" ] || [ "$parent_key" = "null" ] && parent_key="-"

    # Get story points (customfield_10016 is common, adjust if needed)
    local story_points=$(echo "$data" | jq -r '.fields.customfield_10016 // "-"' 2>/dev/null)
    [ -z "$story_points" ] || [ "$story_points" = "null" ] && story_points="-"

    # Return all metadata as tab-separated values
    echo "$sprint"$'\t'"$has_active"$'\t'"$has_qe"$'\t'"$has_doc"$'\t'"$has_parent"$'\t'"$sprint_state"$'\t'"$parent_key"$'\t'"$story_points"
}

# Simplified check functions using metadata
has_active_sprint() {
    local has_active="$1"
    [ "$has_active" = "yes" ]
}

has_qe_label() {
    local has_qe="$1"
    [ "$has_qe" = "yes" ]
}

has_doc_label() {
    local has_doc="$1"
    [ "$has_doc" = "yes" ]
}

has_parent() {
    local has_parent="$1"
    [ "$has_parent" = "yes" ]
}

# Function to get time in current status in days
get_status_duration_days() {
    local key="$1"
    local status_change_date=$(get_cached_issue_data "$key" | jq -r '.fields.statuscategorychangedate // empty')

    if [ -z "$status_change_date" ]; then
        echo "-1"
        return
    fi

    # Parse the date (format: 2026-03-19T08:02:40.254+0000)
    local change_epoch=$(date -j -f "%Y-%m-%dT%H:%M:%S" "${status_change_date:0:19}" +%s 2>/dev/null)

    if [ $? -ne 0 ]; then
        echo "-1"
        return
    fi

    # Calculate duration in days
    local today_epoch=$(date +%s)
    local diff_days=$(( (today_epoch - change_epoch) / 86400 ))

    echo "$diff_days"
}

# Function to pad a string to a specific width (handles UTF-8)
pad_string() {
    local str="$1"
    local width="$2"
    local len=${#str}

    if [ $len -lt $width ]; then
        printf "%s%*s" "$str" $((width - len)) ""
    else
        printf "%s" "${str:0:$width}"
    fi
}

# Function to check if issue has any child issues in progress
has_children_in_progress() {
    local key="$1"
    local children=$(jira issue list --jql "parent = $key AND status = 'In Progress'" --plain --no-headers --columns KEY 2>/dev/null)

    # Check if we have any non-empty results
    if [ -n "$children" ] && [ "$(echo "$children" | grep -v '^$' | wc -l | tr -d ' ')" -gt 0 ]; then
        return 0  # Has children in progress
    else
        return 1  # No children in progress
    fi
}

# Function to check if parent status is compliant with children
check_parent_status_compliance() {
    local key="$1"
    local parent_status="$2"

    # Get all children keys (we need to fetch this with JQL)
    local children_keys=$(jira issue list --jql "parent = $key" --plain --no-headers --columns KEY 2>/dev/null)

    # No children, no violation
    [ -z "$children_keys" ] && return 0

    local has_prework=0  # New, Backlog
    local has_work=0     # In Progress, Review, Testing
    local has_done=0     # Resolved, Closed
    local max_order=0
    local min_done_order=99

    while read -r child_key; do
        [ -z "$child_key" ] && continue

        # Get child status from cache or fetch
        local child_status=$(get_status "$child_key")
        [ -z "$child_status" ] && continue

        local order=$(get_status_order "$child_status")

        # Categorize children
        if [[ "$child_status" == "New" || "$child_status" == "Backlog" ]]; then
            has_prework=1
            [ "$order" -gt "$max_order" ] && max_order=$order
        elif [[ "$child_status" == "In Progress" || "$child_status" == "Review" || "$child_status" == "Testing" ]]; then
            has_work=1
        elif [[ "$child_status" == "Resolved" || "$child_status" == "Closed" ]]; then
            has_done=1
            [ "$order" -lt "$min_done_order" ] && min_done_order=$order
        fi
    done <<< "$children_keys"

    local parent_order=$(get_status_order "$parent_status")

    # Apply rules
    if [ "$has_work" -eq 1 ]; then
        # Any child in work status → parent should be at least In Progress
        local in_progress_order=$(get_status_order "In Progress")
        [ "$parent_order" -lt "$in_progress_order" ] && return 1
    elif [ "$has_prework" -eq 1 ] && [ "$has_done" -eq 0 ]; then
        # All children in pre-work → parent should be at least max child status
        [ "$parent_order" -lt "$max_order" ] && return 1
    elif [ "$has_done" -eq 1 ] && [ "$has_prework" -eq 0 ] && [ "$has_work" -eq 0 ]; then
        # All children in done status → parent should be at least min done status
        [ "$parent_order" -lt "$min_done_order" ] && return 1
    fi

    return 0
}

# Function to get status from cache (or fetch if not cached)
get_status() {
    local key="$1"
    # Look up in cache first
    local cached_status=$(grep "^$key"$'\t' "$status_cache_file" 2>/dev/null | cut -f2)

    if [ -n "$cached_status" ]; then
        echo "$cached_status"
    else
        # Not in cache, fetch from Jira
        local fetched_status=$(jira issue view "$key" --plain --columns STATUS --no-headers 2>/dev/null | awk '{print $2}')
        echo "$fetched_status"
    fi
}

# Function to check if child status aligns with parent status
check_child_parent_compliance() {
    local parent_key="$1"
    local child_status="$2"

    # Get parent status (from cache if available)
    local parent_status=$(get_status "$parent_key")

    # If can't get parent status, no violation
    [ -z "$parent_status" ] && return 0

    local child_order=$(get_status_order "$child_status")
    local parent_order=$(get_status_order "$parent_status")

    # If child is in working status (In Progress, Review, Testing), parent should be at least In Progress
    if [[ "$child_status" == "In Progress" || "$child_status" == "Review" || "$child_status" == "Testing" ]]; then
        local in_progress_order=$(get_status_order "In Progress")
        [ "$parent_order" -lt "$in_progress_order" ] && return 1
    fi

    return 0
}

# Function to check if issue type is a parent type (Feature/Initiative/Epic)
is_parent_type() {
    local type="$1"
    [[ "$type" == "Feature" || "$type" == "Initiative" || "$type" == "Epic" ]]
}

# Check if jira CLI is available
if ! command -v jira &> /dev/null; then
    echo "Error: jira CLI not found. Please install it first."
    exit 1
fi

# Check if jq is available
if ! command -v jq &> /dev/null; then
    echo "Error: jq not found. Please install it first (required for sprint parsing)."
    exit 1
fi

# Get current user
current_user=$(jira me 2>/dev/null)
if [ $? -ne 0 ]; then
    echo "Error: Failed to get current Jira user. Please check your jira CLI configuration."
    exit 1
fi

# Print header
printf "%s  %s  %s  %s  %s  %s  %s\n" \
    "$(pad_string "KEY" 10)" \
    "$(pad_string "TYPE" 10)" \
    "$(pad_string "SUMMARY" 86)" \
    "$(pad_string "STATUS" 13)" \
    "$(pad_string "AGE" 18)" \
    "$(pad_string "SPRINT" 18)" \
    "$(pad_string "COMPLIANCE" 15)"
printf "%s\n" "======================================================================================================================================================================================"

# Function to get status sort order
get_status_order() {
    local status="$1"
    case "$status" in
        "New") echo "1" ;;
        "Backlog") echo "2" ;;
        "In Progress") echo "3" ;;
        "Review") echo "4" ;;
        "Testing") echo "5" ;;
        "Resolved") echo "6" ;;
        *) echo "99" ;;
    esac
}

# Temporary files
basic_file=$(mktemp)
violations_file=$(mktemp)
output_file=$(mktemp)
violations_triggered_file=$(mktemp)
status_cache_file=$(mktemp)
cache_dir=$(mktemp -d)
trap "rm -f $basic_file $violations_file $output_file $violations_triggered_file $status_cache_file; rm -rf $cache_dir" EXIT

# Function to get cached issue data
get_cached_issue_data() {
    local key="$1"
    local cache_file="$cache_dir/$key.json"

    if [ ! -f "$cache_file" ]; then
        jira issue view "$key" --raw 2>/dev/null > "$cache_file"
    fi

    cat "$cache_file"
}

# Step 1: Fetch and sort basic issue data (fast) and build status cache
jira issue list --jql "assignee = currentUser() AND status != Closed AND ((status != New) OR (type IN (Bug, Vulnerability)))" --columns KEY,STATUS,TYPE,SUMMARY,CREATED --no-headers 2>/dev/null | \
while IFS=$'\t' read -r key status type summary created; do
    [ -z "$key" ] && continue
    [[ "$key" == "KEY" ]] && continue
    status_order=$(get_status_order "$status")
    age_days=$(calculate_age_days "$created")
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$status_order" "$age_days" "$key" "$status" "$type" "$summary" "$created" >> "$basic_file"
    # Build status cache (key → status)
    echo "$key"$'\t'"$status" >> "$status_cache_file"
done

# Step 2: Sort by status order (New, Backlog, In Progress, Review, Testing, Resolved), then by age (newest first), then by key (largest first)
sort -t$'\t' -k1,1n -k2,2n -k3,3r "$basic_file" | \
while IFS=$'\t' read -r _ age_days key status type summary created; do
    # Get all metadata in one call
    IFS=$'\t' read -r sprint has_active has_qe has_doc has_parent_flag sprint_state parent_key story_points <<< "$(get_issue_metadata "$key")"

    # Calculate status duration
    status_days=$(get_status_duration_days "$key")

    # If statuscategorychangedate is null, the issue has been in current status category since creation
    if [ "$status_days" -eq -1 ] && [ "$age_days" -ne -1 ]; then
        status_days=$age_days
    fi

    if [ "$age_days" -eq -1 ]; then
        age_str="-"
    elif [ "$status_days" -eq -1 ]; then
        age_str="-/${age_days} days"
    else
        age_str="${status_days}/${age_days} days"
    fi

    # Check compliance
    violations=""
    violation_count=0

    # V1: Issue has been in current status for longer than 2 weeks (14 days)
    if [ "$status_days" -gt 14 ]; then
        violations="V1"
        violation_count=$((violation_count + 1))
        echo "V1" >> "$violations_triggered_file"
    fi

    # V2: Parent status should align with child statuses (bidirectional check)
    v2_triggered=false
    # Check parent-down: if this is a parent, do children align?
    if is_parent_type "$type"; then
        if ! check_parent_status_compliance "$key" "$status"; then
            v2_triggered=true
        fi
    fi
    # Check child-up: if this has a parent, does parent align?
    if [ "$parent_key" != "-" ]; then
        if ! check_child_parent_compliance "$parent_key" "$status"; then
            v2_triggered=true
        fi
    fi
    # Add V2 violation if either check failed
    if [ "$v2_triggered" = true ]; then
        [ -z "$violations" ] && violations="V2" || violations="${violations},V2"
        violation_count=$((violation_count + 1))
        echo "V2" >> "$violations_triggered_file"
    fi

    # V3: Working issues (In Progress, Review, Testing) must be in active sprints
    if [[ "$status" == "In Progress" || "$status" == "Review" || "$status" == "Testing" ]] && [[ "$sprint_state" == "closed" || "$sprint_state" == "future" ]]; then
        [ -z "$violations" ] && violations="V3" || violations="${violations},V3"
        violation_count=$((violation_count + 1))
        echo "V3" >> "$violations_triggered_file"
    fi

    # V4: Story in active sprint has no QE label
    if [[ "$type" == "Story" ]]; then
        if has_active_sprint "$has_active"; then
            if ! has_qe_label "$has_qe"; then
                [ -z "$violations" ] && violations="V4" || violations="${violations},V4"
                violation_count=$((violation_count + 1))
                echo "V4" >> "$violations_triggered_file"
            fi
        fi
    fi

    # V5: Story in active sprint has no Doc label
    if [[ "$type" == "Story" ]]; then
        if has_active_sprint "$has_active"; then
            if ! has_doc_label "$has_doc"; then
                [ -z "$violations" ] && violations="V5" || violations="${violations},V5"
                violation_count=$((violation_count + 1))
                echo "V5" >> "$violations_triggered_file"
            fi
        fi
    fi

    # V6: Task/Story/Epic/Spike must have a parent
    if [[ "$type" == "Task" || "$type" == "Story" || "$type" == "Epic" || "$type" == "Spike" ]]; then
        if ! has_parent "$has_parent_flag"; then
            [ -z "$violations" ] && violations="V6" || violations="${violations},V6"
            violation_count=$((violation_count + 1))
            echo "V6" >> "$violations_triggered_file"
        fi
    fi

    # V7: Bugs have not been triaged (in New status) in 7 days
    if [[ "$type" == "Bug" || "$type" == "Vulnerability" ]] && [[ "$status" == "New" ]]; then
        if [ "$status_days" -gt 7 ]; then
            [ -z "$violations" ] && violations="V7" || violations="${violations},V7"
            violation_count=$((violation_count + 1))
            echo "V7" >> "$violations_triggered_file"
        fi
    fi

    # V8: Issue planned in a sprint should have story points set
    if [[ "$sprint" != "-" ]] && [[ "$story_points" == "-" ]]; then
        [ -z "$violations" ] && violations="V8" || violations="${violations},V8"
        violation_count=$((violation_count + 1))
        echo "V8" >> "$violations_triggered_file"
    fi

    # Record violation count
    [ $violation_count -gt 0 ] && echo "1" >> "$violations_file"

    # Truncate summary and add ellipsis if needed
    summary_display="$summary"
    if [ ${#summary} -gt 86 ]; then
        summary_display="${summary:0:83}..."
    fi

    # Show green check mark if no violations
    compliance_display="$violations"
    [ -z "$violations" ] && compliance_display="✓"

    # Display row immediately
    printf "%s  %s  %s  %s  %s  %s  %s\n" \
        "$(pad_string "$key" 10)" \
        "$(pad_string "$type" 10)" \
        "$(pad_string "$summary_display" 86)" \
        "$(pad_string "$status" 13)" \
        "$(pad_string "$age_str" 18)" \
        "$(pad_string "${sprint:0:18}" 18)" \
        "$(pad_string "$compliance_display" 15)"

    echo "1" >> "$output_file"
done

# Print summary
total_issues=$(wc -l < "$output_file" 2>/dev/null | tr -d ' ')
[ -z "$total_issues" ] && total_issues=0
violation_count=$(wc -l < "$violations_file" 2>/dev/null | tr -d ' ')
[ -z "$violation_count" ] && violation_count=0

# Calculate elapsed time
end_time=$(date +%s)
elapsed=$((end_time - start_time))

echo ""
echo "Total: $total_issues issues, $violation_count with violations (${elapsed}s)"

# Print violation legend (only for violations that were triggered)
if [ -s "$violations_file" ]; then
    echo ""
    echo "COMPLIANCE VIOLATIONS:"
    grep -q "^V1$" "$violations_triggered_file" 2>/dev/null && echo "  V1 - Issue has been in current status for longer than 2 weeks"
    grep -q "^V2$" "$violations_triggered_file" 2>/dev/null && echo "  V2 - Parent/child status misalignment (e.g., child working but parent in Backlog)"
    grep -q "^V3$" "$violations_triggered_file" 2>/dev/null && echo "  V3 - Working issue (In Progress/Review/Testing) not in an active sprint"
    grep -q "^V4$" "$violations_triggered_file" 2>/dev/null && echo "  V4 - Story in active sprint has no QE label (QE-Required or QE-NotApplicable)"
    grep -q "^V5$" "$violations_triggered_file" 2>/dev/null && echo "  V5 - Story in active sprint has no Doc label (doc-required or doc-not-required)"
    grep -q "^V6$" "$violations_triggered_file" 2>/dev/null && echo "  V6 - Task/Story/Epic/Spike has no parent issue"
    grep -q "^V7$" "$violations_triggered_file" 2>/dev/null && echo "  V7 - Bug/Vulnerability has not been triaged (in New status) for more than 7 days"
    grep -q "^V8$" "$violations_triggered_file" 2>/dev/null && echo "  V8 - Issue planned in a sprint has no story points set"
fi
