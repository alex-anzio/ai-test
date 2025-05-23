# GitHub Actions for Code Quality

This directory contains custom GitHub Actions for automated code quality checks.

## Available Actions

### 1. Chinese Content Check (`chinese-check`)

Checks for Chinese characters in commit messages and code files to maintain internationalization standards.

#### Inputs

| Name | Description | Required | Default |
|------|-------------|----------|---------|
| `check-commits` | Whether to check commit messages for Chinese characters | No | `true` |
| `check-files` | Whether to check code files for Chinese characters | No | `true` |
| `file-patterns` | File patterns to check (space-separated extensions) | No | `js ts jsx tsx py java go rs cpp c h` |

#### Outputs

| Name | Description |
|------|-------------|
| `chinese-found` | Whether Chinese characters were found |
| `files-with-chinese` | List of files containing Chinese characters |
| `commit-messages-with-chinese` | List of commit messages containing Chinese characters |

#### Usage Example

```yaml
- name: Check for Chinese content
  uses: ./.github/actions/chinese-check
  with:
    check-commits: 'true'
    check-files: 'true'
    file-patterns: 'js ts py'
```

### 2. Style Check (`style-check`)

Performs comprehensive code style checks using various linters and formatters.

#### Inputs

| Name | Description | Required | Default |
|------|-------------|----------|---------|
| `check-javascript` | Whether to check JavaScript/TypeScript style | No | `true` |
| `check-python` | Whether to check Python style | No | `true` |
| `eslint-config` | ESLint configuration to use | No | `.eslintrc.js` |
| `prettier-config` | Prettier configuration to use | No | `.prettierrc` |

#### Outputs

| Name | Description |
|------|-------------|
| `style-issues-found` | Whether style issues were found |
| `eslint-result` | ESLint check result (`passed`, `failed`, `not_configured`, `skipped`) |
| `prettier-result` | Prettier check result (`passed`, `failed`, `not_configured`, `skipped`) |
| `python-style-result` | Python style check result (`passed`, `failed`, `no_files`, `skipped`) |

#### Usage Example

```yaml
- name: Run style checks
  uses: ./.github/actions/style-check
  with:
    check-javascript: 'true'
    check-python: 'true'
```

### 3. AI Review (`ai-review`)

Provides AI-powered code review using OpenAI's GPT models.

#### Inputs

| Name | Description | Required | Default |
|------|-------------|----------|---------|
| `github-token` | GitHub token for API access | Yes | - |
| `openai-api-key` | OpenAI API key | Yes | - |

#### Usage Example

```yaml
- name: AI Code Review
  uses: ./.github/actions/ai-review
  with:
    github-token: ${{ secrets.GITHUB_TOKEN }}
    openai-api-key: ${{ secrets.OPENAI_API_KEY }}
```

## Style Check Tools

### JavaScript/TypeScript
- **ESLint**: Code quality and style linting
- **Prettier**: Code formatting

### Python
- **Black**: Code formatting
- **isort**: Import sorting
- **flake8**: Code quality and style linting
- **mypy**: Type checking (if configured)

## Setting Up Dependencies

### For JavaScript/TypeScript Projects

Add to your `package.json`:

```json
{
  "devDependencies": {
    "eslint": "^8.0.0",
    "prettier": "^3.0.0",
    "@typescript-eslint/eslint-plugin": "^6.0.0",
    "@typescript-eslint/parser": "^6.0.0"
  }
}
```

### For Python Projects

The actions automatically install required tools:
- `black`
- `isort`
- `flake8`
- `mypy`

You can also add them to your `requirements-dev.txt`:

```txt
black>=23.0.0
isort>=5.12.0
flake8>=6.0.0
mypy>=1.0.0
```

## Configuration Files

### ESLint Configuration (`.eslintrc.js`)

```javascript
module.exports = {
  extends: ["eslint:recommended"],
  env: {
    node: true,
    es2022: true,
  },
  parserOptions: {
    ecmaVersion: 2022,
    sourceType: "module",
  },
};
```

### Prettier Configuration (`.prettierrc`)

```json
{
  "semi": true,
  "trailingComma": "es5",
  "singleQuote": true,
  "printWidth": 80,
  "tabWidth": 2
}
```

### Python Configuration (`pyproject.toml`)

```toml
[tool.black]
line-length = 88
target-version = ['py38']

[tool.isort]
profile = "black"

[tool.mypy]
python_version = "3.8"
warn_return_any = true
warn_unused_configs = true
```

## Integration Example

Here's a complete workflow example:

```yaml
name: Code Quality Check

on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main, develop]

jobs:
  chinese-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: ./.github/actions/chinese-check

  style-check:
    runs-on: ubuntu-latest
    needs: chinese-check
    steps:
      - uses: actions/checkout@v4
      - uses: ./.github/actions/style-check

  ai-review:
    runs-on: ubuntu-latest
    if: github.event_name == 'pull_request'
    steps:
      - uses: actions/checkout@v4
      - uses: ./.github/actions/ai-review
        with:
          github-token: ${{ secrets.GITHUB_TOKEN }}
          openai-api-key: ${{ secrets.OPENAI_API_KEY }}
```

## Troubleshooting

### Common Issues

1. **Chinese characters detected in ASCII files**: Check for hidden Unicode characters or encoding issues
2. **Style checks failing**: Ensure your code follows the configured style guides
3. **Missing dependencies**: Make sure all required tools are properly installed

### Debug Mode

Set `ACTIONS_STEP_DEBUG=true` in your repository secrets to enable detailed logging.