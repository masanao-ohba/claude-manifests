#!/bin/bash

# Enhanced Claude Code Status Line
# Features: Model, Block usage (with progress bar), Tokens, Latency
#
# Color Configuration:
# Model: #f7c15b (gold)     Token: #f472b6 (pink)     Latency: #a78bfa (purple)
# Block (low): #4ade80 (green)  Block (mid): #fbbf24 (yellow)  Block (high): #ef4444 (red)
# Directory: #00eeaa (teal) Git: #da8a84 (rose)        Hook: #b6b5b5 (gray)

# Configuration
USE_COLORS=true
USE_EMOJIS=true
TRACK_BLOCK_USAGE=true
USAGE_CACHE_FILE="$HOME/.claude/usage-cache.json"
USAGE_CACHE_TTL=60  # seconds
PROGRESS_BAR_WIDTH=10  # characters

# Read JSON input from stdin
input=$(cat)

# Helper functions to extract data from JSON
get_hook_status() { echo "$input" | jq -r '.hook_event_name // empty'; }
get_model_name() { echo "$input" | jq -r '.model.display_name // empty'; }
get_current_dir() { echo "$input" | jq -r '.workspace.current_dir // empty'; }
get_api_duration_ms() { echo "$input" | jq -r '.cost.total_api_duration_ms // 0'; }
get_token_percentage() { echo "$input" | jq -r '.context_window.used_percentage // 0'; }
get_input_tokens() { echo "$input" | jq -r '.context_window.total_input_tokens // 0'; }
get_output_tokens() { echo "$input" | jq -r '.context_window.total_output_tokens // 0'; }

# Progress bar function
# Usage: make_progress_bar <percentage> <width>
make_progress_bar() {
    local pct=$1
    local width=${2:-10}
    local filled=$((pct * width / 100))
    local empty=$((width - filled))

    # Ensure bounds
    [[ $filled -lt 0 ]] && filled=0
    [[ $filled -gt $width ]] && filled=$width
    [[ $empty -lt 0 ]] && empty=0

    local bar=""
    for ((i=0; i<filled; i++)); do bar+="█"; done
    for ((i=0; i<empty; i++)); do bar+="░"; done
    echo "$bar"
}

# Get color based on percentage (for colored output)
# Returns: green (0-50), yellow (50-80), red (80-100)
USAGE_HIGH=60
USAGE_MEDIUM=40
get_usage_color() {
    local pct=$1
    if [[ $pct -ge $USAGE_HIGH ]]; then
        echo "\033[38;2;239;68;68m"   # Red
    elif [[ $pct -ge $USAGE_MEDIUM ]]; then
        echo "\033[38;2;251;191;36m"  # Yellow
    else
        echo "\033[38;2;74;222;128m"  # Green
    fi
}

# Handle null/empty values
hook_status=$(get_hook_status)
[[ "$hook_status" == "null" ]] && hook_status=""

# Build model display
model_name=$(get_model_name)
if [[ "$USE_EMOJIS" == "true" && -n "$model_name" ]]; then
    model_display="🤖 ${model_name}"
else
    model_display="${model_name}"
fi

# Block usage tracking (5-hour and 7-day windows)
block_5h_display=""
block_7d_display=""
five_hour_util_int=0
seven_day_util_int=0

