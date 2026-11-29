# gotofritz.github.io

Personal blog, built with [Hugo](https://gohugo.io/) and a customised copy of the [Hugo Bear Blog](https://github.com/janraasch/hugo-bearblog) theme (in `themes/hugo-bearblog`). Deployed to GitHub Pages on every push to `main`.

## About LLMs

The posts are written entirely by a human, but I use LLMs for some tedious admin tasks like cleaning up tags, seeding a blank post, etc

## Usage

Run `make` to list all commands. The common ones:

```bash
make serve                               # dev server, drafts included
make post TITLE="Your Blog Post Title"   # long-form post, with a random feature image
make til TITLE="Your TIL"                # TIL: titled "TIL: ...", frontmatter and intro only
make image POST=content/blog/<dir>       # regenerate the feature image
make tags                                # existing tags, most used first
make pr                                  # commit the latest post and open a PR
make mastodon DRY_RUN=1                  # preview the toot for the latest post
make mastodon [TEXT="..."]               # toot it, add the toot link to the post and republish
make mastodon URL=https://hachyderm.io/@gotofritz/123   # already tooted: just add the link
```

Posts are page bundles in `content/blog/YYYY-MM-DD-slug/`. The feature image is a glitched frame from a random video in `~/.yarkie/videos` (override with `VIDEOS=...` or `VIDEO=file.mp4`). With no videos available it glitches a random generated pattern instead.

The toot is `TEXT` (default: the post's description), the post's link, then `#blog #gotofritz` and one camelCase hashtag per post tag (`coding agents` becomes `#codingAgents`). Drafts are refused.

To toot, create an access token on your instance under Preferences > Development > New application, with the `write:statuses` scope. Put it in `.env` (gitignored), or export it:

```bash
MASTODON_TOKEN=...
MASTODON_INSTANCE=hachyderm.io   # optional, this is the default
```

Requirements: `hugo` (extended), `ffmpeg`, ImageMagick, `gh` for `pr` and `mastodon`, and `curl` and `jq` for `mastodon`. `make mastodon` enables auto-merge on its PR, which needs the repo settings in [`infra/github`](infra/github/README.md) applied.

## Thanks

To Herman for creating [Bear Blog](https://bearblog.dev), and to Jan Raasch for the Hugo theme.
