# This repository's settings. ./modules/repository has the rules every repository
# shares, and the default of each argument left out here.

module "blog" {
  source = "./modules/repository"

  name         = "gotofritz.github.io"
  description  = "My personal website"
  homepage_url = "https://gotofritz.net/"
  topics       = ["astrojs", "development"]

  # The checks a pull request waits for, by job name. Not "build" yet: the weekly
  # Hugo update opens its pull request with the workflow's own token, which starts
  # no checks, so it would wait for ever.
  required_checks = []
}

# The weekly Hugo update opens a pull request.
resource "github_workflow_repository_permissions" "this" {
  repository                       = "gotofritz.github.io"
  default_workflow_permissions     = "read"
  can_approve_pull_request_reviews = true
}
