# AI Code Review Action

Comprehensive AI-powered code review with PR summary and detailed file analysis using OpenAI GPT models.

## Features

- **PR Summary Generation**: Automatic analysis of pull request scope, impact, and purpose
- **File-by-File Review**: Detailed code quality analysis for each changed file
- **Multi-Language Support**: Supports 15+ programming languages and configuration files
- **Risk Assessment**: Identifies potential security issues, bugs, and performance concerns
- **Actionable Recommendations**: Provides specific, implementable suggestions
- **Overall Assessment**: Merge recommendation with quality scoring

## Usage

### Basic Usage

```yaml
- name: AI Code Review
  uses: ./.github/actions/ai-review
  with:
    github-token: ${{ secrets.GITHUB_TOKEN }}
    openai-api-key: ${{ secrets.OPENAI_API_KEY }}
```

### Advanced Configuration

```yaml
- name: Comprehensive AI Review
  uses: ./.github/actions/ai-review
  with:
    github-token: ${{ secrets.GITHUB_TOKEN }}
    openai-api-key: ${{ secrets.OPENAI_API_KEY }}
    model: 'gpt-4'
    max-files: '15'
    include-summary: 'true'
    include-file-reviews: 'true'
    review-scope: 'changed-lines'
    file-patterns: 'js ts jsx tsx py go rs sol java kt swift rb php cpp c h cs yaml yml json md'
```

## Inputs

| Name | Description | Required | Default |
|------|-------------|----------|---------|
| `github-token` | GitHub token for API access | Yes | - |
| `openai-api-key` | OpenAI API key for AI analysis | Yes | - |
| `model` | OpenAI model to use | No | `gpt-4` |
| `max-files` | Maximum number of files to review | No | `10` |
| `include-summary` | Whether to include PR summary | No | `true` |
| `include-file-reviews` | Whether to include individual file reviews | No | `true` |
| `review-scope` | Scope of review (`changed-lines`, `full-file`, `context`) | No | `changed-lines` |
| `file-patterns` | File patterns to review (space-separated extensions) | No | `js ts jsx tsx py go rs sol java kt swift rb php cpp c h cs yaml yml json md` |

## Outputs

| Name | Description |
|------|-------------|
| `review-posted` | Whether review was successfully posted |
| `files-reviewed` | Number of files reviewed |
| `summary-generated` | Whether PR summary was generated |

## Review Components

### 1. PR Summary
- **Purpose and Scope**: Analysis of what the PR aims to achieve
- **Impact Assessment**: Areas of codebase affected
- **Risk Analysis**: Potential risks or concerns
- **Testing Recommendations**: Suggested testing strategies
- **Deployment Considerations**: Special deployment notes

### 2. File-by-File Analysis
For each modified file:
- **Code Quality**: Style, readability, maintainability assessment
- **Logic & Correctness**: Potential bugs or logic issues
- **Security**: Security implications or vulnerabilities
- **Performance**: Performance considerations and optimizations
- **Best Practices**: Language-specific recommendations

### 3. Overall Assessment
- **Quality Score**: 1-10 rating based on comprehensive analysis
- **Merge Recommendation**: Ready/Needs Work/Major Issues
- **Key Action Items**: Priority improvements needed
- **Commendations**: Recognition of good practices

## Supported Languages

| Language | Extensions | Specialized Analysis |
|----------|------------|---------------------|
| JavaScript/TypeScript | `.js`, `.jsx`, `.ts`, `.tsx` | React patterns, async/await, ESLint rules |
| Python | `.py` | PEP 8, security, imports, type hints |
| Go | `.go` | Goroutines, error handling, idioms |
| Rust | `.rs` | Memory safety, ownership, performance |
| Solidity | `.sol` | Smart contract security, gas optimization |
| Java | `.java` | OOP patterns, Spring Boot, performance |
| Kotlin | `.kt` | Android patterns, coroutines |
| Swift | `.swift` | iOS patterns, optionals, protocols |
| Ruby | `.rb` | Rails patterns, idioms |
| PHP | `.php` | Security, Laravel patterns |
| C/C++ | `.c`, `.cpp`, `.h` | Memory management, performance |
| C# | `.cs` | .NET patterns, LINQ |
| YAML/JSON | `.yaml`, `.yml`, `.json` | Syntax, structure validation |
| Markdown | `.md` | Documentation quality, formatting |

## Review Scope Options