if [[ "$TRACK_BLOCK_USAGE" == "true" ]]; then
    now=$(date +%s)
    cache_valid=false

    # Check cache
    if [[ -f "$USAGE_CACHE_FILE" ]]; then
        cache_time=$(jq -r '.cached_at // 0' "$USAGE_CACHE_FILE" 2>/dev/null)
        cache_age=$((now - cache_time))
        if [[ "$cache_age" -lt "$USAGE_CACHE_TTL" ]]; then
            cache_valid=true
        fi
    fi

    if [[ "$cache_valid" == "true" ]]; then
        # Use cached data
        five_hour_util=$(jq -r '.five_hour.utilization // 0' "$USAGE_CACHE_FILE" 2>/dev/null)
        five_hour_reset=$(jq -r '.five_hour.resets_at // empty' "$USAGE_CACHE_FILE" 2>/dev/null)
        seven_day_util=$(jq -r '.seven_day.utilization // 0' "$USAGE_CACHE_FILE" 2>/dev/null)
        seven_day_reset=$(jq -r '.seven_day.resets_at // empty' "$USAGE_CACHE_FILE" 2>/dev/null)
    else
        # Fetch from API
        creds=$(security find-generic-password -s "Claude Code-credentials" -w 2>/dev/null)
        if [[ -n "$creds" ]]; then
            access_token=$(echo "$creds" | jq -r '.claudeAiOauth.accessToken // empty' 2>/dev/null)
            if [[ -n "$access_token" && "$access_token" != "null" ]]; then
                usage_response=$(curl -s --max-time 3 \
                    -H "Authorization: Bearer $access_token" \
                    -H "anthropic-beta: oauth-2025-04-20" \
                    "https://api.anthropic.com/api/oauth/usage" 2>/dev/null)

                if [[ -n "$usage_response" ]] && echo "$usage_response" | jq -e '.five_hour' >/dev/null 2>&1; then
                    # Save to cache
                    echo "$usage_response" | jq --arg ts "$now" '. + {cached_at: ($ts | tonumber)}' > "$USAGE_CACHE_FILE" 2>/dev/null

                    five_hour_util=$(echo "$usage_response" | jq -r '.five_hour.utilization // 0')
                    five_hour_reset=$(echo "$usage_response" | jq -r '.five_hour.resets_at // empty')
                    seven_day_util=$(echo "$usage_response" | jq -r '.seven_day.utilization // 0')
                    seven_day_reset=$(echo "$usage_response" | jq -r '.seven_day.resets_at // empty')
                fi
            fi
        fi
    fi

    # Calculate 5-hour display with progress bar
    if [[ -n "$five_hour_reset" && "$five_hour_reset" != "null" ]]; then
        reset_epoch=$(TZ=UTC date -j -f "%Y-%m-%dT%H:%M:%S" "${five_hour_reset%%.*}" +%s 2>/dev/null || \
                      date -d "${five_hour_reset}" +%s 2>/dev/null)
        if [[ -n "$reset_epoch" && "$reset_epoch" =~ ^[0-9]+$ ]]; then
            remaining_sec=$((reset_epoch - now))
            # Validate remaining_sec is within reasonable bounds (0 to 5 hours = 18000 sec)
            if [[ "$remaining_sec" -gt 0 && "$remaining_sec" -le 18000 ]]; then
                hours=$((remaining_sec / 3600))
                minutes=$(((remaining_sec % 3600) / 60))
                # Ensure values are valid integers
                [[ ! "$hours" =~ ^[0-9]+$ ]] && hours=0
                [[ ! "$minutes" =~ ^[0-9]+$ ]] && minutes=0
                five_hour_util_int=$(printf "%.0f" "$five_hour_util" 2>/dev/null)
                [[ ! "$five_hour_util_int" =~ ^[0-9]+$ ]] && five_hour_util_int=0
                progress_bar=$(make_progress_bar "$five_hour_util_int" "$PROGRESS_BAR_WIDTH")

                # Fixed-width format: Xh XXm (e.g., "4h 30m", "0h 05m")
                time_str=$(printf "%dh %02dm" "$hours" "$minutes")
                if [[ "$USE_EMOJIS" == "true" ]]; then
                    block_5h_display="🕔️ 5h ${progress_bar} ${five_hour_util_int}% (${time_str})"
                else
                    block_5h_display="5h ${progress_bar} ${five_hour_util_int}% (${time_str})"
                fi
            fi
        fi
    fi

    # Calculate 7-day display with progress bar
    if [[ -n "$seven_day_reset" && "$seven_day_reset" != "null" ]]; then
        reset_epoch_7d=$(TZ=UTC date -j -f "%Y-%m-%dT%H:%M:%S" "${seven_day_reset%%.*}" +%s 2>/dev/null || \
                         date -d "${seven_day_reset}" +%s 2>/dev/null)
        if [[ -n "$reset_epoch_7d" && "$reset_epoch_7d" =~ ^[0-9]+$ ]]; then
            remaining_sec_7d=$((reset_epoch_7d - now))
            # Validate remaining_sec_7d is within reasonable bounds (0 to 7 days = 604800 sec)
            if [[ "$remaining_sec_7d" -gt 0 && "$remaining_sec_7d" -le 604800 ]]; then
                days=$((remaining_sec_7d / 86400))
                hours_7d=$(((remaining_sec_7d % 86400) / 3600))
                # Ensure values are valid integers
                [[ ! "$days" =~ ^[0-9]+$ ]] && days=0
                [[ ! "$hours_7d" =~ ^[0-9]+$ ]] && hours_7d=0
                seven_day_util_int=$(printf "%.0f" "$seven_day_util" 2>/dev/null)
                [[ ! "$seven_day_util_int" =~ ^[0-9]+$ ]] && seven_day_util_int=0
                progress_bar_7d=$(make_progress_bar "$seven_day_util_int" "$PROGRESS_BAR_WIDTH")

                # Fixed-width format: Xd XXh (e.g., "6d 12h", "0d 05h")
                time_str_7d=$(printf "%dd %02dh" "$days" "$hours_7d")
                if [[ "$USE_EMOJIS" == "true" ]]; then
                    block_7d_display="📅 7d ${progress_bar_7d} ${seven_day_util_int}% (${time_str_7d})"
                else
                    block_7d_display="7d ${progress_bar_7d} ${seven_day_util_int}% (${time_str_7d})"
                fi
            fi
        fi
    fi
