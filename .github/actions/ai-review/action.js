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

    // 获取 PR 信息
    const { context } = github;
    const pr = context.payload.pull_request;

    if (!pr) {
      core.setFailed("This action only works on pull requests");
      return;
    }

    // 获取文件变更
    const files = await octokit.rest.pulls.listFiles({
      owner: context.repo.owner,
      repo: context.repo.repo,
      pull_number: pr.number,
    });

    // 过滤代码文件
    const codeFiles = files.data.filter(
      (file) =>
        /\.(js|ts|jsx|tsx|py|java|go|rs|cpp|c|h)$/.test(file.filename) &&
        file.status !== "removed",
    );

    for (const file of codeFiles.slice(0, 5)) {
      // 限制文件数量
      if (file.patch) {
        const prompt = `
请审查以下代码变更，重点关注：
1. 代码质量和最佳实践
2. 潜在的 bug 或安全问题
3. 性能优化建议
4. 代码可读性和维护性

文件: ${file.filename}
变更内容:
${file.patch}

请提供具体的建议和改进意见。
        `;

        const completion = await openai.chat.completions.create({
          model: "gpt-4",
          messages: [
            {
              role: "system",
              content: "你是一个专业的代码审查员，请提供建设性的代码审查意见。",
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

        // 发布审查评论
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
