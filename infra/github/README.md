# GitHub repo settings

Terraform for the repo settings the workflows rely on: auto-merge (used by `make mastodon`), squash-only merges, branch cleanup, and letting Actions open PRs (used by the weekly Hugo update).

```bash
cd infra/github
terraform init
GITHUB_TOKEN=$(gh auth token) terraform plan   # check the diff first
GITHUB_TOKEN=$(gh auth token) terraform apply
```

Existing repos are imported on first apply. To reuse, add repo names to `terraform.tfvars`, or copy this folder into another repo. State is local and gitignored.
