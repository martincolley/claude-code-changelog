#!/bin/bash

# Claude Code hook to append changes to CHANGELOG.csv after each response
# Looks for content between <!-- CHANGELOG and --> markers in Claude's response

# Read the hook input from stdin (contains transcript_path)
hook_input=$(cat)

# Extract the transcript file path from the hook input
transcript_path=$(echo "$hook_input" | jq -r '.transcript_path // empty' 2>/dev/null)

# Skip if no transcript path
if [ -z "$transcript_path" ] || [ "$transcript_path" = "null" ] || [ ! -f "$transcript_path" ]; then
    exit 0
fi

# Read the JSONL transcript file and get the last assistant message
# Content can be a string or an array of content blocks
last_response=$(tail -20 "$transcript_path" | grep '"type":"assistant"' | tail -1 | jq -r '
    .message.content |
    if type == "array" then
        [.[] | select(.type == "text") | .text] | join("\n")
    elif type == "string" then
        .
    else
        empty
    end
' 2>/dev/null)

# Skip if no response
if [ -z "$last_response" ] || [ "$last_response" = "null" ]; then
    exit 0
fi

# Extract content between <!-- CHANGELOG and --> markers
changes=$(echo "$last_response" | sed -n '/<!-- CHANGELOG/,/-->/p' | sed '1d;$d')

# Skip if no changelog block found
if [ -z "$changes" ]; then
    exit 0
fi

# Get timestamp
timestamp=$(date '+%Y-%m-%d %H:%M')

# Changelog location (in current project directory)
changelog="./CHANGELOG.csv"

# Create changelog if it doesn't exist
if [ ! -f "$changelog" ]; then
    touch "$changelog"
fi

# Prepend entries - one line per change, CSV format: timestamp,"change description"
{
    echo "$changes" | while IFS= read -r line; do
        # Skip empty lines and trim leading "- " if present
        line=$(echo "$line" | sed 's/^[[:space:]]*//;s/^- //')
        if [ -n "$line" ]; then
            # Escape double quotes and wrap in quotes for proper CSV
            escaped_line=$(echo "$line" | sed 's/"/""/g')
            echo "$timestamp,\"$escaped_line\""
        fi
    done
    cat "$changelog"
} > "$changelog.tmp" && mv "$changelog.tmp" "$changelog"
