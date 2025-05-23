#!/bin/bash
set -e

# Code Style Check Script
# Usage: style-check.sh <check-javascript> <check-python> <eslint-config> <prettier-config>

CHECK_JAVASCRIPT=${1:-true}
CHECK_PYTHON=${2:-true}
ESLINT_CONFIG=${3:-.eslintrc.js}
PRETTIER_CONFIG=${4:-.prettierrc}

STYLE_ISSUES_FOUND=false
ESLINT_RESULT="skipped"
PRETTIER_RESULT="skipped"
PYTHON_STYLE_RESULT="skipped"

echo "🎨 Starting code style check..."
echo "Check JavaScript: $CHECK_JAVASCRIPT"
echo "Check Python: $CHECK_PYTHON"

# JavaScript/TypeScript style checks
if [ "$CHECK_JAVASCRIPT" = "true" ]; then
    echo ""
    echo "📦 Checking JavaScript/TypeScript style..."
    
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
            echo "⚠️ ESLint not found in package.json, skipping"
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
            echo "⚠️ Prettier not found in package.json, skipping"
            PRETTIER_RESULT="not_configured"
        fi
    else
        echo "⚠️ No package.json found, skipping JavaScript checks"
    fi
fi

# Python style checks
if [ "$CHECK_PYTHON" = "true" ]; then
    echo ""
    echo "🐍 Checking Python style..."
    
    # Find Python files
    PYTHON_FILES=$(find . -name "*.py" -not -path "./.git/*" -not -path "./venv/*" -not -path "./.venv/*" -not -path "./env/*" | head -20)
    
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
            echo "⚠️ Black not installed, skipping format check"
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
            echo "⚠️ isort not installed, skipping import check"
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
            
            # Additional flake8 checks (non-critical)
            echo "Running additional flake8 checks..."
            flake8 . --count --exit-zero --max-complexity=10 --max-line-length=127 --statistics 2>/dev/null || true
        else
            echo "⚠️ flake8 not installed, skipping quality check"
        fi
        
        # mypy type checking (if configured)
        if command -v mypy &> /dev/null && [ -f "mypy.ini" -o -f ".mypy.ini" -o -f "pyproject.toml" ]; then
            echo "Running mypy type checking..."
            if mypy . 2>/dev/null; then
                echo "✅ Type checking passed"
            else
                echo "⚠️ Type checking issues found (non-critical)"
            fi
        fi
        
        if [ "$STYLE_ISSUES_FOUND" = "true" ]; then
            PYTHON_STYLE_RESULT="failed"
        else
            PYTHON_STYLE_RESULT="passed"
        fi
    else
        echo "⚠️ No Python files found, skipping Python checks"
        PYTHON_STYLE_RESULT="no_files"
    fi
fi

# Set outputs
if [ -n "$GITHUB_OUTPUT" ]; then
    echo "style-issues-found=$STYLE_ISSUES_FOUND" >> $GITHUB_OUTPUT
    echo "eslint-result=$ESLINT_RESULT" >> $GITHUB_OUTPUT
    echo "prettier-result=$PRETTIER_RESULT" >> $GITHUB_OUTPUT
    echo "python-style-result=$PYTHON_STYLE_RESULT" >> $GITHUB_OUTPUT
else
    echo "GITHUB_OUTPUT not set, would output:"
    echo "style-issues-found=$STYLE_ISSUES_FOUND"
    echo "eslint-result=$ESLINT_RESULT"
    echo "prettier-result=$PRETTIER_RESULT"
    echo "python-style-result=$PYTHON_STYLE_RESULT"
fi

# Summary
echo ""
echo "🏁 Style check completed"
echo "Issues found: $STYLE_ISSUES_FOUND"
echo "ESLint: $ESLINT_RESULT"
echo "Prettier: $PRETTIER_RESULT"
echo "Python: $PYTHON_STYLE_RESULT"

if [ "$STYLE_ISSUES_FOUND" = "true" ]; then
    echo "❌ Style issues detected! Please fix the issues above."
    exit 1
else
    echo "✅ All style checks passed!"
    exit 0
fi