#!/bin/bash
set -e

# Comprehensive Code Style Check Script
# Usage: style-check.sh <check-javascript> <check-python> <check-go> <check-rust> <check-solidity> <check-yaml> <check-markdown> <file-patterns> <eslint-config> <prettier-config>

CHECK_JAVASCRIPT=${1:-true}
CHECK_PYTHON=${2:-true}
CHECK_GO=${3:-true}
CHECK_RUST=${4:-true}
CHECK_SOLIDITY=${5:-true}
CHECK_YAML=${6:-true}
CHECK_MARKDOWN=${7:-true}
FILE_PATTERNS=${8:-"js ts jsx tsx py go rs sol java kt swift rb php cpp c h cs yaml yml toml json xml html css scss sass md txt"}
ESLINT_CONFIG=${9:-.eslintrc.js}
PRETTIER_CONFIG=${10:-.prettierrc}

STYLE_ISSUES_FOUND=false
ESLINT_RESULT="skipped"
PRETTIER_RESULT="skipped"
PYTHON_STYLE_RESULT="skipped"
GO_STYLE_RESULT="skipped"
RUST_STYLE_RESULT="skipped"
SOLIDITY_STYLE_RESULT="skipped"
YAML_STYLE_RESULT="skipped"
MARKDOWN_STYLE_RESULT="skipped"

echo "🎨 Starting comprehensive code style check..."
echo "Check JavaScript/TypeScript: $CHECK_JAVASCRIPT"
echo "Check Python: $CHECK_PYTHON"
echo "Check Go: $CHECK_GO"
echo "Check Rust: $CHECK_RUST"
echo "Check Solidity: $CHECK_SOLIDITY"
echo "Check YAML/JSON: $CHECK_YAML"
echo "Check Markdown: $CHECK_MARKDOWN"
echo "File patterns: $FILE_PATTERNS"

# Function to find files by extension
find_files_by_extension() {
    local extensions="$1"
    local exclude_patterns="node_modules vendor .git __pycache__ .env.local dist build target .next .nuxt coverage .vscode .idea"
    
    # Build exclude arguments
    local exclude_args=""
    for pattern in $exclude_patterns; do
        exclude_args="$exclude_args -not -path './$pattern/*' -not -path '*/$pattern/*'"
    done
    
    # Build extension pattern
    local ext_pattern=""
    local first=true
    for ext in $extensions; do
        if [ "$first" = "true" ]; then
            ext_pattern="-name '*.$ext'"
            first=false
        else
            ext_pattern="$ext_pattern -o -name '*.$ext'"
        fi
    done
    
    eval "find . -type f \\( $ext_pattern \\) $exclude_args"
}

# JavaScript/TypeScript style checks
if [ "$CHECK_JAVASCRIPT" = "true" ]; then
    echo ""
    echo "📦 Checking JavaScript/TypeScript style..."
    
    JS_FILES=$(find_files_by_extension "js jsx ts tsx")
    
    if [ -n "$JS_FILES" ]; then
        echo "Found JavaScript/TypeScript files to check"
        
        if [ -f "package.json" ]; then
            # ESLint check
            if npm list eslint &>/dev/null; then
                echo "Running ESLint..."
                if npx eslint . --ext .js,.jsx,.ts,.tsx --format=compact; then
                    ESLINT_RESULT="passed"
                    echo "✅ ESLint check passed"
                else
                    ESLINT_RESULT="failed"
                    STYLE_ISSUES_FOUND=true
                    echo "❌ ESLint check failed"
                fi
            else
                echo "⚠️ ESLint not found in package.json"
                ESLINT_RESULT="not_configured"
            fi
            
            # Prettier check
            if npm list prettier &>/dev/null; then
                echo "Running Prettier..."
                if npx prettier --check "**/*.{js,jsx,ts,tsx,json,css,md}" 2>/dev/null; then
                    PRETTIER_RESULT="passed"
                    echo "✅ Prettier check passed"
                else
                    PRETTIER_RESULT="failed"
                    STYLE_ISSUES_FOUND=true
                    echo "❌ Prettier check failed"
                    echo "💡 Run 'npx prettier --write .' to fix formatting issues"
                fi
            else
                echo "⚠️ Prettier not found in package.json"
                PRETTIER_RESULT="not_configured"
            fi
        else
            echo "⚠️ No package.json found, skipping JavaScript tools"
        fi
    else
        echo "⚠️ No JavaScript/TypeScript files found"
        ESLINT_RESULT="no_files"
        PRETTIER_RESULT="no_files"
    fi
