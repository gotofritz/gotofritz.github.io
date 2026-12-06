---
title: "Publishing and Tooting Blog Posts From the Makefile"
date: "2026-11-30T09:00:00+01:00"
draft: true

description: |-
  Publishing a post used to be a string of manual steps: flip the draft flag, open
  a PR, wait for the deploy, toot by hand, copy the toot URL back into the post.
  Now three make targets do it: `make drafts`, `make publish` and `make mastodon`.

tags: ["hugo", "gotofritz", "mastodon"]
---

## TL;DR

- `make drafts` lists the draft posts, newest first.
- `make publish POST=...` sets `draft: false`, merges it via a PR, waits until the post is live, then toots it.
- `make mastodon` toots a post and writes the toot link back into it. `DRY_RUN=1` previews.
- The token lives in a gitignored `.env`.

## Why

- Each post ends with "Join the conversation on Mastodon", linked to the toot.
- That needs the toot URL in the frontmatter, which only exists after the post is live and tooted.
- Before: edit the draft flag, PR, merge, wait, toot by hand, copy the URL, PR again.
- Too many steps for something I do after every post.

## make drafts

```text
❯ make drafts
2026-11-30 content/blog/2026-11-30-tooting-blog-posts-from-the-makefile
```

- One awk pass over the frontmatter of every post.
- Prints date and folder, so the output is ready to paste into `POST=`.

## make publish

- Sets `draft: false`. It never sets it back to `true`.
- If `main` doesn't have `draft: false` yet, it reuses `make pr`: a `publish-<post>` branch off `main`, or the current branch and its PR if you are on one.
- Turns on auto-merge. GitHub refuses that on a PR which is already mergeable ("clean status"), so it falls back to a direct squash merge.
- Goes back to `main` and polls the post URL every 30 seconds, for up to `WAIT` seconds (15 minutes by default).
- Once `main` has `draft: false` and the page loads, it pulls and runs `make mastodon`.
- Refuses posts dated in the future, because Hugo won't build them and the wait would never end.

## make mastodon

The toot:

```text
<the post's description, or TEXT="...">

https://gotofritz.net/blog/<post>/

#blog #gotofritz #oneHashtagPerTag
```

- The text defaults to the post's `description`. Markdown links are reduced to their text.
- Each post tag becomes a camelCase hashtag: `coding agents` becomes `#codingAgents`, so screen readers read separate words.
- The link comes from `hugo list all`, which prints each page's permalink. No need to rebuild slug logic.
- `curl` posts to `/api/v1/statuses`; `jq` reads `.url` from the reply.
- An awk one-liner adds `mastodon:` to the frontmatter, then `make pr` opens an auto-merge PR.
- `URL=...` skips the toot, for posts tooted by hand.

## Guard rails

The first real run tooted the wrong post. Two posts shared a date, and the default `POST` picked the last folder alphabetically. It then overwrote that post's toot link. Since then:

- The default post is the one with the newest `date:`, not the last folder name.
- `make mastodon` refuses a post that already has a `mastodon:` link. Delete the line by hand if it is wrong.
- `make mastodon` only runs on `main`, so the link gets its own PR instead of hijacking a post PR.
- Drafts are refused, so the link never 404s.

## Setup

- Install `jq`.
- `cp .env_template .env`.
- On your instance: Preferences > Development > New application, scope `write:statuses` only.
- Paste the access token as `MASTODON_TOKEN` in `.env`.
- `MASTODON_INSTANCE` defaults to `hachyderm.io`.

## Gotchas

- `make` has no positional arguments, so it is `TEXT="..."`, not `make mastodon "..."`.
- Mastodon caps toots at 500 characters. A long description fails; pass a shorter `TEXT`.
- Test with `make mastodon DRY_RUN=1` first. The real run is public.
- `make -n` is not a safe dry run here: make still runs recipe lines that call `$(MAKE)`.
