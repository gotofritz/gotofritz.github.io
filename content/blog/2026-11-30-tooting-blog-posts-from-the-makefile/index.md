---
title: "Tooting Blog Posts From the Makefile"
date: "2026-11-30T09:00:00+01:00"
draft: true

description: |-
  I used to toot a new post by hand, copy the toot URL, then run a make target
  to paste it into the post. Now `make mastodon` does all of it: it posts the toot
  through the Mastodon API and writes the link back into the post.

tags: ["hugo", "gotofritz", "mastodon"]
---

## TL;DR

- `make mastodon DRY_RUN=1` previews the toot for the latest post.
- `make mastodon` posts it, adds `mastodon:` to the frontmatter and opens an auto-merge PR.
- The token lives in a gitignored `.env`.

## Why

- Each post ends with "Join the conversation on Mastodon", linked to the toot.
- That needs the toot URL in the frontmatter.
- Before: toot by hand, copy the URL, run `make mastodon URL=...`.
- Too many steps for something I do after every post.

## What the toot looks like

```text
<the post's description, or TEXT="...">

https://gotofritz.net/blog/<post>/

#blog #gotofritz #oneHashtagPerTag
```

- The text defaults to the post's `description`. Markdown links are reduced to their text.
- Each post tag becomes a hashtag.
- Tags are camelCased: `coding agents` becomes `#codingAgents`. Screen readers read camelCase hashtags as separate words.

## How it works

- The link comes from `hugo list all`, which prints each page's permalink. No need to rebuild slug logic.
- Drafts are refused, so the link never 404s.
- Tags reuse the same awk snippet as `make tags`.
- `curl` posts to `/api/v1/statuses`; `jq` reads `.url` from the reply.
- An awk one-liner adds or replaces `mastodon:` in the frontmatter.
- Then the existing `make pr` flow commits, opens a PR and enables auto-merge.

## Setup

- Install `jq`.
- `cp .env_template .env`.
- On your instance: Preferences > Development > New application, scope `write:statuses` only.
- Paste the access token as `MASTODON_TOKEN` in `.env`.
- `MASTODON_INSTANCE` defaults to `hachyderm.io`.

## Gotchas

- `make` has no positional arguments, so it is `TEXT="..."`, not `make mastodon "..."`.
- Mastodon caps toots at 500 characters. A long description fails; pass a shorter `TEXT`.
- Test with `DRY_RUN=1` first. The real run is public.
