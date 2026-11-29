# Shared repo settings: squash-only merges, auto-merge, branch cleanup, and
# Actions allowed to open PRs. Only these settings are managed; everything
# else (description, topics, features, pages) is left as it is on GitHub.

import {
  for_each = var.repositories
  to       = github_repository.this[each.key]
  id       = each.key
}

resource "github_repository" "this" {
  for_each = var.repositories

  name = each.key

  allow_auto_merge            = true
  allow_merge_commit          = false
  allow_rebase_merge          = false
  allow_squash_merge          = true
  allow_update_branch         = true
  delete_branch_on_merge      = true
  squash_merge_commit_title   = "PR_TITLE"
  squash_merge_commit_message = "BLANK"

  # Never delete a repo from here: removing it from the list only archives it.
  archive_on_destroy = true

  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      description, homepage_url, topics, visibility, is_template, template, pages,
      has_issues, has_projects, has_wiki, has_discussions,
      security_and_analysis,
    ]
  }
}

resource "github_workflow_repository_permissions" "this" {
  for_each = var.repositories

  repository                       = github_repository.this[each.key].name
  default_workflow_permissions     = "read"
  can_approve_pull_request_reviews = true
}
