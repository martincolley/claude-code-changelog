#!/bin/bash

# Install script for Claude Code Changelog Hook
# This script sets up the automatic changelog hook for Claude Code

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOK_DEST="$HOME/.local/bin/changelog-hook.sh"
CLAUDE_SETTINGS="$HOME/.claude/settings.json"
CLAUDE_MD="$HOME/.claude/CLAUDE.md"

echo "Installing Claude Code Changelog Hook..."

# Check for jq dependency
if ! command -v jq &> /dev/null; then
    echo "Error: jq is required but not installed."
    echo "Install it with: sudo apt install jq (Debian/Ubuntu) or brew install jq (macOS)"
    exit 1
fi

# Create directories if they don't exist
mkdir -p "$HOME/.local/bin"
mkdir -p "$HOME/.claude"

# Copy the hook script
cp "$SCRIPT_DIR/changelog-hook.sh" "$HOOK_DEST"
chmod +x "$HOOK_DEST"
echo "Installed hook script to $HOOK_DEST"

# Update Claude settings to add the Stop hook
if [ -f "$CLAUDE_SETTINGS" ]; then
    # Backup existing settings
    cp "$CLAUDE_SETTINGS" "$CLAUDE_SETTINGS.backup"
    echo "Backed up existing settings to $CLAUDE_SETTINGS.backup"

    # Check if Stop hook already exists
    if jq -e '.hooks.Stop' "$CLAUDE_SETTINGS" > /dev/null 2>&1; then
        # Check if our hook is already configured
        if jq -e '.hooks.Stop[] | .hooks[] | select(.command | contains("changelog-hook.sh"))' "$CLAUDE_SETTINGS" > /dev/null 2>&1; then
            echo "Changelog hook already configured in settings"
        else
            # Add our hook to existing Stop hooks
            jq '.hooks.Stop += [{"hooks": [{"type": "command", "command": "'"$HOOK_DEST"'"}]}]' "$CLAUDE_SETTINGS" > "$CLAUDE_SETTINGS.tmp"
            mv "$CLAUDE_SETTINGS.tmp" "$CLAUDE_SETTINGS"
            echo "Added changelog hook to existing Stop hooks"
        fi
    else
        # Create Stop hook array
        jq '.hooks.Stop = [{"hooks": [{"type": "command", "command": "'"$HOOK_DEST"'"}]}]' "$CLAUDE_SETTINGS" > "$CLAUDE_SETTINGS.tmp"
        mv "$CLAUDE_SETTINGS.tmp" "$CLAUDE_SETTINGS"
        echo "Created Stop hook configuration"
    fi
else
    # Create new settings file
    cat > "$CLAUDE_SETTINGS" << EOF
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "$HOOK_DEST"
          }
        ]
      }
    ]
  }
}
EOF
    echo "Created new settings file at $CLAUDE_SETTINGS"
fi

# Add CLAUDE.md instructions if not present
CHANGELOG_INSTRUCTION='### Changelog Entries (REQUIRED)

**When you make code changes**, end your response with a changelog block listing what was added, changed, or fixed:

```
<!-- CHANGELOG
- Added feature X to component Y
- Fixed bug where Z happened
- Changed behavior of W
-->
```

**Rules:**
- Include this block at the END of any response that modifies code files
- Each line should be a concise description of a single change
- Use action verbs: Added, Fixed, Changed, Removed, Updated, Refactored
- Skip the block for responses that only read/explore code or answer questions
- The block is parsed by a hook and auto-added to CHANGELOG.csv'

if [ -f "$CLAUDE_MD" ]; then
    if grep -q "<!-- CHANGELOG" "$CLAUDE_MD"; then
        echo "CLAUDE.md already contains changelog instructions"
    else
        echo "" >> "$CLAUDE_MD"
        echo "$CHANGELOG_INSTRUCTION" >> "$CLAUDE_MD"
        echo "Added changelog instructions to existing CLAUDE.md"
    fi
else
    echo "$CHANGELOG_INSTRUCTION" > "$CLAUDE_MD"
    echo "Created CLAUDE.md with changelog instructions"
fi

echo ""
echo "Installation complete!"
echo ""
echo "How it works:"
echo "  1. When Claude makes code changes, it will include a <!-- CHANGELOG --> block"
echo "  2. The hook extracts these entries and prepends them to CHANGELOG.csv"
echo "  3. Each project gets its own CHANGELOG.csv in the project root"
echo ""
echo "To test, ask Claude to make a code change and check for CHANGELOG.csv"
