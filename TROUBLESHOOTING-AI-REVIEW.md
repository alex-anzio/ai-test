# AI Review Troubleshooting Guide

## 🔍 Common Issues & Solutions

### Issue 1: AI Review Job Skipped

**Symptoms:**
- AI review job shows as "skipped" in GitHub Actions
- No AI review comment appears on PR

**Possible Causes & Solutions:**

#### 1. Dependency Job Failure
**Problem:** Previous jobs (chinese-check, style-check) failed
**Solution:** 
```yaml
# Make AI review independent
ai-code-review:
  if: github.event_name == 'pull_request'
  # Remove: needs: [chinese-check, style-check]
```

#### 2. Event Type Mismatch
**Problem:** Workflow triggered by push instead of PR
**Check:** Verify the event in GitHub Actions logs
**Solution:** Ensure you're creating an actual Pull Request, not just pushing to main branch

#### 3. Branch Protection
**Problem:** Workflow doesn't run on certain branches
**Check:** Repository Settings → Branches → Branch protection rules
**Solution:** Ensure workflow permissions allow PR events

### Issue 2: Missing OpenAI API Key

**Symptoms:**
- Job runs but fails with authentication error
- "No OpenAI API key provided" message

**Solutions:**
1. **Add API Key to Secrets:**
   - Go to Repository Settings → Secrets and variables → Actions
   - Add secret named `OPENAI_API_KEY`
   - Use your actual OpenAI API key

2. **Verify Secret Name:**
   ```yaml
   openai-api-key: ${{ secrets.OPENAI_API_KEY }}
   # Ensure exact case match
   ```

3. **Test API Key:**
   ```bash
   curl -H "Authorization: Bearer YOUR_API_KEY" \
        https://api.openai.com/v1/models
   ```

### Issue 3: Action File Not Found

**Symptoms:**
- Error: "Can't find action.yml"
- Action fails to load

**Solutions:**
1. **Check File Structure:**
   ```
   .github/
   └── actions/
       └── ai-review/
           ├── action.yml
           ├── action.js
           └── package.json
   ```

2. **Verify action.yml exists:**
   ```yaml
   name: 'AI Code Review'
   description: 'AI-powered code review'
   runs:
     using: 'node20'
     main: 'action.js'
   ```

3. **Check file permissions:**
   ```bash
   ls -la .github/actions/ai-review/
   ```

### Issue 4: Node.js Dependencies Missing

**Symptoms:**
- "Cannot find module" errors
- Action fails during dependency loading

**Solutions:**
1. **Check package.json:**
   ```json
   {
     "dependencies": {
       "@actions/core": "^1.10.1",
       "@actions/github": "^6.0.0",
       "openai": "^4.28.4"
     }
   }
   ```

2. **Install dependencies locally:**
   ```bash
   cd .github/actions/ai-review
   npm install
   ```

### Issue 5: GitHub Token Permissions

**Symptoms:**
- Permission denied errors
- Cannot post comments

**Solutions:**
1. **Check workflow permissions:**
   ```yaml
   permissions:
     contents: read
     pull-requests: write
     issues: write
   ```

2. **Verify token scope:**
   - Use `${{ secrets.GITHUB_TOKEN }}` (automatic)
   - Or create PAT with proper scopes

### Issue 6: OpenAI Rate Limits

**Symptoms:**
- "Rate limit exceeded" errors
- API quota warnings

**Solutions:**
1. **Reduce file limits:**
   ```yaml
   max-files: '5'  # Reduce from default 10
   ```

2. **Use cheaper model:**
   ```yaml
   model: 'gpt-3.5-turbo'  # Instead of gpt-4
   ```

3. **Check OpenAI usage:**
   - Visit OpenAI dashboard
   - Monitor API usage and billing

## 🧪 Debug Steps

### Step 1: Enable Debug Mode
Add to repository secrets:
```
ACTIONS_STEP_DEBUG=true
```

### Step 2: Check Workflow Syntax
```bash
# Validate YAML syntax
python3 -c "import yaml; yaml.safe_load(open('.github/workflows/code-review.yml'))"
```

### Step 3: Test Action Locally
```bash
cd .github/actions/ai-review
node test-action.js
```

### Step 4: Verify PR Context
Check if workflow runs on PR events:
```yaml
on:
  pull_request:
    types: [opened, synchronize, reopened]
```

### Step 5: Monitor Action Logs
1. Go to GitHub Actions tab
2. Click on failed/skipped workflow
3. Expand job logs
4. Look for specific error messages

## 📋 Checklist Before Creating PR

- [ ] OpenAI API key added to repository secrets
- [ ] Workflow file syntax is valid
- [ ] Action files exist in correct structure
- [ ] Dependencies installed in action directory
- [ ] GitHub token has required permissions
- [ ] Creating actual PR (not just push)
- [ ] PR has file changes in supported formats

## 🔧 Quick Fixes

### Force AI Review to Run
```yaml
# Remove dependencies to run independently
ai-code-review:
  if: github.event_name == 'pull_request'
  # Comment out: needs: [chinese-check, style-check]
```

### Fallback Without OpenAI
The action now includes fallback logic:
- Runs basic review if no OpenAI key
- Posts error message instead of failing
- Always provides some feedback

### Minimal Working Configuration
```yaml
ai-code-review:
  runs-on: ubuntu-latest
  if: github.event_name == 'pull_request'
  steps:
    - uses: actions/checkout@v4
    - uses: ./.github/actions/ai-review
      with:
        github-token: ${{ secrets.GITHUB_TOKEN }}
        openai-api-key: ${{ secrets.OPENAI_API_KEY }}
```

## 📞 Getting Help

1. **Check Action Logs:** Look for specific error messages
2. **Verify Secrets:** Ensure API keys are correctly set
3. **Test Components:** Use provided test scripts
4. **Review Permissions:** Check repository and token permissions
5. **Enable Debug:** Use debug mode for detailed logging

## 🎯 Expected Behavior

**Successful Run:**
1. Job shows "AI Code Review & PR Summary"
2. Checkout step completes
3. AI review step processes files
4. Review comment posted to PR
5. Job completes with success status

**Failure Indicators:**
- Red X next to job name
- Error messages in logs
- No review comment on PR
- Job marked as "skipped"

Remember: The action now includes fallback logic, so even without OpenAI, it should provide basic review feedback rather than failing completely.