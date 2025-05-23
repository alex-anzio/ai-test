// .github/actions/ai-review/action.js
const core = require('@actions/core');
const github = require('@actions/github');
const { OpenAI } = require('openai');

async function run() {
  try {
    const token = core.getInput('github-token');
    const openaiKey = core.getInput('openai-api-key');
    const model = core.getInput('model') || 'gpt-4';
    const maxFiles = parseInt(core.getInput('max-files')) || 20;
    const includeSummary = core.getInput('include-summary') === 'true';
    const includeFileReviews = core.getInput('include-file-reviews') === 'true';
    const reviewScope = core.getInput('review-scope') || 'changed-lines';
    const filePatterns =
      core.getInput('file-patterns') ||
      'js ts jsx tsx py go rs sol java kt swift rb php cpp c h cs yaml yml json md';

    const octokit = github.getOctokit(token);
    
    // Check if OpenAI key is available
    let openai = null;
    let useAI = false;
    if (openaiKey && openaiKey.trim() !== '') {
      try {
        openai = new OpenAI({ apiKey: openaiKey });
        useAI = true;
        console.log('🤖 OpenAI integration enabled');
      } catch (error) {
        console.log('⚠️ OpenAI setup failed, falling back to basic review');
        useAI = false;
      }
    } else {
      console.log('⚠️ No OpenAI API key provided, using basic review');
      useAI = false;
    }

    const { context } = github;
    const pr = context.payload.pull_request;

    if (!pr) {
      core.setFailed('This action only works on pull requests');
      return;
    }

    console.log(`🤖 Starting ${useAI ? 'AI-powered' : 'basic'} review for PR #${pr.number}`);

    // Get PR details
    const prDetails = await octokit.rest.pulls.get({
      owner: context.repo.owner,
      repo: context.repo.repo,
      pull_number: pr.number,
    });

    // Get file changes
    const files = await octokit.rest.pulls.listFiles({
      owner: context.repo.owner,
      repo: context.repo.repo,
      pull_number: pr.number,
    });

    // Filter files based on patterns and exclude removed files
    const extensions = filePatterns
      .split(' ')
      .map((ext) => `\\.${ext}$`)
      .join('|');
    const pattern = new RegExp(`(${extensions})`);

    const reviewFiles = files.data
      .filter(
        (file) =>
          pattern.test(file.filename) && file.status !== 'removed' && file.patch // Only files with actual changes
      )
      .slice(0, maxFiles);

    console.log(`📁 Found ${reviewFiles.length} files to review`);

    // Generate reviews based on available capabilities
    let prSummary = '';
    const fileReviews = [];
    
    if (useAI && openai) {
      // AI-powered review
      if (includeSummary) {
        prSummary = await generatePRSummary(
          openai,
          model,
          prDetails.data,
          reviewFiles
        );
      }

      if (includeFileReviews && reviewFiles.length > 0) {
        for (const file of reviewFiles) {
          const review = await generateFileReview(
            openai,
            model,
            file,
            reviewScope
          );
          if (review) {
            fileReviews.push({
              filename: file.filename,
              review: review,
              additions: file.additions,
              deletions: file.deletions,
              changes: file.changes,
            });
          }
        }
      }
    } else {
      // Fallback basic review
      if (includeSummary) {
        prSummary = generateBasicPRSummary(prDetails.data, reviewFiles);
      }
      
      if (includeFileReviews && reviewFiles.length > 0) {
        for (const file of reviewFiles) {
          const review = generateBasicFileReview(file);
          if (review) {
            fileReviews.push({
              filename: file.filename,
              review: review,
              additions: file.additions,
              deletions: file.deletions,
              changes: file.changes,
            });
          }
        }
      }
    }

    // Combine all reviews into a comprehensive report
    const fullReview = generateFullReview(
      prSummary,
      fileReviews,
      prDetails.data,
      useAI
    );

    // Post the review
    await octokit.rest.pulls.createReview({
      owner: context.repo.owner,
      repo: context.repo.repo,
      pull_number: pr.number,
      body: fullReview,
      event: 'COMMENT',
    });

    // Set outputs
    core.setOutput('review-posted', 'true');
    core.setOutput('files-reviewed', reviewFiles.length.toString());
    core.setOutput('summary-generated', includeSummary.toString());

    console.log(`✅ ${useAI ? 'AI' : 'Basic'} review completed successfully`);
  } catch (error) {
    console.error('❌ Review failed:', error);
    
    // Try to post a basic error review instead of failing completely
    try {
      const { context } = github;
      const pr = context.payload.pull_request;
      if (pr) {
        const token = core.getInput('github-token');
        const octokit = github.getOctokit(token);
        
        await octokit.rest.pulls.createReview({
          owner: context.repo.owner,
          repo: context.repo.repo,
          pull_number: pr.number,
          body: `# ⚠️ Review Service Error\n\nThe automated review service encountered an error:\n\`\`\`\n${error.message}\n\`\`\`\n\nPlease review this PR manually.`,
          event: 'COMMENT',
        });
        
        core.setOutput('review-posted', 'true');
        core.setOutput('files-reviewed', '0');
        core.setOutput('summary-generated', 'false');
      }
    } catch (fallbackError) {
      console.error('❌ Fallback review also failed:', fallbackError);
    }
    
    // Don't fail the action completely, just log the error
    core.warning(`Review service error: ${error.message}`);
  }
}

