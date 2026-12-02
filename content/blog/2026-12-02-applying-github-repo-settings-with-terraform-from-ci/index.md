---
title: "Applying GitHub repo settings with Terraform from CI"
date: "2026-12-02T21:00:00Z"
draft: true

description: |-
  I keep my GitHub repository settings (merge rules, branch rulesets) in
  Terraform. For a long time nobody applied them. This is how to make a GitHub
  Actions workflow do it: a plan on every pull request, an apply on merge.

tags: ["terraform", "github"]
---

<!-- Seed only. Menu names in HCP Terraform and GitHub are from memory: check them before publishing. -->

## TL;DR

- Keep the settings in Terraform, in the repo itself.
- State needs a home that CI can reach. HCP Terraform's free tier does that job.
- The built-in `GITHUB_TOKEN` cannot change repo settings. You need your own token.
- Plan on pull requests, apply when the PR merges to `main`.
- Set the HCP workspace to **Local** execution mode, or it will fail in a confusing way.

## Why bother

- I had Terraform for the repo settings: squash merges only, a protected `main`, no `claude/*` branches.
- It was copied from another repo. In neither repo had anyone ever run it.
- Rules written in code but never applied are worse than no rules. They read as if they are live.
- Applying from my laptop works once. It does not stay applied, and it does not work from a cloud session.

## The two problems with CI

- **State.** Terraform remembers what it created in a state file. On a laptop that is a local file. A CI runner starts empty every run, so it would try to create everything again.
- **Credentials.** The `GITHUB_TOKEN` that Actions gives every job cannot change repo administration or rulesets.

## Set up HCP Terraform for the state

HCP Terraform is HashiCorp's hosted service (it used to be called Terraform Cloud). Here it only stores state.

1. Sign up at `app.terraform.io`. The free plan is enough for one repo.
2. Create an **organization**. The name is your `TF_CLOUD_ORGANIZATION`.
3. Create a **workspace**, type **CLI-driven workflow**. The name is your `TF_WORKSPACE`.
4. In the workspace, **Settings → General → Execution Mode**: choose **Custom → Local**.
5. Create an API token (account settings, Tokens). This becomes the `TF_API_TOKEN` secret.

Why Local: otherwise HCP runs Terraform on its own machines. They have no GitHub token, so the run fails. With Local, HCP stores the state and the GitHub runner does the work.

## Create the GitHub token

- Make a fine-grained personal access token.
- Limit it to the one repository.
- Give it **Administration: read and write**.
- Set an expiry, and put the date in a calendar. It will stop working one day.

## Put the settings in the repo

Variables hold the names, secrets hold the tokens. With `gh`:

```bash
gh variable set TF_CLOUD_ORGANIZATION --body "<org>"
gh variable set TF_WORKSPACE --body "<workspace>"
read -rs -p "HCP token: " T && gh secret set TF_API_TOKEN --body "$T"; unset T
read -rs -p "GitHub token: " T && gh secret set TF_GITHUB_TOKEN --body "$T"; unset T
```

The `read` lines keep the tokens out of your shell history. They show up in the repo under **Settings → Secrets and variables → Actions**. Secret values are never shown again.

## Point Terraform at HCP

An empty `cloud` block is enough. The organization and workspace come from environment variables, so nothing about your account is committed.

```hcl
terraform {
  cloud {}
}
```

## The workflow

- On a pull request that touches `terraform/`: format check, init, validate, plan. The plan goes in the run summary.
- On a push to `main`: apply.
- One run at a time, and never cancel a running apply.

The shape of it:

```yaml
on:
  pull_request:
    paths: ["terraform/**"]
  push:
    branches: [main]
    paths: ["terraform/**"]

concurrency:
  group: terraform-github
  cancel-in-progress: false

env:
  TF_CLOUD_ORGANIZATION: ${{ vars.TF_CLOUD_ORGANIZATION }}
  TF_WORKSPACE: ${{ vars.TF_WORKSPACE }}
  GITHUB_TOKEN: ${{ secrets.TF_GITHUB_TOKEN }}
```

The full file is in [the griot pull request](https://github.com/gotofritz/griot/pull/16).

## Gotchas

- **The first run fails until the setup exists.** Mine died at `terraform init` with `"organization" must be set ... TF_CLOUD_ORGANIZATION`. The variables were empty. Expected, but the message is not friendly.
- **A failed step can hide the real error.** My "show the plan" step failed because there was no plan file. Make that step tolerate a missing file.
- **Fork pull requests get no secrets**, so they cannot plan. Skip them.
- **The first apply adopts what exists.** An `import` block per existing resource makes the plan show changes instead of creations.
- **A protected `main` blocks you too.** Once the ruleset is on, even the owner cannot push to `main`. Everything goes through a PR. That is the point.
- **Pin a lock file.** Commit `.terraform.lock.hcl` so CI and your laptop use the same provider version.

## What I would still check

- That the `plan` output on the PR matches what I expect, before the first merge.
- That the rulesets show up in the repo settings after the first apply.
