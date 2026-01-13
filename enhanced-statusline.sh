#!/bin/bash
# Enhanced Claude Code Statusline
# Shows: Model | Auth Type | Context Window | Cost | Git Branch
# Author: Claude Code Skill

# Read JSON from stdin
input=$(cat)

# Debug mode - log raw JSON to file
DEBUG_LOG="$HOME/.claude/statusline-debug.json"
if [ "${STATUSLINE_DEBUG:-0}" = "1" ]; then
    echo "$input" | jq '.' > "$DEBUG_LOG" 2>/dev/null || echo "$input" > "$DEBUG_LOG"
fi

# =============================================================================
# DETECT AUTH TYPE (API vs Subscription)
# =============================================================================
detect_auth_type() {
    # Check if ANTHROPIC_API_KEY is set
    if [ -n "$ANTHROPIC_API_KEY" ]; then
        echo "API"
        return
    fi

    # Check for Claude Max/Pro OAuth credentials
    if [ -f "$HOME/.claude/credentials.json" ]; then
        if grep -q "oauth" "$HOME/.claude/credentials.json" 2>/dev/null; then
            echo "SUB"
            return
        fi
    fi

    # Check auth config
    if [ -f "$HOME/.claude/auth.json" ]; then
        auth_type=$(cat "$HOME/.claude/auth.json" 2>/dev/null | jq -r '.type // empty' 2>/dev/null)
        if [ "$auth_type" = "oauth" ]; then
            echo "SUB"
            return
        elif [ "$auth_type" = "api_key" ]; then
            echo "API"
            return
        fi
    fi

    # Default to subscription if no API key environment variable is set
    # (Don't grep conversation history - it may contain API key discussions)
    echo "SUB"
}

# =============================================================================
# PARSE JSON DATA
# =============================================================================

# Version info
VERSION=$(echo "$input" | jq -r '.version // ""' 2>/dev/null)

# Check for updates (cached, refreshes hourly)
UPDATE_AVAILABLE=""
if [ -n "$VERSION" ]; then
    CACHE_FILE="$HOME/.claude/latest-version-cache"
    CACHE_MAX_AGE=3600  # 1 hour in seconds

    # Check if cache exists and is fresh
    if [ -f "$CACHE_FILE" ]; then
        CACHE_AGE=$(($(date +%s) - $(stat -f %m "$CACHE_FILE" 2>/dev/null || stat -c %Y "$CACHE_FILE" 2>/dev/null || echo 0)))
        if [ "$CACHE_AGE" -lt "$CACHE_MAX_AGE" ]; then
            LATEST_VERSION=$(cat "$CACHE_FILE" 2>/dev/null)
        fi
    fi

    # Refresh cache in background if needed
    if [ -z "$LATEST_VERSION" ]; then
        # Try to get latest version from npm (run in background to not block)
        (npm view @anthropic-ai/claude-code version 2>/dev/null > "$CACHE_FILE" &)
        LATEST_VERSION=$(cat "$CACHE_FILE" 2>/dev/null)
    fi

    # Compare versions
    if [ -n "$LATEST_VERSION" ] && [ "$LATEST_VERSION" != "$VERSION" ]; then
        UPDATE_AVAILABLE="*"
    fi
fi

# Model info
MODEL=$(echo "$input" | jq -r '.model.display_name // .model.id // "Unknown"' 2>/dev/null)
MODEL_ID=$(echo "$input" | jq -r '.model.id // ""' 2>/dev/null)

# Context window info
CONTEXT_SIZE=$(echo "$input" | jq -r '.context_window.context_window_size // 200000' 2>/dev/null)
TOTAL_INPUT=$(echo "$input" | jq -r '.context_window.total_input_tokens // 0' 2>/dev/null)
TOTAL_OUTPUT=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0' 2>/dev/null)

# Current usage (may be null)
CURRENT_USAGE=$(echo "$input" | jq '.context_window.current_usage' 2>/dev/null)

