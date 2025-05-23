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
    const openai = new OpenAI({ apiKey: openaiKey });

    const { context } = github;
    const pr = context.payload.pull_request;

    if (!pr) {
      core.setFailed('This action only works on pull requests');
      return;
    }

    console.log(`🤖 Starting AI review for PR #${pr.number}`);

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

    // Generate PR summary if requested
    let prSummary = '';
    if (includeSummary) {
      prSummary = await generatePRSummary(
        openai,
        model,
        prDetails.data,
        reviewFiles
      );
    }

    // Generate individual file reviews if requested
    const fileReviews = [];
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

    // Combine all reviews into a comprehensive report
    const fullReview = await generateFullReview(
      openai,
      model,
      prSummary,
      fileReviews,
      prDetails.data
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

    console.log(`✅ AI review completed successfully`);
  } catch (error) {
    console.error('❌ AI review failed:', error);
    core.setFailed(error.message);
  }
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

async function generateFullReview(
  openai,
  model,
  prSummary,
  fileReviews,
  prData
) {
  const timestamp = new Date().toISOString();

  let review = `# 🤖 AI Code Review\n\n`;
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

  // Generate overall assessment
  const overallPrompt = `
Based on this pull request analysis, provide a brief overall assessment:

**PR Title**: ${prData.title}
**Files Reviewed**: ${fileReviews.length}
**Total Changes**: +${fileReviews.reduce((sum, f) => sum + f.additions, 0)}/-${fileReviews.reduce((sum, f) => sum + f.deletions, 0)}

**Summary**: ${prSummary ? 'Generated' : 'Not generated'}
**Individual Reviews**: ${fileReviews.length > 0 ? 'Completed' : 'None'}

Provide:
1. **Overall Quality Score** (1-10)
2. **Merge Recommendation** (Ready/Needs Work/Major Issues)
3. **Key Action Items** (if any)
4. **Commendations** (what was done well)

Keep it brief and actionable.
`;

  try {
    const completion = await openai.chat.completions.create({
      model: model,
      messages: [
        {
          role: 'system',
          content:
            'You are a technical lead providing final assessment on a pull request. Be decisive but fair.',
        },
        {
          role: 'user',
          content: overallPrompt,
        },
      ],
      max_tokens: 500,
      temperature: 0.3,
    });

    review += `## 🎯 Overall Assessment\n\n${completion.choices[0].message.content}\n\n`;
  } catch (error) {
    console.error('Error generating overall assessment:', error);
  }

  // Add footer
  review += `---\n`;
  review += `*🤖 This review was generated automatically by AI. Please use your judgment and expertise when interpreting these suggestions.*\n`;
  review += `*📊 Reviewed ${fileReviews.length} files using ${model}*`;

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
