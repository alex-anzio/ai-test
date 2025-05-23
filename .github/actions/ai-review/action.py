#!/usr/bin/env python3
"""
AI Code Review Action - Python Implementation
Provides comprehensive AI-powered code review with PR summary and recommendations
"""

import os
import sys
import json
import re
import traceback
from typing import List, Dict, Any, Optional
from datetime import datetime

try:
    import requests
    from github import Github
    import openai
except ImportError as e:
    print(f"❌ Missing required dependency: {e}")
    print("Installing required packages...")
    os.system("pip install requests PyGithub openai")
    import requests
    from github import Github
    import openai


class AIReviewAction:
    def __init__(self):
        self.github_token = os.getenv('INPUT_GITHUB_TOKEN')
        self.openai_api_key = os.getenv('INPUT_OPENAI_API_KEY', '').strip()
        self.model = os.getenv('INPUT_MODEL', 'gpt-4')
        self.max_files = int(os.getenv('INPUT_MAX_FILES', '10'))
        self.include_summary = os.getenv('INPUT_INCLUDE_SUMMARY', 'true').lower() == 'true'
        self.include_file_reviews = os.getenv('INPUT_INCLUDE_FILE_REVIEWS', 'true').lower() == 'true'
        self.review_scope = os.getenv('INPUT_REVIEW_SCOPE', 'changed-lines')
        self.file_patterns = os.getenv('INPUT_FILE_PATTERNS', 'js ts jsx tsx py go rs sol java kt swift rb php cpp c h cs yaml yml json md').split()
        
        # GitHub context
        self.github_repository = os.getenv('GITHUB_REPOSITORY', '')
        self.github_event_name = os.getenv('GITHUB_EVENT_NAME', '')
        self.github_event_path = os.getenv('GITHUB_EVENT_PATH', '')
        
        # Initialize GitHub client
        if not self.github_token:
            raise ValueError("GitHub token is required")
        
        self.github = Github(self.github_token)
        
        # Initialize OpenAI client if available
        self.use_ai = bool(self.openai_api_key)
        if self.use_ai:
            try:
                openai.api_key = self.openai_api_key
                print("🤖 OpenAI integration enabled")
            except Exception as e:
                print(f"⚠️ OpenAI setup failed: {e}")
                self.use_ai = False
        else:
            print("⚠️ No OpenAI API key provided, using basic review")
    
    def get_pr_context(self) -> Dict[str, Any]:
        """Get PR context from GitHub event"""
        try:
            with open(self.github_event_path, 'r') as f:
                event_data = json.load(f)
            
            if 'pull_request' not in event_data:
                raise ValueError("This action only works on pull requests")
            
            pr_data = event_data['pull_request']
            
            return {
                'number': pr_data['number'],
                'title': pr_data['title'],
                'body': pr_data.get('body', ''),
                'author': pr_data['user']['login'],
                'head_sha': pr_data['head']['sha'],
                'base_sha': pr_data['base']['sha']
            }
        except Exception as e:
            raise ValueError(f"Failed to get PR context: {e}")
    
    def get_pr_files(self, pr_number: int) -> List[Dict[str, Any]]:
        """Get changed files in the PR"""
        try:
            repo = self.github.get_repo(self.github_repository)
            pr = repo.get_pull(pr_number)
            
            files = []
            for file in pr.get_files():
                # Filter by file patterns
                if any(file.filename.endswith(f'.{ext}') for ext in self.file_patterns):
                    if file.status != 'removed' and file.patch:
                        files.append({
                            'filename': file.filename,
                            'status': file.status,
                            'additions': file.additions,
                            'deletions': file.deletions,
                            'changes': file.changes,
                            'patch': file.patch
                        })
            
            return files[:self.max_files]
        except Exception as e:
            print(f"❌ Error getting PR files: {e}")
            return []
    
    def generate_pr_summary(self, pr_context: Dict[str, Any], files: List[Dict[str, Any]]) -> str:
        """Generate PR summary"""
        if self.use_ai:
            return self._generate_ai_pr_summary(pr_context, files)
        else:
            return self._generate_basic_pr_summary(pr_context, files)
    
    def _generate_ai_pr_summary(self, pr_context: Dict[str, Any], files: List[Dict[str, Any]]) -> str:
        """Generate AI-powered PR summary"""
        try:
            files_list = '\n'.join([f"- {f['filename']} (+{f['additions']}/-{f['deletions']})" for f in files])
            total_additions = sum(f['additions'] for f in files)
            total_deletions = sum(f['deletions'] for f in files)
            
            prompt = f"""
Analyze this Pull Request and provide a comprehensive summary:

**PR Information:**
- Title: {pr_context['title']}
- Description: {pr_context['body'] or 'No description provided'}
- Author: {pr_context['author']}
- Files changed: {len(files)}
- Total additions: {total_additions}
- Total deletions: {total_deletions}

**Files modified:**
{files_list}

Please provide:
1. **Purpose and Scope**: What this PR aims to achieve
2. **Impact Assessment**: Areas of the codebase affected
3. **Risk Analysis**: Potential risks or concerns
4. **Testing Recommendations**: What should be tested
5. **Deployment Considerations**: Any special deployment notes

Keep it concise but comprehensive.
"""

            response = openai.ChatCompletion.create(
                model=self.model,
                messages=[
                    {
                        "role": "system",
                        "content": "You are a senior software engineer reviewing a pull request. Provide thoughtful, actionable analysis focusing on code quality, architecture, and business impact."
                    },
                    {
                        "role": "user",
                        "content": prompt
                    }
                ],
                max_tokens=1500,
                temperature=0.3
            )
            
            return response.choices[0].message.content.strip()
        except Exception as e:
            print(f"❌ Error generating AI PR summary: {e}")
            return self._generate_basic_pr_summary(pr_context, files)
    
    def _generate_basic_pr_summary(self, pr_context: Dict[str, Any], files: List[Dict[str, Any]]) -> str:
        """Generate basic PR summary without AI"""
        total_additions = sum(f['additions'] for f in files)
        total_deletions = sum(f['deletions'] for f in files)
        
        summary = f"""**Purpose**: {pr_context['title']}

**Changes Summary**:
- Files modified: {len(files)}
- Lines added: +{total_additions}
- Lines deleted: -{total_deletions}

**Files modified**:
{chr(10).join([f"- `{f['filename']}` (+{f['additions']}/-{f['deletions']})" for f in files])}

**Recommendations**:
- Please ensure all changes have been tested
- Verify that documentation is updated if needed
- Consider the impact on existing functionality"""
        
        return summary
    
    def generate_file_review(self, file_data: Dict[str, Any]) -> str:
        """Generate review for a single file"""
        if self.use_ai:
            return self._generate_ai_file_review(file_data)
        else:
            return self._generate_basic_file_review(file_data)
    
    def _generate_ai_file_review(self, file_data: Dict[str, Any]) -> str:
        """Generate AI-powered file review"""
        try:
            language = self._get_language_from_filename(file_data['filename'])
            
            analysis_prompt = {
                'changed-lines': 'Focus primarily on the changed lines',
                'full-file': 'Review the entire file context and changes',
                'context': 'Review the changes with surrounding context'
            }.get(self.review_scope, 'Focus primarily on the changed lines')
            
            prompt = f"""
{analysis_prompt} for this file:

**File: {file_data['filename']}**
**Status: {file_data['status']}**
**Changes: +{file_data['additions']}/-{file_data['deletions']}**

```diff
{file_data['patch']}
```

Provide a focused review covering:
1. **Code Quality**: Style, readability, maintainability
2. **Logic & Correctness**: Potential bugs or logic issues
3. **Security**: Security implications or vulnerabilities
4. **Performance**: Performance considerations
5. **Best Practices**: Language/framework specific recommendations

If the changes look good, say so briefly. Focus on actionable feedback.
"""

            response = openai.ChatCompletion.create(
                model=self.model,
                messages=[
                    {
                        "role": "system",
                        "content": f"You are an expert code reviewer specializing in {language}. Provide constructive, specific feedback. Be concise but thorough."
                    },
                    {
                        "role": "user",
                        "content": prompt
                    }
                ],
                max_tokens=800,
                temperature=0.2
            )
            
            return response.choices[0].message.content.strip()
        except Exception as e:
            print(f"❌ Error generating AI file review for {file_data['filename']}: {e}")
            return self._generate_basic_file_review(file_data)
    
    def _generate_basic_file_review(self, file_data: Dict[str, Any]) -> str:
        """Generate basic file review without AI"""
        language = self._get_language_from_filename(file_data['filename'])
        
        review = f"**File Type**: {language}\n"
        review += f"**Change Summary**: Modified file with {file_data['additions']} additions and {file_data['deletions']} deletions\n\n"
        
        # Basic analysis based on file patterns
        if 'test' in file_data['filename'] or 'spec' in file_data['filename']:
            review += '✅ **Test File**: Good practice to include tests with changes\n'
        
        if file_data['additions'] > 100:
            review += '⚠️ **Large Change**: Consider breaking large changes into smaller PRs\n'
        
        if 'config' in file_data['filename'] or file_data['filename'].endswith('.json') or file_data['filename'].endswith('.yaml'):
            review += '🔧 **Configuration**: Verify configuration changes are documented\n'
        
        review += '\n**General Recommendations**:\n'
        review += '- Ensure code follows project style guidelines\n'
        review += '- Add appropriate error handling\n'
        review += '- Consider performance implications\n'
        review += '- Update documentation if needed'
        
        return review
    
    def _get_language_from_filename(self, filename: str) -> str:
        """Get programming language from filename"""
        extension = filename.split('.')[-1].lower()
        language_map = {
            'js': 'JavaScript',
            'jsx': 'React/JavaScript',
            'ts': 'TypeScript',
            'tsx': 'React/TypeScript',
            'py': 'Python',
            'go': 'Go',
            'rs': 'Rust',
            'sol': 'Solidity',
            'java': 'Java',
            'kt': 'Kotlin',
            'swift': 'Swift',
            'rb': 'Ruby',
            'php': 'PHP',
            'cpp': 'C++',
            'c': 'C',
            'h': 'C/C++',
            'cs': 'C#',
            'yaml': 'YAML',
            'yml': 'YAML',
            'json': 'JSON',
            'md': 'Markdown'
        }
        return language_map.get(extension, 'General')
    
    def generate_full_review(self, pr_context: Dict[str, Any], pr_summary: str, file_reviews: List[Dict[str, Any]]) -> str:
        """Generate complete review combining all components"""
        timestamp = datetime.utcnow().isoformat() + 'Z'
        
        review = f"# {'🤖 AI' if self.use_ai else '🔧 Automated'} Code Review\n\n"
        review += f"**PR #{pr_context['number']}**: {pr_context['title']}\n"
        review += f"**Author**: @{pr_context['author']}\n"
        review += f"**Review Date**: {timestamp}\n\n"
        
        # Add PR summary
        if pr_summary:
            review += f"## 📋 Pull Request Summary\n\n{pr_summary}\n\n"
        
        # Add file reviews
        if file_reviews:
            review += "## 📁 File-by-File Analysis\n\n"
            
            for file_review in file_reviews:
                review += f"### `{file_review['filename']}`\n"
                review += f"*Changes: +{file_review['additions']}/-{file_review['deletions']}*\n\n"
                review += f"{file_review['review']}\n\n"
                review += "---\n\n"
        
        # Add overall assessment for basic reviews
        if not self.use_ai:
            total_changes = sum(fr['additions'] + fr['deletions'] for fr in file_reviews)
            assessment = "## 🎯 Overall Assessment\n\n"
            
            if total_changes < 50:
                assessment += "**Change Size**: Small - Low risk\n"
            elif total_changes < 200:
                assessment += "**Change Size**: Medium - Review carefully\n"
            else:
                assessment += "**Change Size**: Large - Consider breaking into smaller PRs\n"
            
            assessment += f"**Files Modified**: {len(file_reviews)}\n"
            assessment += "**Recommendation**: Manual review recommended\n\n"
            assessment += "**Action Items**:\n"
            assessment += "- Verify all changes are tested\n"
            assessment += "- Check for potential breaking changes\n"
            assessment += "- Ensure documentation is updated\n"
            
            review += assessment + "\n"
        
        # Add footer
        review += "---\n"
        review += f"*{'🤖 This review was generated automatically by AI' if self.use_ai else '🔧 This is a basic automated review'}. Please use your judgment and expertise when interpreting these suggestions.*\n"
        review += f"*📊 Reviewed {len(file_reviews)} files{' using AI analysis' if self.use_ai else ' using basic rules'}*"
        
        return review
    
    def post_review(self, pr_number: int, review_content: str) -> bool:
        """Post review to PR"""
        try:
            repo = self.github.get_repo(self.github_repository)
            pr = repo.get_pull(pr_number)
            
            pr.create_review(
                body=review_content,
                event='COMMENT'
            )
            
            return True
        except Exception as e:
            print(f"❌ Error posting review: {e}")
            return False
    
    def post_error_review(self, pr_number: int, error_message: str) -> bool:
        """Post error review when something goes wrong"""
        try:
            error_review = f"""# ⚠️ Review Service Error

The automated review service encountered an error:
```
{error_message}
```

Please review this PR manually."""
            
            return self.post_review(pr_number, error_review)
        except Exception as e:
            print(f"❌ Error posting error review: {e}")
            return False
    
    def set_output(self, name: str, value: str):
        """Set GitHub Actions output"""
        with open(os.environ['GITHUB_OUTPUT'], 'a') as f:
            f.write(f"{name}={value}\n")
    
    def run(self):
        """Main execution function"""
        try:
            print(f"🤖 Starting {'AI-powered' if self.use_ai else 'basic'} review")
            
            # Get PR context
            pr_context = self.get_pr_context()
            pr_number = pr_context['number']
            
            print(f"📋 Processing PR #{pr_number}: {pr_context['title']}")
            
            # Get changed files
            files = self.get_pr_files(pr_number)
            print(f"📁 Found {len(files)} files to review")
            
            if not files:
                print("⚠️ No supported files found in PR")
                self.set_output('review-posted', 'false')
                self.set_output('files-reviewed', '0')
                self.set_output('summary-generated', 'false')
                return
            
            # Generate reviews
            pr_summary = ""
            if self.include_summary:
                print("📝 Generating PR summary...")
                pr_summary = self.generate_pr_summary(pr_context, files)
            
            file_reviews = []
            if self.include_file_reviews:
                print("🔍 Generating file reviews...")
                for file_data in files:
                    review = self.generate_file_review(file_data)
                    if review:
                        file_reviews.append({
                            'filename': file_data['filename'],
                            'additions': file_data['additions'],
                            'deletions': file_data['deletions'],
                            'review': review
                        })
            
            # Generate and post full review
            print("📤 Posting review...")
            full_review = self.generate_full_review(pr_context, pr_summary, file_reviews)
            
            success = self.post_review(pr_number, full_review)
            
            # Set outputs
            self.set_output('review-posted', 'true' if success else 'false')
            self.set_output('files-reviewed', str(len(file_reviews)))
            self.set_output('summary-generated', str(self.include_summary).lower())
            
            print(f"✅ {'AI' if self.use_ai else 'Basic'} review completed successfully")
            
        except Exception as e:
            error_msg = f"Review failed: {str(e)}"
            print(f"❌ {error_msg}")
            
            # Try to post error review
            try:
                pr_context = self.get_pr_context()
                self.post_error_review(pr_context['number'], str(e))
                self.set_output('review-posted', 'true')
                self.set_output('files-reviewed', '0')
                self.set_output('summary-generated', 'false')
            except:
                self.set_output('review-posted', 'false')
                self.set_output('files-reviewed', '0')
                self.set_output('summary-generated', 'false')
            
            # Don't fail the action completely
            print(f"⚠️ Warning: {error_msg}")
            sys.exit(0)  # Exit with success to not fail the workflow


if __name__ == "__main__":
    action = AIReviewAction()
    action.run()