# Jira Plugin

Jira integration plugin for displaying and managing Jira issues within Claude Code.

## Overview

This plugin provides skills for interacting with Jira issues, helping you track and manage your work directly from Claude Code. It integrates with the Jira CLI to fetch issue data and provide compliance checking and dashboard views.

## Included Skills

### check-my-compliance
Check compliance of all Jira issues assigned to you against 8 compliance rules. Displays issues in a formatted table with status, age, sprint information, and compliance violations.

**Usage**: `/check-my-compliance`

See [skills/check-my-compliance/README.md](skills/check-my-compliance/README.md) for details.

## Prerequisites

Before using this plugin, you need:

1. **Jira CLI** - Install the Jira CLI tool:
   ```bash
   # macOS
   brew install ankitpokhrel/jira-cli/jira-cli

   # Or download from: https://github.com/ankitpokhrel/jira-cli
   ```

2. **jq** - JSON processor (required for parsing Jira API responses):
   ```bash
   # macOS
   brew install jq

   # Linux
   apt-get install jq  # Debian/Ubuntu
   yum install jq      # RHEL/CentOS
   ```

3. **Jira Authentication** - Configure the Jira CLI with your credentials:
   ```bash
   jira init
   ```

   Follow the prompts to configure:
   - Jira instance URL
   - Authentication method (API token recommended)
   - Default project

## Installation

### Via Plugin Manager (Recommended)
1. Open Claude Code
2. Add this marketplace (if not already added):
   ```
   /marketplace add /path/to/my-claude-code
   ```
3. Install the jira plugin:
   ```
   /plugin install jira
   ```

### Manual Installation
Add to your Claude Code `settings.json`:
```json
{
  "marketplaces": [
    {
      "path": "/path/to/my-claude-code"
    }
  ],
  "plugins": [
    "jira"
  ]
}
```

## Verification

After installation, verify the plugin is working:

1. Check that Jira CLI is authenticated:
   ```bash
   jira me
   ```

2. List your skills to confirm installation:
   ```
   /skills
   ```

   You should see `check-my-compliance` in the list.

3. Test the skill:
   ```
   /check-my-compliance
   ```

## Configuration

The skills in this plugin use Jira CLI configuration automatically. No additional Claude Code configuration is needed beyond plugin installation.

### Custom Field Mappings

The skills use standard Jira field mappings:
- **Sprint**: `customfield_10020` (standard Scrum field)
- **Story Points**: `customfield_10016` (standard Agile field)

If your Jira instance uses different custom field IDs, you may need to modify the skill scripts.

## Troubleshooting

### "jira CLI not found"
Ensure Jira CLI is installed and in your PATH:
```bash
which jira
```

### "Failed to get current Jira user"
Re-run Jira CLI authentication:
```bash
jira init
```

### "jq not found"
Install jq using your package manager (see Prerequisites).

### Empty or incorrect results
Check your JQL permissions and that you have issues assigned to you in Jira.

## Support

For issues or questions:
- Jira CLI documentation: https://github.com/ankitpokhrel/jira-cli
- Plugin issues: Open an issue in this repository

## License

Apache-2.0
