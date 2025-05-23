// .github/actions/ai-review/action.js
const core = require("@actions/core");
const github = require("@actions/github");
const { OpenAI } = require("openai");

async function run() {
  try {
    const token = core.getInput("github-token");
    const openaiKey = core.getInput("openai-api-key");
    const octokit = github.getOctokit(token);

    const openai = new OpenAI({
      apiKey: openaiKey,
    });

    // Get PR information
    const { context } = github;
    const pr = context.payload.pull_request;

    if (!pr) {
      core.setFailed("This action only works on pull requests");
      return;
    }

    // Get file changes
    const files = await octokit.rest.pulls.listFiles({
      owner: context.repo.owner,
      repo: context.repo.repo,
      pull_number: pr.number,
    });

    // Filter code files
    const codeFiles = files.data.filter(
      (file) =>
        /\.(js|ts|jsx|tsx|py|java|go|rs|cpp|c|h)$/.test(file.filename) &&
        file.status !== "removed",
    );

    for (const file of codeFiles.slice(0, 5)) {
      // Limit number of files
      if (file.patch) {
        const prompt = `
Please review the following code changes, focusing on:
1. Code quality and best practices
2. Potential bugs or security issues
3. Performance optimization suggestions
4. Code readability and maintainability

File: ${file.filename}
Changes:
${file.patch}

Please provide specific suggestions and improvement recommendations.
        `;

        const completion = await openai.chat.completions.create({
          model: "gpt-4",
          messages: [
            {
              role: "system",
              content: "You are a professional code reviewer, please provide constructive code review feedback.",
            },
            {
              role: "user",
              content: prompt,
            },
          ],
          max_tokens: 1000,
          temperature: 0.3,
        });

        const review = completion.choices[0].message.content;

        // Post review comment
        await octokit.rest.pulls.createReviewComment({
          owner: context.repo.owner,
          repo: context.repo.repo,
          pull_number: pr.number,
          body: `## 🤖 AI Code Review - ${file.filename}\n\n${review}`,
          commit_id: pr.head.sha,
          path: file.filename,
          line: 1,
        });
      }
    }
  } catch (error) {
    core.setFailed(error.message);
  }
}

run();
