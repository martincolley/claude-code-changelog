# Claude Code Changelog Hook

Automatically track code changes made by Claude Code in a `CHANGELOG.csv` file.

## What it does

When Claude makes code changes, it includes a changelog block in its response:

```
<!-- CHANGELOG
- Added user authentication to login component
- Fixed null pointer exception in data parser
-->
```

This hook automatically extracts those entries and prepends them to `CHANGELOG.csv` in your project root with timestamps.

## Quick Install

```bash
git clone https://github.com/YOUR_USERNAME/claude-code-changelog.git
cd claude-code-changelog
./install.sh
```

The install script will:
1. Copy the hook script to `~/.local/bin/changelog-hook.sh`
2. Configure Claude's `Stop` hook in `~/.claude/settings.json`
3. Add instructions to your global `~/.claude/CLAUDE.md`

## Requirements

- [jq](https://jqlang.github.io/jq/) - JSON processor (required)
  - Ubuntu/Debian: `sudo apt install jq`
  - macOS: `brew install jq`

## Manual Installation

If you prefer to install manually:

### 1. Copy the hook script

```bash
mkdir -p ~/.local/bin
cp changelog-hook.sh ~/.local/bin/
chmod +x ~/.local/bin/changelog-hook.sh
```

### 2. Configure Claude settings

Add the Stop hook to `~/.claude/settings.json`:

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/home/YOUR_USERNAME/.local/bin/changelog-hook.sh"
          }
        ]
      }
    ]
  }
}
```

### 3. Add instructions to CLAUDE.md

Add this to your `~/.claude/CLAUDE.md` (create it if it doesn't exist):

```markdown
### Changelog Entries (REQUIRED)

**When you make code changes**, end your response with a changelog block listing what was added, changed, or fixed:

\`\`\`
<!-- CHANGELOG
- Added feature X to component Y
- Fixed bug where Z happened
- Changed behavior of W
-->
\`\`\`

**Rules:**
- Include this block at the END of any response that modifies code files
- Each line should be a concise description of a single change
- Use action verbs: Added, Fixed, Changed, Removed, Updated, Refactored
- Skip the block for responses that only read/explore code or answer questions
- The block is parsed by a hook and auto-added to CHANGELOG.csv
```

## Output Format

The hook creates/updates `CHANGELOG.csv` in your current project directory:

```csv
2024-12-18 14:32,"Added user authentication to login component"
2024-12-18 14:32,"Fixed null pointer exception in data parser"
2024-12-18 14:15,"Refactored database connection pooling"
```

New entries are prepended (newest first).

## How it works

1. Claude Code fires a `Stop` hook after each response
2. The hook reads Claude's last response from the transcript
3. It extracts content between `<!-- CHANGELOG` and `-->` markers
4. Each line becomes a timestamped CSV entry in `CHANGELOG.csv`

## Customization

### Change output file

Edit `changelog-hook.sh` and modify the `changelog` variable:

```bash
changelog="./CHANGELOG.csv"  # Change to your preferred path
```

### Change timestamp format

Edit the `timestamp` line in `changelog-hook.sh`:

```bash
timestamp=$(date '+%Y-%m-%d %H:%M')  # Current format
timestamp=$(date '+%Y-%m-%d')         # Date only
timestamp=$(date -Iseconds)           # ISO 8601
```

## Troubleshooting

**Hook not running?**
- Check that `~/.claude/settings.json` has the Stop hook configured
- Verify the hook script is executable: `chmod +x ~/.local/bin/changelog-hook.sh`

**No changelog entries?**
- Ensure your `CLAUDE.md` has the changelog instructions
- Claude only outputs the block when making code changes

**jq errors?**
- Install jq: `sudo apt install jq` or `brew install jq`

## License

MIT
