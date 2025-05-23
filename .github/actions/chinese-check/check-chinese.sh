#!/bin/bash
set -e

# Chinese Content Check Script
# Usage: check-chinese.sh <check-commits> <check-files> <file-patterns>

CHECK_COMMITS=${1:-true}
CHECK_FILES=${2:-true}
FILE_PATTERNS=${3:-"js ts jsx tsx py java go rs cpp c h"}

CHINESE_FOUND=false
FILES_WITH_CHINESE=""
COMMITS_WITH_CHINESE=""

echo "🔍 Starting Chinese content check..."
echo "Check commits: $CHECK_COMMITS"
echo "Check files: $CHECK_FILES"
echo "File patterns: $FILE_PATTERNS"

# Function to check for Chinese characters using Python
check_chinese_in_text() {
    local text="$1"
    echo "$text" | python3 -c "
import sys
import re
text = sys.stdin.read()
if re.search(r'[\u4e00-\u9fff]', text):
    sys.exit(0)
else:
    sys.exit(1)
"
}

# Function to check for Chinese characters in a file
check_chinese_in_file() {
    local filepath="$1"
    python3 -c "
import re
import sys
try:
    with open('$filepath', 'r', encoding='utf-8', errors='ignore') as f:
        content = f.read()
        if re.search(r'[\u4e00-\u9fff]', content):
            sys.exit(0)
        else:
            sys.exit(1)
except Exception:
    sys.exit(1)
"
}

# Function to show Chinese lines in a file
show_chinese_lines() {
    local filepath="$1"
    python3 -c "
import re
try:
    with open('$filepath', 'r', encoding='utf-8', errors='ignore') as f:
        lines = f.readlines()
        count = 0
        for i, line in enumerate(lines, 1):
            if re.search(r'[\u4e00-\u9fff]', line):
                print(f'{i}: {line.rstrip()}')
                count += 1
                if count >= 3:  # Show max 3 lines
                    break
except Exception as e:
    print(f'Error reading file: {e}')
"
}

# Check commit messages for Chinese characters
if [ "$CHECK_COMMITS" = "true" ]; then
    echo ""
    echo "📝 Checking commit messages for Chinese characters..."
    
    # Get commit range
    if [ "$GITHUB_EVENT_NAME" = "pull_request" ]; then
        COMMITS=$(git log --pretty=format:"%H %s" ${GITHUB_BASE_REF:-main}..HEAD 2>/dev/null || git log --pretty=format:"%H %s" -1)
    else
        COMMITS=$(git log --pretty=format:"%H %s" -1)
    fi
    
    if [ -n "$COMMITS" ]; then
        echo "$COMMITS" | while IFS= read -r line; do
            if [ -n "$line" ] && check_chinese_in_text "$line"; then
                echo "❌ Found Chinese in commit: $line"
                echo "$line" >> /tmp/chinese_commits.txt
                CHINESE_FOUND=true
            fi
        done
        
        if [ -f /tmp/chinese_commits.txt ]; then
            COMMITS_WITH_CHINESE=$(cat /tmp/chinese_commits.txt | tr '\n' ';')
            CHINESE_FOUND=true
        fi
    fi
    
    if [ "$CHINESE_FOUND" = "false" ]; then
        echo "✅ No Chinese characters found in commit messages"
    fi
fi

# Check code files for Chinese characters
if [ "$CHECK_FILES" = "true" ]; then
    echo ""
    echo "📁 Checking code files for Chinese characters..."
    
    # Build find pattern for file extensions
    FIND_PATTERN=""
    first=true
    for ext in $FILE_PATTERNS; do
        if [ "$first" = "true" ]; then
            FIND_PATTERN="-name '*.$ext'"
            first=false
        else
            FIND_PATTERN="$FIND_PATTERN -o -name '*.$ext'"
        fi
    done
    
    echo "Searching files with pattern: $FIND_PATTERN"
    
    # Find all matching files
    eval "find . -type f \\( $FIND_PATTERN \\) -not -path './node_modules/*' -not -path './.git/*' -not -path './vendor/*'" > /tmp/all_files.txt
    
    if [ -s /tmp/all_files.txt ]; then
        echo "Found $(wc -l < /tmp/all_files.txt) files to check"
        
        # Check each file for Chinese characters
        while IFS= read -r filepath; do
            if [ -f "$filepath" ] && check_chinese_in_file "$filepath"; then
                echo "❌ Found Chinese in file: $filepath"
                echo "$filepath" >> /tmp/chinese_files.txt
                CHINESE_FOUND=true
            fi
        done < /tmp/all_files.txt
        
        # Show details of files with Chinese content
        if [ -f /tmp/chinese_files.txt ]; then
            echo ""
            echo "📋 Files containing Chinese characters:"
            while IFS= read -r filepath; do
                echo "File: $filepath"
                show_chinese_lines "$filepath"
                echo "---"
            done < /tmp/chinese_files.txt
            
            FILES_WITH_CHINESE=$(cat /tmp/chinese_files.txt | tr '\n' ';')
        else
            echo "✅ No Chinese characters found in code files"
        fi
    else
        echo "⚠️ No files found matching the specified patterns"
    fi
fi

# Set outputs
if [ -n "$GITHUB_OUTPUT" ]; then
    echo "chinese-found=$CHINESE_FOUND" >> $GITHUB_OUTPUT
    echo "files-with-chinese=$FILES_WITH_CHINESE" >> $GITHUB_OUTPUT
    echo "commit-messages-with-chinese=$COMMITS_WITH_CHINESE" >> $GITHUB_OUTPUT
else
    echo "GITHUB_OUTPUT not set, would output:"
    echo "chinese-found=$CHINESE_FOUND"
    echo "files-with-chinese=$FILES_WITH_CHINESE"
    echo "commit-messages-with-chinese=$COMMITS_WITH_CHINESE"
fi

# Summary
echo ""
echo "🏁 Chinese content check completed"
echo "Chinese found: $CHINESE_FOUND"

if [ "$CHINESE_FOUND" = "true" ]; then
    echo "❌ Chinese characters detected!"
    if [ -n "$FILES_WITH_CHINESE" ]; then
        echo "Files with Chinese: $FILES_WITH_CHINESE"
    fi
    if [ -n "$COMMITS_WITH_CHINESE" ]; then
        echo "Commits with Chinese: $COMMITS_WITH_CHINESE"
    fi
    exit 1
else
    echo "✅ No Chinese characters found"
    exit 0
fi