fi

# Build context window usage display with progress bar
context_display=""
context_util_int=0
token_percentage=$(get_token_percentage | head -1 | tr -cd '0-9.')

# Validate: must be a number between 0 and 100
if [[ -n "$token_percentage" && "$token_percentage" != "0" ]]; then
    context_util_int=$(printf "%.0f" "$token_percentage" 2>/dev/null)
    # Ensure it's a valid integer in range 0-100
    if [[ "$context_util_int" =~ ^[0-9]+$ && "$context_util_int" -ge 0 && "$context_util_int" -le 100 ]]; then
        context_bar=$(make_progress_bar "$context_util_int" "$PROGRESS_BAR_WIDTH")

        if [[ "$USE_EMOJIS" == "true" ]]; then
            context_display="💬 CTX ${context_bar} ${context_util_int}%"
        else
            context_display="CTX ${context_bar} ${context_util_int}%"
        fi
    fi
fi

# Build latency display (mm:ss format with strict validation)
latency_display=""
api_duration_raw=$(get_api_duration_ms | head -1 | tr -cd '0-9')

# Validate: must be a positive integer within reasonable bounds (max 24h = 86400000ms)
if [[ "$api_duration_raw" =~ ^[0-9]+$ && "$api_duration_raw" -gt 0 && "$api_duration_raw" -le 86400000 ]]; then
    time_fmt=$(echo "$api_duration_raw" | awk '{
        ms = int($1)
        total_sec = int(ms / 1000)
        hours = int(total_sec / 3600)
        mins = int((total_sec % 3600) / 60)
        secs = total_sec % 60
        if (hours > 0) {
            printf "%d:%02d:%02d", hours, mins, secs
        } else {
            printf "%02d:%02d", mins, secs
        }
    }')

    # Strict validation: only accept valid time formats (reject corrupted output)
    if [[ "$time_fmt" =~ ^[0-9]{1,2}:[0-5][0-9]:[0-5][0-9]$ ]] || [[ "$time_fmt" =~ ^[0-5][0-9]:[0-5][0-9]$ ]]; then
        latency_display="⌛️ ${time_fmt}"
    fi
fi

# Get current directory
current_dir=$(get_current_dir)
if [[ "$current_dir" == "$HOME"* ]]; then
    display_dir="~${current_dir#$HOME}"
else
    display_dir="$current_dir"
fi

