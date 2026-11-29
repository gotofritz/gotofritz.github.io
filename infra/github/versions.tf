terraform {
  required_version = ">= 1.7"
  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
  }
}

# Auth: GITHUB_TOKEN env var, e.g. GITHUB_TOKEN=$(gh auth token) terraform apply
provider "github" {
  owner = var.owner
}