if [ "$CURRENT_USAGE" != "null" ] && [ -n "$CURRENT_USAGE" ]; then
    INPUT_TOKENS=$(echo "$CURRENT_USAGE" | jq -r '.input_tokens // 0' 2>/dev/null)
    OUTPUT_TOKENS=$(echo "$CURRENT_USAGE" | jq -r '.output_tokens // 0' 2>/dev/null)
    CACHE_CREATE=$(echo "$CURRENT_USAGE" | jq -r '.cache_creation_input_tokens // 0' 2>/dev/null)
    CACHE_READ=$(echo "$CURRENT_USAGE" | jq -r '.cache_read_input_tokens // 0' 2>/dev/null)

    # Total tokens in context
    CURRENT_TOKENS=$((INPUT_TOKENS + CACHE_CREATE + CACHE_READ))
else
    CURRENT_TOKENS=$TOTAL_INPUT
fi

# Cost info
COST=$(echo "$input" | jq -r '.cost.total_cost_usd // 0' 2>/dev/null)

# Workspace info
PROJECT_DIR=$(echo "$input" | jq -r '.workspace.project_dir // .cwd // ""' 2>/dev/null)
CURRENT_DIR=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // ""' 2>/dev/null)

# =============================================================================
# CALCULATE METRICS
# =============================================================================

# Context percentage
if [ "$CONTEXT_SIZE" -gt 0 ] 2>/dev/null; then
    PERCENT_USED=$((CURRENT_TOKENS * 100 / CONTEXT_SIZE))
else
    PERCENT_USED=0
fi

# Remaining tokens (accounting for ~45k auto-compact reserve)
USABLE_CONTEXT=$((CONTEXT_SIZE - 45000))
REMAINING=$((USABLE_CONTEXT - CURRENT_TOKENS))
if [ "$REMAINING" -lt 0 ]; then
    REMAINING=0
fi

# Format tokens in K or M notation
format_tokens() {
    local tokens=$1
    if [ "$tokens" -ge 1000000 ]; then
        # Format as M with one decimal
        local millions=$((tokens / 100000))
        echo "$((millions / 10)).$((millions % 10))M"
    elif [ "$tokens" -ge 1000 ]; then
        echo "$((tokens / 1000))K"
    else
        echo "${tokens}"
    fi
}

TOKENS_DISPLAY=$(format_tokens $CURRENT_TOKENS)
REMAINING_DISPLAY=$(format_tokens $REMAINING)
CONTEXT_DISPLAY=$(format_tokens $CONTEXT_SIZE)

# Format cost
if [ "$(echo "$COST > 0" | bc -l 2>/dev/null)" = "1" ]; then
    COST_DISPLAY="\$$(printf '%.2f' $COST)"
else
    COST_DISPLAY="\$0.00"
fi

# Get git branch if in a repo
GIT_BRANCH=""
if [ -n "$PROJECT_DIR" ] && [ -d "$PROJECT_DIR/.git" ]; then
    GIT_BRANCH=$(git -C "$PROJECT_DIR" branch --show-current 2>/dev/null)
fi

# Get auth type
AUTH_TYPE=$(detect_auth_type)

# =============================================================================
# 5-HOUR WINDOW USAGE (Subscription mode only)
# =============================================================================
FIVE_HOUR_TOKENS=0
FIVE_HOUR_RESET_MIN=0
FIVE_HOUR_DISPLAY=""

if [ "$AUTH_TYPE" = "SUB" ]; then
    SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
    USAGE_SCRIPT="$SCRIPT_DIR/5hour-usage.py"

    # Fallback locations
    if [ ! -f "$USAGE_SCRIPT" ]; then
        USAGE_SCRIPT="$HOME/.claude/scripts/5hour-usage.py"
    fi

    if [ -f "$USAGE_SCRIPT" ] && command -v python3 &> /dev/null; then
        USAGE_JSON=$(python3 "$USAGE_SCRIPT" 2>/dev/null)
        if [ -n "$USAGE_JSON" ]; then
            FIVE_HOUR_TOKENS=$(echo "$USAGE_JSON" | jq -r '.tokens // 0' 2>/dev/null)
            FIVE_HOUR_RESET_MIN=$(echo "$USAGE_JSON" | jq -r '.reset_minutes // 0' 2>/dev/null)
        fi
    fi
fi

# =============================================================================
# COLOR CODING (ANSI)
# =============================================================================

# Colors
RED='\033[0;31m'
YELLOW='\033[0;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

# Context color based on usage
if [ "$PERCENT_USED" -ge 80 ]; then
    CTX_COLOR=$RED
