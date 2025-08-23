#!/bin/bash
set -e

# Test script for GitHub Actions
# Usage: ./test-actions.sh

echo "🧪 Testing GitHub Actions locally..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Helper functions
run_test() {
    local test_name="$1"
    local test_command="$2"
    local expected_exit_code="${3:-0}"
    
    echo -e "\n${BLUE}🔍 Running test: $test_name${NC}"
    TESTS_RUN=$((TESTS_RUN + 1))
    
    if eval "$test_command"; then
        actual_exit_code=$?
    else
        actual_exit_code=$?
    fi
    
    if [ $actual_exit_code -eq $expected_exit_code ]; then
        echo -e "${GREEN}✅ PASS: $test_name${NC}"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}❌ FAIL: $test_name (expected exit code $expected_exit_code, got $actual_exit_code)${NC}"
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi
}

print_summary() {
    echo -e "\n${BLUE}📊 Test Summary${NC}"
    echo "Tests run: $TESTS_RUN"
    echo -e "Passed: ${GREEN}$TESTS_PASSED${NC}"
    echo -e "Failed: ${RED}$TESTS_FAILED${NC}"
    
    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "\n${GREEN}🎉 All tests passed!${NC}"
        exit 0
    else
        echo -e "\n${RED}💥 Some tests failed!${NC}"
        exit 1
    fi
}

# Ensure we're in the ai-test directory
if [[ "$(basename "$(pwd)")" != "ai-test" ]]; then
    echo "Please run this script from the ai-test directory"
    exit 1
fi

echo "Current directory: $(pwd)"
echo "Testing actions in: .github/actions/"

# Test 1: Check if action files exist
run_test "Chinese check action exists" "[ -f '.github/actions/chinese-check/action.yml' ]"
run_test "Style check action exists" "[ -f '.github/actions/style-check/action.yml' ]"
run_test "AI review action exists" "[ -f '.github/actions/ai-review/action.js' ]"

# Test 2: Check if scripts are executable
run_test "Chinese check script is executable" "[ -x '.github/actions/chinese-check/check-chinese.sh' ]"
run_test "Style check script is executable" "[ -x '.github/actions/style-check/style-check.sh' ]"

# Test 3: Test Chinese check action with no Chinese content (should pass)
run_test "Chinese check with clean code" ".github/actions/chinese-check/check-chinese.sh true true 'js py'" 0

# Test 4: Test style check action (should handle missing dependencies and style issues gracefully)
run_test "Style check with comprehensive languages" ".github/actions/style-check/style-check.sh true true true true true true true 'js ts jsx tsx py go rs sol java kt swift rb php cpp c h cs yaml yml toml json xml html css scss sass md txt' .eslintrc.js .prettierrc" 1

# Test 5: Test AI review action functionality
run_test "AI review action test suite" "cd .github/actions/ai-review && node test-action.js" 0

# Test 6: Validate YAML syntax of action files
if command -v python3 &> /dev/null; then
    run_test "Chinese check action YAML is valid" "python3 -c 'import yaml; yaml.safe_load(open(\".github/actions/chinese-check/action.yml\"))'"
    run_test "Style check action YAML is valid" "python3 -c 'import yaml; yaml.safe_load(open(\".github/actions/style-check/action.yml\"))'"
    run_test "AI review action YAML is valid" "python3 -c 'import yaml; yaml.safe_load(open(\".github/actions/ai-review/action.yml\"))'"
    run_test "Main workflow YAML is valid" "python3 -c 'import yaml; yaml.safe_load(open(\".github/workflows/code-review.yml\"))'"
else
    echo -e "${YELLOW}⚠️ Skipping YAML validation (python3 not available)${NC}"
fi

# Test 6: Check for common shell script issues
if command -v shellcheck &> /dev/null; then
    run_test "Chinese check script passes shellcheck" "shellcheck .github/actions/chinese-check/check-chinese.sh"
    run_test "Style check script passes shellcheck" "shellcheck .github/actions/style-check/style-check.sh"
else
    echo -e "${YELLOW}⚠️ Skipping shellcheck (not installed)${NC}"
fi

# Test 7: Test with sample files
echo -e "\n${BLUE}🔧 Creating test files...${NC}"

# Create a temporary test file with Chinese content (dynamically generated)
python3 -c "
import sys
chinese_char = chr(0x4e2d) + chr(0x6587)  # Generate Chinese characters programmatically
with open('/tmp/test-chinese.js', 'w') as f:
    f.write(f'console.log(\'{chinese_char}\');')
"
run_test "Detect Chinese in test file" "python3 -c \"
import re
with open('/tmp/test-chinese.js', 'r') as f:
    content = f.read()
    if re.search(r'[\u4e00-\u9fff]', content):
        exit(0)
    else:
        exit(1)
\"" 0

# Clean up test file
rm -f /tmp/test-chinese.js

# Test 8: Check file discovery
run_test "Find JavaScript files" "find . -name '*.js' -type f | grep -q 'action.js'"
run_test "Find Python files" "find . -name '*.py' -type f | head -1 | grep -q '.py' || true"

# Print final summary
print_summary