function generateBasicPRSummary(prData, files) {
  const totalAdditions = files.reduce((sum, f) => sum + f.additions, 0);
  const totalDeletions = files.reduce((sum, f) => sum + f.deletions, 0);
  
  return `**Purpose**: ${prData.title}

**Changes Summary**:
- Files modified: ${files.length}
- Lines added: +${totalAdditions}
- Lines deleted: -${totalDeletions}

**Files modified**:
${files.map(f => `- \`${f.filename}\` (+${f.additions}/-${f.deletions})`).join('\n')}

**Recommendations**:
- Please ensure all changes have been tested
- Verify that documentation is updated if needed
- Consider the impact on existing functionality`;
}

function generateBasicFileReview(file) {
  const language = getLanguageFromFilename(file.filename);
  
  let review = `**File Type**: ${language}\n`;
  review += `**Change Summary**: Modified file with ${file.additions} additions and ${file.deletions} deletions\n\n`;
  
  // Basic analysis based on file patterns
  if (file.filename.includes('test') || file.filename.includes('spec')) {
    review += '✅ **Test File**: Good practice to include tests with changes\n';
  }
  
  if (file.additions > 100) {
    review += '⚠️ **Large Change**: Consider breaking large changes into smaller PRs\n';
  }
  
  if (file.filename.includes('config') || file.filename.endsWith('.json') || file.filename.endsWith('.yaml')) {
    review += '🔧 **Configuration**: Verify configuration changes are documented\n';
  }
  
  review += '\n**General Recommendations**:\n';
  review += '- Ensure code follows project style guidelines\n';
  review += '- Add appropriate error handling\n';
  review += '- Consider performance implications\n';
  review += '- Update documentation if needed';
  
  return review;
}

async function generatePRSummary(openai, model, prData, files) {
  const filesList = files
    .map((f) => `- ${f.filename} (+${f.additions}/-${f.deletions})`)
    .join('\n');

  const prompt = `
Analyze this Pull Request and provide a comprehensive summary:

**PR Information:**
- Title: ${prData.title}
- Description: ${prData.body || 'No description provided'}
- Author: ${prData.user.login}
- Files changed: ${files.length}
- Total additions: ${files.reduce((sum, f) => sum + f.additions, 0)}
- Total deletions: ${files.reduce((sum, f) => sum + f.deletions, 0)}

**Files modified:**
${filesList}

Please provide:
1. **Purpose and Scope**: What this PR aims to achieve
2. **Impact Assessment**: Areas of the codebase affected
3. **Risk Analysis**: Potential risks or concerns
4. **Testing Recommendations**: What should be tested
5. **Deployment Considerations**: Any special deployment notes

Keep it concise but comprehensive.
`;

  try {
    const completion = await openai.chat.completions.create({
      model: model,
      messages: [
        {
          role: 'system',
          content:
            'You are a senior software engineer reviewing a pull request. Provide thoughtful, actionable analysis focusing on code quality, architecture, and business impact.',
        },
        {
          role: 'user',
          content: prompt,
        },
      ],
      max_tokens: 1500,
      temperature: 0.3,
    });

    return completion.choices[0].message.content;
  } catch (error) {
    console.error('Error generating PR summary:', error);
    return '';
  }
}

async function generateFileReview(openai, model, file, scope) {
  if (!file.patch) return null;

  // Determine review focus based on scope
  let analysisPrompt = '';
  switch (scope) {
    case 'full-file':
      analysisPrompt = 'Review the entire file context and changes';
      break;
    case 'context':
      analysisPrompt = 'Review the changes with surrounding context';
      break;
    case 'changed-lines':
    default:
      analysisPrompt = 'Focus primarily on the changed lines';
      break;
  }

  const prompt = `
