# My Claude Code Skills

This repository contains custom Claude Code skills and tools organized as a marketplace of installable plugins.

## Structure

This repository is organized as a marketplace containing modular plugins:

```
my-claude-code/
├── .claude-plugin/          # Plugin configuration
│   └── marketplace.json     # Marketplace metadata
├── plugins/                 # Individual plugins
│   └── jira/                # Jira integration plugin
│       ├── .claude-plugin/
│       │   └── plugin.json  # Plugin metadata
│       ├── skills/          # Skills in this plugin
│       │   └── check-my-compliance/
│       │       ├── SKILL.md # Skill definition
│       │       ├── README.md
│       │       └── check-my-compliance.sh
│       └── README.md
├── .gitignore
├── CONTRIBUTING.md
├── LICENSE
└── README.md
```

## Available Plugins

### jira
Jira integration plugin for displaying and managing Jira issues. Includes compliance checking and dashboard views.

**Skills:**
- `check-my-compliance` - Check compliance of Jira issues against 8 rules

See [plugins/jira/README.md](plugins/jira/README.md) for details.

## Installation

### Using the Plugin Manager (Interactive)
1. Open Claude Code
2. Run `/plugin` command
3. Navigate to "Add Marketplace"
4. Enter the path or URL to this repository
5. Select plugins to install

### Using Commands
```bash
# Add the marketplace
/marketplace add <path-or-url>

# Install a plugin
/plugin install jira
```

### Manual Installation
Edit your Claude Code `settings.json` file and add:
```json
{
  "marketplaces": [
    {
      "path": "/path/to/my-claude-code"
    }
  ]
}
```

## Creating New Plugins

Each plugin is self-contained and follows this structure:

1. Create a new directory in `plugins/`
2. Add `.claude-plugin/plugin.json` with metadata
3. Create skills in the `skills/` directory
4. Each skill needs a `SKILL.md` file with instructions
5. Update the marketplace.json to register the plugin

See [CONTRIBUTING.md](CONTRIBUTING.md) for detailed guidelines.

## Architecture

- **Marketplace**: Top-level container that hosts multiple plugins
- **Plugin**: A collection of related skills (no inter-plugin dependencies)
- **Skill**: Individual capability that Claude can invoke

This modular design allows users to install only the functionality they need.

## License

Apache-2.0
