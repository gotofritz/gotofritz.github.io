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
make drafts                              # draft posts, newest first
make fmt                                 # format the files with uncommitted changes, so old posts stay as they are
make pr                                  # commit the latest post and open a PR
make publish [TEXT="..."]                # date a draft today (renaming its folder), set draft: false via an auto-merge PR, wait until live, then make mastodon
make mastodon DRY_RUN=1                  # preview the toot for the latest post
make mastodon [TEXT="..."]               # toot it, add the toot link to the post and republish
make mastodon URL=https://hachyderm.io/@gotofritz/123   # already tooted: just add the link
```

Posts are page bundles in `content/blog/YYYY-MM-DD-slug/`. The feature image is a glitched frame from a random video in `~/.yarkie/videos` (override with `VIDEOS=...` or `VIDEO=file.mp4`). With no videos available it glitches a random generated pattern instead.

The toot is `TEXT` (default: the post's description), the post's link, then `#blog #gotofritz` and one camelCase hashtag per post tag (`coding agents` becomes `#codingAgents`). Drafts are refused.

### Mastodon setup

1. Install `jq` (`brew install jq`). `make mastodon` uses it, with `curl`, to read the toot link.
2. Copy the template: `cp .env_template .env`. `.env` is gitignored, never commit it.
3. Get a token: on your instance go to Preferences > Development > New application (on hachyderm: <https://hachyderm.io/settings/applications/new>). Give it the `write:statuses` scope only, save, open the app and copy "Your access token".
4. Paste it as `MASTODON_TOKEN` in `.env`. `MASTODON_INSTANCE` defaults to `hachyderm.io`. Exported env vars work too.
5. Check with `make mastodon DRY_RUN=1`.

Requirements: `hugo` (extended), `ffmpeg`, ImageMagick, `gh` for `pr`, `publish` and `mastodon`, `curl` and `jq` for `mastodon`, and `dprint` for `fmt` (`brew install dprint`). `make publish` and `make mastodon` enable auto-merge on their PRs, which needs the repo settings in [`infra`](infra/README.md).

## Thanks

To Herman for creating [Bear Blog](https://bearblog.dev), and to Jan Raasch for the Hugo theme.

## License

[MIT](LICENSE), from the theme.