elif [ "$PERCENT_USED" -ge 60 ]; then
    CTX_COLOR=$YELLOW
else
    CTX_COLOR=$GREEN
fi

# Auth color
if [ "$AUTH_TYPE" = "API" ]; then
    AUTH_COLOR=$YELLOW
else
    AUTH_COLOR=$GREEN
fi

# 5-hour usage color (rough limits: ~5M for Opus, varies by plan)
FIVE_HOUR_LIMIT=5000000
if [ "$FIVE_HOUR_TOKENS" -ge $((FIVE_HOUR_LIMIT * 80 / 100)) ]; then
    FIVE_HOUR_COLOR=$RED
elif [ "$FIVE_HOUR_TOKENS" -ge $((FIVE_HOUR_LIMIT * 60 / 100)) ]; then
    FIVE_HOUR_COLOR=$YELLOW
else
    FIVE_HOUR_COLOR=$GREEN
fi
FIVE_HOUR_DISPLAY=$(format_tokens $FIVE_HOUR_TOKENS)

# Format reset time as Xh Ym or Ym
format_reset_time() {
    local minutes=$1
    if [ "$minutes" -ge 60 ]; then
        echo "$((minutes / 60))h$((minutes % 60))m"
    else
        echo "${minutes}m"
    fi
}
FIVE_HOUR_RESET_DISPLAY=$(format_reset_time $FIVE_HOUR_RESET_MIN)

# =============================================================================
# BUILD OUTPUT
# =============================================================================

# Model display (shorten if needed)
case "$MODEL" in
    *opus*|*Opus*) MODEL_SHORT="Opus" ;;
    *sonnet*|*Sonnet*) MODEL_SHORT="Sonnet" ;;
    *haiku*|*Haiku*) MODEL_SHORT="Haiku" ;;
    *) MODEL_SHORT="$MODEL" ;;
esac

# Build status line
OUTPUT=""

# Version (with update indicator)
if [ -n "$VERSION" ]; then
    if [ -n "$UPDATE_AVAILABLE" ]; then
        OUTPUT+="${DIM}v${VERSION}${RESET}${YELLOW}${UPDATE_AVAILABLE}${RESET}"
    else
        OUTPUT+="${DIM}v${VERSION}${RESET}"
    fi
    OUTPUT+=" ${DIM}|${RESET} "
fi

# Model
OUTPUT+="${CYAN}${MODEL_SHORT}${RESET}"

# Auth type
OUTPUT+=" ${DIM}|${RESET} ${AUTH_COLOR}${AUTH_TYPE}${RESET}"

# 5-hour usage (subscription only)
if [ "$AUTH_TYPE" = "SUB" ] && [ "$FIVE_HOUR_TOKENS" -gt 0 ]; then
    OUTPUT+=" ${DIM}|${RESET} ${FIVE_HOUR_COLOR}5h:${FIVE_HOUR_DISPLAY}${RESET}"
    if [ "$FIVE_HOUR_RESET_MIN" -gt 0 ]; then
        OUTPUT+=" ${DIM}(${FIVE_HOUR_RESET_DISPLAY})${RESET}"
    fi
fi

# Context window with visual bar
BAR_WIDTH=10
FILLED=$((PERCENT_USED * BAR_WIDTH / 100))
EMPTY=$((BAR_WIDTH - FILLED))

BAR=""
for ((i=0; i<FILLED; i++)); do BAR+="█"; done
for ((i=0; i<EMPTY; i++)); do BAR+="░"; done

OUTPUT+=" ${DIM}|${RESET} ${CTX_COLOR}${BAR}${RESET} ${TOKENS_DISPLAY}/${CONTEXT_DISPLAY} (${PERCENT_USED}%)"

# Remaining usable
OUTPUT+=" ${DIM}[${REMAINING_DISPLAY} left]${RESET}"

# Cost (only show for API mode - subscription is included in plan)
if [ "$AUTH_TYPE" = "API" ]; then
    OUTPUT+=" ${DIM}|${RESET} ${MAGENTA}${COST_DISPLAY}${RESET}"
fi

# Git branch (if available)
if [ -n "$GIT_BRANCH" ]; then
    OUTPUT+=" ${DIM}|${RESET} ${BLUE}${GIT_BRANCH}${RESET}"
fi

echo -e "$OUTPUT"