${analysisPrompt} for this file:

**File: ${file.filename}**
**Status: ${file.status}**
**Changes: +${file.additions}/-${file.deletions}**

\`\`\`diff
${file.patch}
\`\`\`

Provide a focused review covering:
1. **Code Quality**: Style, readability, maintainability
2. **Logic & Correctness**: Potential bugs or logic issues
3. **Security**: Security implications or vulnerabilities
4. **Performance**: Performance considerations
5. **Best Practices**: Language/framework specific recommendations

If the changes look good, say so briefly. Focus on actionable feedback.
`;

  try {
    const completion = await openai.chat.completions.create({
      model: model,
      messages: [
        {
          role: 'system',
          content: `You are an expert code reviewer specializing in ${getLanguageFromFilename(file.filename)}. Provide constructive, specific feedback. Be concise but thorough.`,
        },
        {
          role: 'user',
          content: prompt,
        },
      ],
      max_tokens: 800,
      temperature: 0.2,
    });

    return completion.choices[0].message.content;
  } catch (error) {
    console.error(`Error reviewing file ${file.filename}:`, error);
    return null;
  }
}

function generateFullReview(prSummary, fileReviews, prData, useAI) {
  const timestamp = new Date().toISOString();

  let review = `# ${useAI ? '🤖 AI' : '🔧 Automated'} Code Review\n\n`;
  review += `**PR #${prData.number}**: ${prData.title}\n`;
  review += `**Author**: @${prData.user.login}\n`;
  review += `**Review Date**: ${timestamp}\n\n`;

  // Add PR summary
  if (prSummary) {
    review += `## 📋 Pull Request Summary\n\n${prSummary}\n\n`;
  }

  // Add file reviews
  if (fileReviews.length > 0) {
    review += `## 📁 File-by-File Analysis\n\n`;

    for (const fileReview of fileReviews) {
      review += `### \`${fileReview.filename}\`\n`;
      review += `*Changes: +${fileReview.additions}/-${fileReview.deletions}*\n\n`;
      review += `${fileReview.review}\n\n`;
      review += `---\n\n`;
    }
  }

  // Add basic overall assessment for non-AI reviews
  if (!useAI) {
    const totalChanges = fileReviews.reduce((sum, f) => sum + f.additions + f.deletions, 0);
    let assessment = '## 🎯 Overall Assessment\n\n';
    
    if (totalChanges < 50) {
      assessment += '**Change Size**: Small - Low risk\n';
    } else if (totalChanges < 200) {
      assessment += '**Change Size**: Medium - Review carefully\n';
    } else {
      assessment += '**Change Size**: Large - Consider breaking into smaller PRs\n';
    }
    
    assessment += `**Files Modified**: ${fileReviews.length}\n`;
    assessment += '**Recommendation**: Manual review recommended\n\n';
    assessment += '**Action Items**:\n';
    assessment += '- Verify all changes are tested\n';
    assessment += '- Check for potential breaking changes\n';
    assessment += '- Ensure documentation is updated\n';
    
    review += assessment + '\n';
  }

  // Add footer
  review += `---\n`;
  review += `*${useAI ? '🤖 This review was generated automatically by AI' : '🔧 This is a basic automated review'}. Please use your judgment and expertise when interpreting these suggestions.*\n`;
  review += `*📊 Reviewed ${fileReviews.length} files${useAI ? ' using AI analysis' : ' using basic rules'}*`;

  return review;
}

function getLanguageFromFilename(filename) {
  const extension = filename.split('.').pop().toLowerCase();
  const languageMap = {
    js: 'JavaScript',
    jsx: 'React/JavaScript',
    ts: 'TypeScript',
    tsx: 'React/TypeScript',
    py: 'Python',
    go: 'Go',
    rs: 'Rust',
    sol: 'Solidity',
    java: 'Java',
    kt: 'Kotlin',
    swift: 'Swift',
    rb: 'Ruby',
    php: 'PHP',
    cpp: 'C++',
    c: 'C',
    h: 'C/C++',
    cs: 'C#',
    yaml: 'YAML',
    yml: 'YAML',
    json: 'JSON',
    md: 'Markdown',
  };

  return languageMap[extension] || 'General';
}

run();