### `changed-lines` (Default)
- Focuses on modified lines and immediate context
- Fastest review with targeted feedback
- Best for incremental changes

### `full-file`
- Reviews entire files that were modified
- Comprehensive analysis including unchanged code
- Better for understanding overall file quality

### `context`
- Reviews changes with extended surrounding context
- Balanced approach between speed and comprehensiveness
- Good for understanding change impact

## Example Review Output

```markdown
# 🤖 AI Code Review

**PR #123**: Add user authentication service
**Author**: @developer
**Review Date**: 2024-12-19T10:30:00Z

## 📋 Pull Request Summary

**Purpose and Scope**: This PR introduces a comprehensive user authentication service with JWT token management, password hashing, and session handling.

**Impact Assessment**: 
- New authentication module affects user login flow
- Database schema changes for user sessions
- Security middleware updates across API endpoints

**Risk Analysis**: 
- Medium risk: New authentication logic requires thorough testing
- Consider rate limiting for login attempts
- Ensure proper token expiration handling

## 📁 File-by-File Analysis

### `src/auth/authService.js`
*Changes: +89/-12*

**Code Quality**: ✅ Well-structured with clear separation of concerns
**Security**: ⚠️ Consider adding rate limiting for failed login attempts
**Performance**: ✅ Efficient token generation and validation
**Recommendations**: 
- Add input validation for email format
- Consider using bcrypt cost factor of 12 for better security

### `src/middleware/auth.js`
*Changes: +34/-5*

**Code Quality**: ✅ Clean middleware implementation
**Logic & Correctness**: ✅ Proper error handling and token verification
**Best Practices**: ✅ Follows Express.js middleware patterns

## 🎯 Overall Assessment

**Overall Quality Score**: 8/10
**Merge Recommendation**: Ready with minor improvements
**Key Action Items**:
1. Add rate limiting for authentication endpoints
2. Implement comprehensive input validation
3. Add unit tests for edge cases

**Commendations**:
- Excellent error handling throughout
- Clear documentation and comments
- Proper security practices with JWT

---
*🤖 This review was generated automatically by AI. Please use your judgment and expertise when interpreting these suggestions.*
*📊 Reviewed 3 files using gpt-4*
```

## Setup Requirements

### 1. GitHub Token
The action requires a GitHub token with appropriate permissions:
- `contents: read`
- `pull-requests: write`
- `issues: write`

### 2. OpenAI API Key
Add your OpenAI API key as a repository secret:
1. Go to repository Settings → Secrets and variables → Actions
2. Add `OPENAI_API_KEY` with your API key
3. Ensure sufficient API quota for your usage

### 3. Model Selection
Recommended models by use case:
- **gpt-4**: Best quality, comprehensive analysis (recommended)
- **gpt-4-turbo**: Faster with good quality
- **gpt-3.5-turbo**: Budget-friendly option

## Best Practices

### 1. File Limits
- Keep `max-files` reasonable (10-15) to avoid API limits
- Large PRs may be automatically skipped or truncated

### 2. Review Scope
- Use `changed-lines` for most cases
- Use `full-file` for architectural reviews
- Use `context` for complex logic changes

### 3. File Patterns
- Customize patterns to focus on critical file types
- Exclude generated files and dependencies
- Include configuration files for deployment reviews

### 4. Cost Management
- Monitor OpenAI usage and costs
- Consider using cheaper models for development branches
- Implement file size limits for very large changes

## Troubleshooting

### Common Issues

**No review posted**
- Check OpenAI API key is valid and has quota
- Verify GitHub token has required permissions
- Ensure PR has actual file changes

**Review quality issues**
- Try different models (gpt-4 vs gpt-3.5-turbo)
- Adjust review scope for better context
- Check file patterns include relevant files

**API rate limits**
- Reduce max-files or review frequency
- Implement delays between API calls
- Monitor OpenAI usage dashboard

### Debug Mode
Enable debug logging by setting repository secret:
```
ACTIONS_STEP_DEBUG=true
```

## Security Considerations

- OpenAI API key should be stored as a repository secret
- Review output may contain sensitive code - ensure proper access controls
- Consider data privacy when using external AI services
- API keys are not logged but code content is sent to OpenAI

## Contributing

To improve the AI review action:
1. Test with various programming languages
2. Provide feedback on review quality
3. Suggest additional analysis patterns
4. Report issues with specific file types