# Git information
git_info=""
if [[ -n "$current_dir" ]] && git -C "$current_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    branch=$(git -C "$current_dir" branch --show-current 2>/dev/null)
    if [[ -n "$branch" ]]; then
        git_status=$(git -C "$current_dir" status --porcelain 2>/dev/null)
        status_info=""
        if [[ -n "$git_status" ]]; then
            staged=$(echo "$git_status" | grep -c "^[MADRC]" 2>/dev/null | tr -d '\n' || echo 0)
            unstaged=$(echo "$git_status" | grep -c "^.[MD]" 2>/dev/null | tr -d '\n' || echo 0)
            [[ "$staged" =~ ^[0-9]+$ && "$staged" -gt 0 ]] && status_info="${status_info} +${staged}"
            [[ "$unstaged" =~ ^[0-9]+$ && "$unstaged" -gt 0 ]] && status_info="${status_info} ~${unstaged}"
        fi
        git_info=" [${branch}${status_info}]"
    fi
fi

# Build the status line (2 lines: metrics on line 1, directory/git on line 2)
if [[ "$USE_COLORS" == "true" ]]; then
    C_MODEL="\033[38;2;247;193;91m"    # Gold
    C_TOKEN="\033[38;2;244;114;182m"   # Pink
    C_LATENCY="\033[38;2;167;139;250m" # Purple
    C_DIR="\033[38;2;0;238;170m"       # Teal
    C_GIT="\033[38;2;218;138;132m"     # Rose
    C_HOOK="\033[38;2;182;181;181m"    # Gray
    C_SEP="\033[38;2;100;100;100m"     # Dark gray
    C_RESET="\033[0m"

    # Line 1: Metrics
    line1=""

    # Model
    [[ -n "$model_name" ]] && line1="${C_MODEL}${model_display}${C_RESET}"

    # Block usage (5-hour window) with color based on usage
    if [[ -n "$block_5h_display" ]]; then
        C_5H=$(get_usage_color "$five_hour_util_int")
        [[ -n "$line1" ]] && line1="${line1} ${C_SEP}|${C_RESET} "
        line1="${line1}${C_5H}${block_5h_display}${C_RESET}"
    fi

    # Block usage (7-day window) with color based on usage
    if [[ -n "$block_7d_display" ]]; then
        C_7D=$(get_usage_color "$seven_day_util_int")
        [[ -n "$line1" ]] && line1="${line1} ${C_SEP}|${C_RESET} "
        line1="${line1}${C_7D}${block_7d_display}${C_RESET}"
    fi

    # Context window usage with color based on usage
    if [[ -n "$context_display" ]]; then
        C_CTX=$(get_usage_color "$context_util_int")
        [[ -n "$line1" ]] && line1="${line1} ${C_SEP}|${C_RESET} "
        line1="${line1}${C_CTX}${context_display}${C_RESET}"
    fi

    # Latency
    if [[ -n "$latency_display" ]]; then
        [[ -n "$line1" ]] && line1="${line1} ${C_SEP}|${C_RESET} "
        line1="${line1}${C_LATENCY}${latency_display}${C_RESET}"
    fi

    # Line 2: Directory, Git, Hook status
    line2=""

    # Directory
    if [[ -n "$display_dir" ]]; then
        line2="${C_DIR}📁 ${display_dir}${C_RESET}"
    fi

    # Git info
    if [[ -n "$git_info" ]]; then
        line2="${line2}${C_GIT}${git_info}${C_RESET}"
    fi

    # Hook status
    if [[ -n "$hook_status" ]]; then
        [[ -n "$line2" ]] && line2="${line2} ${C_SEP}|${C_RESET} "
        line2="${line2}${C_HOOK}[${hook_status}]${C_RESET}"
    fi

    # Output both lines
    printf "%b\n%b" "$line1" "$line2"
else
    # Line 1
    parts1=()
    [[ -n "$model_display" ]] && parts1+=("$model_display")
    [[ -n "$block_5h_display" ]] && parts1+=("$block_5h_display")
    [[ -n "$block_7d_display" ]] && parts1+=("$block_7d_display")
    [[ -n "$context_display" ]] && parts1+=("$context_display")
    [[ -n "$latency_display" ]] && parts1+=("$latency_display")

    # Line 2
    parts2=()
    [[ -n "$display_dir" ]] && parts2+=("📁 ${display_dir}${git_info}")
    [[ -n "$hook_status" ]] && parts2+=("[${hook_status}]")

    IFS=" | "
    printf "%s\n%s" "${parts1[*]}" "${parts2[*]}"
fi