fi

# Python style checks
if [ "$CHECK_PYTHON" = "true" ]; then
    echo ""
    echo "🐍 Checking Python style..."
    
    PYTHON_FILES=$(find_files_by_extension "py")
    
    if [ -n "$PYTHON_FILES" ]; then
        echo "Found Python files to check"
        
        # Black format check
        echo "Checking Black formatting..."
        if command -v black &> /dev/null; then
            if black --check --diff . 2>/dev/null; then
                echo "✅ Black format check passed"
            else
                STYLE_ISSUES_FOUND=true
                echo "❌ Black format check failed"
                echo "💡 Run 'black .' to fix formatting issues"
            fi
        else
            echo "⚠️ Black not installed"
        fi
        
        # isort import sorting check
        echo "Checking import sorting..."
        if command -v isort &> /dev/null; then
            if isort --check-only --diff . 2>/dev/null; then
                echo "✅ Import sorting check passed"
            else
                STYLE_ISSUES_FOUND=true
                echo "❌ Import sorting check failed"
                echo "💡 Run 'isort .' to fix import order"
            fi
        else
            echo "⚠️ isort not installed"
        fi
        
        # flake8 code quality check
        echo "Checking code quality with flake8..."
        if command -v flake8 &> /dev/null; then
            if flake8 . --count --select=E9,F63,F7,F82 --show-source --statistics 2>/dev/null; then
                echo "✅ Critical flake8 checks passed"
            else
                STYLE_ISSUES_FOUND=true
                echo "❌ Critical flake8 issues found"
            fi
        else
            echo "⚠️ flake8 not installed"
        fi
        
        if [ "$STYLE_ISSUES_FOUND" = "true" ]; then
            PYTHON_STYLE_RESULT="failed"
        else
            PYTHON_STYLE_RESULT="passed"
        fi
    else
        echo "⚠️ No Python files found"
        PYTHON_STYLE_RESULT="no_files"
    fi
fi

# Go style checks
if [ "$CHECK_GO" = "true" ]; then
    echo ""
    echo "🔷 Checking Go style..."
    
    GO_FILES=$(find_files_by_extension "go")
    
    if [ -n "$GO_FILES" ]; then
        echo "Found Go files to check"
        
        if command -v go &> /dev/null; then
            # gofmt check
            echo "Checking Go formatting..."
            UNFORMATTED=$(gofmt -l . 2>/dev/null | grep -v vendor || true)
            if [ -z "$UNFORMATTED" ]; then
                echo "✅ Go formatting check passed"
            else
                STYLE_ISSUES_FOUND=true
                echo "❌ Go formatting check failed"
                echo "Unformatted files: $UNFORMATTED"
                echo "💡 Run 'gofmt -w .' to fix formatting issues"
            fi
            
            # go vet check
            echo "Running go vet..."
            if go vet ./... 2>/dev/null; then
                echo "✅ Go vet check passed"
            else
                STYLE_ISSUES_FOUND=true
                echo "❌ Go vet check failed"
            fi
            
            # golint check (if available)
            if command -v golint &> /dev/null; then
                echo "Running golint..."
                LINT_OUTPUT=$(golint ./... 2>/dev/null || true)
                if [ -z "$LINT_OUTPUT" ]; then
                    echo "✅ Golint check passed"
                else
                    echo "⚠️ Golint suggestions found:"
                    echo "$LINT_OUTPUT" | head -10
                fi
            fi
        else
            echo "⚠️ Go not installed"
        fi
        
        if [ "$STYLE_ISSUES_FOUND" = "true" ]; then
            GO_STYLE_RESULT="failed"
        else
            GO_STYLE_RESULT="passed"
        fi
    else
        echo "⚠️ No Go files found"
        GO_STYLE_RESULT="no_files"
    fi
fi

