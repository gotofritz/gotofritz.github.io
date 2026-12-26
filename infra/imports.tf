# What the repository already had on GitHub, adopted into Terraform's state by
# the first apply. After that, these blocks do nothing and can go.

import {
  to = module.blog.github_repository.this
  id = "gotofritz.github.io"
}

import {
  to = module.blog.github_branch_default.this
  id = "gotofritz.github.io"
}

import {
  to = module.blog.github_repository_ruleset.default_branch
  id = "gotofritz.github.io:11099856"
}

import {
  to = github_workflow_repository_permissions.this
  id = "gotofritz.github.io"
}
