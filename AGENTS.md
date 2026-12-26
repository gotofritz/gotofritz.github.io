# AGENTS.md

Personal Hugo blog. Theme is a customised copy in `themes/hugo-bearblog` (not a submodule, edit freely). Deploys to GitHub Pages on push to `main`. Run `make` to list commands.

## Default skills

Load these at the start of every session, without being asked:

- `caveman` (`.claude/skills/caveman/SKILL.md`) for chat replies.
- `ponytail` (`.claude/skills/ponytail/SKILL.md`) for any code, config or workflow change.

Caveman never applies to post text: write those in normal prose. Other vendored skills are listed in `.claude/skills/VENDORED.md`.

## Posts

- One post per PR. Do not mix posts with other changes.
- Create posts with `make post TITLE="..."` (long form) or `make til TITLE="..."` (TIL, today I learned; titled "TIL: <TITLE>"). Never by hand.
- Every post is a dated page bundle, `content/blog/YYYY-MM-DD-slug/index.md`, with a `date:` and a random `feature.png`. The make targets do all three. `make image` regenerates the image.
- Long form: a `description` intro, then `## TL;DR` and short `##` sections.
- TIL: frontmatter only. The `description` is the whole TIL; no body. Tag `til`.
- You are seeding, not finishing. Write short, plain sentences and bullet points. The author rewrites the post. Leave `draft: true`. `make drafts` lists the drafts.
- Reuse tags. Run `make tags` and pick from the list; lowercase. Add a new tag only if nothing fits.
- Do not add `mastodon:` yourself. The author runs `make publish` (or `make mastodon`), which toots the post and adds the link. Never run either yourself; `make mastodon DRY_RUN=1` is fine. They post publicly. The token lives in `.env` (`MASTODON_TOKEN`); never commit it.

## Code and config

- Use make targets; add one to the `Makefile` (with a `## ` help comment) instead of adding scripts.
- `make qa` must pass before a PR: it runs `make lint` (the posts) and `make build`, and CI runs the same checks. `mk/common.mk` is shared with other repositories and managed by frip, so do not edit it here.
- The repository's settings on GitHub are Terraform in `infra/`: change a setting there, not on GitHub. Only `main.tf` and `imports.tf` are this repository's own; frip manages the rest and `.github/workflows/terraform.yml`.
- `make fmt` formats the files with uncommitted changes, with dprint (`dprint.json`). Do not run `dprint fmt` on everything: it rewrites old posts.
- Hugo version lives in `.github/workflows/hugo.yaml` (`HUGO_VERSION`); a weekly workflow opens a PR when a new Hugo release is out.

## Commits and PRs

- Commit messages and PR titles use Conventional Commits (`type: subject`), as in history: `post:`, `fix:`, `feat:`, `chore:`, `build:`, `ci:`, `docs:`, `refactor:`. PRs are squash-merged, so the PR title becomes the commit on `main`.
- Imperative subject, 72 chars max. Small atomic commits.
- Branch names: `[<issue>-]<type>-<slugified description>`, using the same types. E.g. `72-feat-add-the-post-about-bees`, or `fix-the-post-about-dolphins` with no issue. `make pr` names post branches `post-<post folder>`.
- At session start, ask the user which branch to work on, and never use a platform-assigned branch such as `claude/...` (a SessionStart hook in `.claude/settings.json` repeats this).
- Never push to `main` directly.
