# Contributing to My Claude Code Skills

Thank you for your interest in contributing to this project!

## How to Contribute

### Adding a New Skill

1. **Choose the Right Plugin**: Determine if your skill fits into an existing plugin or needs a new one
2. **Create the Skill Directory**: `plugins/<plugin-name>/skills/<skill-name>/`
3. **Write the Skill Definition**: Create `SKILL.md` with Claude's instructions
4. **Add Documentation**: Create `README.md` explaining the skill's purpose and usage
5. **Add Supporting Files**: Include any scripts or resources in the skill directory

### Creating a New Plugin

1. **Create Plugin Directory**: `plugins/<plugin-name>/`
2. **Add Plugin Metadata**: Create `.claude-plugin/plugin.json`:
   ```json
   {
     "name": "plugin-name",
     "version": "1.0.0",
     "description": "Brief description of the plugin",
     "author": "your-name"
   }
   ```
3. **Create Skills Directory**: `plugins/<plugin-name>/skills/`
4. **Add Plugin README**: Document the plugin's purpose and included skills
5. **Register in Marketplace**: Add to `.claude-plugin/marketplace.json`

### Skill Definition Guidelines

Your `SKILL.md` should include:

- Clear instructions for Claude to follow
- Parameter definitions and usage
- Expected inputs and outputs
- Error handling guidance
- Examples of usage

### Best Practices

- **Self-Contained**: Each plugin should be independent
- **Clear Naming**: Use descriptive names for plugins and skills
- **Documentation**: Always include README files
- **Testing**: Test your skills before submitting
- **Versioning**: Update version numbers when making changes

### Submission Process

1. Fork the repository
2. Create a feature branch
3. Add your plugin/skill following the structure
4. Test thoroughly
5. Submit a pull request with a clear description

## Code of Conduct

- Be respectful and inclusive
- Provide constructive feedback
- Focus on the best outcome for the community

## Questions?

Open an issue if you have questions or need clarification on the contribution process.
