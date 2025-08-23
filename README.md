# AI Test Project

A comprehensive code quality automation project with GitHub Actions for automated code review, style checking, and internationalization compliance.

## 🚀 Features

- **🔍 Chinese Content Detection**: Automatically detect and prevent Chinese characters in code and commit messages
- **🎨 Code Style Enforcement**: Multi-language style checking with ESLint, Prettier, Black, and flake8
- **🤖 AI Code Review**: Automated code review using OpenAI GPT models
- **📊 Comprehensive Reporting**: Detailed summary reports with actionable insights
- **🔧 Modular Actions**: Reusable GitHub Actions for easy integration

## 📁 Project Structure

```
ai-test/
├── .github/
│   ├── actions/
│   │   ├── chinese-check/           # Chinese content detection action
│   │   │   ├── action.yml
│   │   │   └── check-chinese.sh
│   │   ├── style-check/             # Code style checking action
│   │   │   ├── action.yml
│   │   │   └── style-check.sh
│   │   ├── ai-review/               # AI code review action
│   │   │   └── action.js
│   │   ├── README.md                # Actions documentation
│   │   └── test-actions.sh          # Local testing script
│   └── workflows/
│       └── code-review.yml          # Main workflow
├── main.py                          # Sample Python code
└── README.md                        # This file
```

## 🛠️ Quick Start

### 1. Setup Repository

Clone and set up the repository:

```bash
git clone <repository-url>
cd ai-test
```

### 2. Configure Secrets (Optional)

**For AI review functionality, add these secrets to your repository:**

- `OPENAI_API_KEY`: Your OpenAI API key for comprehensive AI code reviews and PR analysis

**AI Review Features:**
- Automatic PR summary generation with impact analysis
- File-by-file code quality assessment
- Security vulnerability detection
- Performance optimization recommendations
- Overall merge recommendation with quality scoring

### 3. Test Locally

Run the test suite to verify everything works:

```bash
chmod +x .github/actions/test-actions.sh
.github/actions/test-actions.sh
```

### 4. Customize Configuration

Edit `.github/workflows/code-review.yml` to customize:

- File patterns to check
- Enable/disable specific checks
- Adjust style checking rules

## 📋 Workflow Jobs

### 1. Chinese Content Check

Ensures code internationalization by detecting Chinese characters:

- ✅ Scans commit messages
- ✅ Checks code files (configurable extensions)
- ✅ Provides detailed reports of violations

### 2. Code Style Check

Multi-language style enforcement:

**JavaScript/TypeScript:**
- ESLint for code quality
- Prettier for formatting

**Python:**
- Black for code formatting
- isort for import sorting
- flake8 for code quality
- mypy for type checking (if configured)

### 3. AI Code Review & PR Summary

Comprehensive AI-powered code review with PR analysis:

- 🤖 Generates detailed PR summaries with impact analysis
- 🔍 File-by-file code quality review with specific recommendations
- 📊 Overall assessment with merge recommendations and quality scoring
- 🎯 Risk analysis and testing recommendations
- 💡 Security, performance, and best practice suggestions
- 📝 Automated comprehensive review comments

### 4. Summary Report

Generates comprehensive reports:

- 📊 Job status overview
- 🔍 Detailed failure analysis
- 📈 Actionable recommendations

## 🎯 Usage Examples

### Basic Workflow Integration

```yaml
name: Code Quality Check

on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main, develop]

jobs:
  quality-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: ./.github/actions/chinese-check
      - uses: ./.github/actions/style-check
```

### Custom Configuration

```yaml
- name: Check Chinese content
  uses: ./.github/actions/chinese-check
  with:
    check-commits: 'true'
    check-files: 'true'
    file-patterns: 'js ts py java'

- name: Style check
  uses: ./.github/actions/style-check
  with:
    check-javascript: 'true'
    check-python: 'false'
```

## 🔧 Development Setup

### Prerequisites

- Python 3.8+
- Node.js 18+ (for JavaScript projects)
- Git

### Installing Dependencies

**For Python development:**
```bash
pip install black isort flake8 mypy
```

**For JavaScript development:**
```bash
npm install --save-dev eslint prettier @typescript-eslint/eslint-plugin
```

### Configuration Files

Create these configuration files in your project root:

**`.eslintrc.js`**
```javascript
module.exports = {
  extends: ["eslint:recommended"],
  env: { node: true, es2022: true },
  parserOptions: { ecmaVersion: 2022, sourceType: "module" }
};
```

**`.prettierrc`**
```json
{
  "semi": true,
  "trailingComma": "es5",
  "singleQuote": true,
  "printWidth": 80
}
```

**`pyproject.toml`**
```toml
[tool.black]
line-length = 88
target-version = ['py38']

[tool.isort]
profile = "black"
```

## 🧪 Testing

### Local Testing

Run the comprehensive test suite:

```bash
.github/actions/test-actions.sh
```

### Manual Testing

Test individual actions:

```bash
# Test Chinese detection
.github/actions/chinese-check/check-chinese.sh true true "js py"

# Test style checking
.github/actions/style-check/style-check.sh true true
```

### Test Coverage

- ✅ Action file existence
- ✅ Script executability
- ✅ YAML syntax validation
- ✅ Chinese character detection
- ✅ File discovery
- ✅ Error handling

## 📖 Documentation

- [Actions Documentation](.github/actions/README.md) - Detailed documentation for each action
- [Contributing Guidelines](#contributing) - How to contribute to this project

## 🚨 Troubleshooting

### Common Issues

**Chinese characters detected in clean files:**
- Check for hidden Unicode characters
- Verify file encoding (should be UTF-8)
- Review grep/regex compatibility

**Style checks failing:**
- Ensure configuration files exist
- Check tool installation
- Verify file permissions

**AI review not working:**
- Verify `OPENAI_API_KEY` secret is set and has sufficient quota
- Check GitHub token has pull-requests write permissions
- Ensure PR has actual file changes in supported formats
- Monitor OpenAI API usage and rate limits
- Check repository secrets configuration

### Debug Mode

Enable debug logging by setting `ACTIONS_STEP_DEBUG=true` in repository secrets.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Make your changes
4. Run tests: `.github/actions/test-actions.sh`
5. Commit your changes: `git commit -m 'Add amazing feature'`
6. Push to the branch: `git push origin feature/amazing-feature`
7. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🙏 Acknowledgments

- OpenAI for providing GPT API for code reviews
- GitHub for the Actions platform
- The open-source community for the various linting tools

## 📞 Support

For questions and support:

- 📝 Open an issue for bug reports or feature requests
- 💬 Start a discussion for general questions
- 📧 Contact the maintainers for security issues

---

**Made with ❤️ by the AI Test Team**