# Rust style checks
if [ "$CHECK_RUST" = "true" ]; then
    echo ""
    echo "🦀 Checking Rust style..."
    
    RUST_FILES=$(find_files_by_extension "rs")
    
    if [ -n "$RUST_FILES" ]; then
        echo "Found Rust files to check"
        
        if command -v rustc &> /dev/null; then
            # rustfmt check
            echo "Checking Rust formatting..."
            if command -v rustfmt &> /dev/null; then
                if rustfmt --check src/**/*.rs 2>/dev/null; then
                    echo "✅ Rust formatting check passed"
                else
                    STYLE_ISSUES_FOUND=true
                    echo "❌ Rust formatting check failed"
                    echo "💡 Run 'rustfmt src/**/*.rs' to fix formatting issues"
                fi
            else
                echo "⚠️ rustfmt not installed"
            fi
            
            # clippy check
            echo "Running clippy..."
            if command -v cargo &> /dev/null && [ -f "Cargo.toml" ]; then
                if cargo clippy -- -D warnings 2>/dev/null; then
                    echo "✅ Clippy check passed"
                else
                    STYLE_ISSUES_FOUND=true
                    echo "❌ Clippy check failed"
                fi
            else
                echo "⚠️ No Cargo.toml found or cargo not available"
            fi
        else
            echo "⚠️ Rust not installed"
        fi
        
        if [ "$STYLE_ISSUES_FOUND" = "true" ]; then
            RUST_STYLE_RESULT="failed"
        else
            RUST_STYLE_RESULT="passed"
        fi
    else
        echo "⚠️ No Rust files found"
        RUST_STYLE_RESULT="no_files"
    fi
fi

# Solidity style checks
if [ "$CHECK_SOLIDITY" = "true" ]; then
    echo ""
    echo "💎 Checking Solidity style..."
    
    SOL_FILES=$(find_files_by_extension "sol")
    
    if [ -n "$SOL_FILES" ]; then
        echo "Found Solidity files to check"
        
        # solhint check (if available)
        if command -v solhint &> /dev/null; then
            echo "Running solhint..."
            if solhint "contracts/**/*.sol" 2>/dev/null; then
                echo "✅ Solhint check passed"
            else
                STYLE_ISSUES_FOUND=true
                echo "❌ Solhint check failed"
            fi
        else
            echo "⚠️ solhint not installed"
        fi
        
        # prettier-plugin-solidity check (if available)
        if [ -f "package.json" ] && npm list prettier-plugin-solidity &>/dev/null; then
            echo "Running Prettier for Solidity..."
            if npx prettier --check "contracts/**/*.sol" 2>/dev/null; then
                echo "✅ Solidity formatting check passed"
            else
                STYLE_ISSUES_FOUND=true
                echo "❌ Solidity formatting check failed"
                echo "💡 Run 'npx prettier --write contracts/**/*.sol' to fix formatting"
            fi
        fi
        
        if [ "$STYLE_ISSUES_FOUND" = "true" ]; then
            SOLIDITY_STYLE_RESULT="failed"
        else
            SOLIDITY_STYLE_RESULT="passed"
        fi
    else
        echo "⚠️ No Solidity files found"
        SOLIDITY_STYLE_RESULT="no_files"
    fi
fi

# YAML/JSON style checks
if [ "$CHECK_YAML" = "true" ]; then
    echo ""
    echo "📄 Checking YAML/JSON style..."
    
    YAML_FILES=$(find_files_by_extension "yaml yml json")
    
    if [ -n "$YAML_FILES" ]; then
        echo "Found YAML/JSON files to check"
        
        # yamllint check
        if command -v yamllint &> /dev/null; then
            echo "Running yamllint..."
            if yamllint . 2>/dev/null; then
                echo "✅ YAML lint check passed"
            else
                STYLE_ISSUES_FOUND=true
                echo "❌ YAML lint check failed"
            fi
        else
            echo "⚠️ yamllint not installed"
        fi
        
        # JSON validation
        echo "Validating JSON files..."
        JSON_ERRORS=false
        for file in $(find . -name "*.json" -not -path "./node_modules/*" -not -path "./.git/*"); do
            if ! python3 -m json.tool "$file" > /dev/null 2>&1; then
                echo "❌ Invalid JSON: $file"
                JSON_ERRORS=true
                STYLE_ISSUES_FOUND=true
            fi
        done
        
        if [ "$JSON_ERRORS" = "false" ]; then
            echo "✅ JSON validation passed"
        fi
        
        if [ "$STYLE_ISSUES_FOUND" = "true" ]; then
            YAML_STYLE_RESULT="failed"
        else
            YAML_STYLE_RESULT="passed"
        fi
    else
        echo "⚠️ No YAML/JSON files found"
        YAML_STYLE_RESULT="no_files"
    fi
fi

# Markdown style checks
if [ "$CHECK_MARKDOWN" = "true" ]; then
    echo ""
    echo "📝 Checking Markdown style..."
    
    MD_FILES=$(find_files_by_extension "md")
    
    if [ -n "$MD_FILES" ]; then
        echo "Found Markdown files to check"
        
        # markdownlint check
        if command -v markdownlint &> /dev/null; then
            echo "Running markdownlint..."
            if markdownlint . 2>/dev/null; then
                echo "✅ Markdown lint check passed"
            else
                STYLE_ISSUES_FOUND=true
                echo "❌ Markdown lint check failed"
            fi
        else
            echo "⚠️ markdownlint not installed"
        fi
        
        # Check for basic markdown issues
        echo "Checking basic Markdown issues..."
        MD_ISSUES=false
        for file in $(find . -name "*.md" -not -path "./node_modules/*" -not -path "./.git/*"); do
            # Check for trailing spaces
            if grep -q '[[:space:]]$' "$file"; then
                echo "⚠️ Trailing spaces found in: $file"
                MD_ISSUES=true
            fi
            
            # Check for multiple blank lines
            if grep -Pzo '\n\n\n+' "$file" > /dev/null 2>&1; then
                echo "⚠️ Multiple consecutive blank lines in: $file"
                MD_ISSUES=true
            fi
        done
        
        if [ "$MD_ISSUES" = "false" ]; then
            echo "✅ Basic Markdown checks passed"
        fi
        
        if [ "$STYLE_ISSUES_FOUND" = "true" ]; then
            MARKDOWN_STYLE_RESULT="failed"
        else
            MARKDOWN_STYLE_RESULT="passed"
        fi
    else
        echo "⚠️ No Markdown files found"
        MARKDOWN_STYLE_RESULT="no_files"
    fi
fi

# Set outputs
if [ -n "$GITHUB_OUTPUT" ]; then
    echo "style-issues-found=$STYLE_ISSUES_FOUND" >> $GITHUB_OUTPUT
    echo "eslint-result=$ESLINT_RESULT" >> $GITHUB_OUTPUT
    echo "prettier-result=$PRETTIER_RESULT" >> $GITHUB_OUTPUT
    echo "python-style-result=$PYTHON_STYLE_RESULT" >> $GITHUB_OUTPUT
    echo "go-style-result=$GO_STYLE_RESULT" >> $GITHUB_OUTPUT
    echo "rust-style-result=$RUST_STYLE_RESULT" >> $GITHUB_OUTPUT
    echo "solidity-style-result=$SOLIDITY_STYLE_RESULT" >> $GITHUB_OUTPUT
    echo "yaml-style-result=$YAML_STYLE_RESULT" >> $GITHUB_OUTPUT
    echo "markdown-style-result=$MARKDOWN_STYLE_RESULT" >> $GITHUB_OUTPUT
else
    echo "GITHUB_OUTPUT not set, would output:"
    echo "style-issues-found=$STYLE_ISSUES_FOUND"
    echo "eslint-result=$ESLINT_RESULT"
    echo "prettier-result=$PRETTIER_RESULT"
    echo "python-style-result=$PYTHON_STYLE_RESULT"
    echo "go-style-result=$GO_STYLE_RESULT"
    echo "rust-style-result=$RUST_STYLE_RESULT"
    echo "solidity-style-result=$SOLIDITY_STYLE_RESULT"
    echo "yaml-style-result=$YAML_STYLE_RESULT"
    echo "markdown-style-result=$MARKDOWN_STYLE_RESULT"
fi

# Summary
echo ""
echo "🏁 Comprehensive style check completed"
echo "Issues found: $STYLE_ISSUES_FOUND"
echo "JavaScript/TypeScript - ESLint: $ESLINT_RESULT, Prettier: $PRETTIER_RESULT"
echo "Python: $PYTHON_STYLE_RESULT"
echo "Go: $GO_STYLE_RESULT"
echo "Rust: $RUST_STYLE_RESULT"
echo "Solidity: $SOLIDITY_STYLE_RESULT"
echo "YAML/JSON: $YAML_STYLE_RESULT"
echo "Markdown: $MARKDOWN_STYLE_RESULT"

if [ "$STYLE_ISSUES_FOUND" = "true" ]; then
    echo "❌ Style issues detected! Please fix the issues above."
    exit 1
else
    echo "✅ All style checks passed!"
    exit 0
fi