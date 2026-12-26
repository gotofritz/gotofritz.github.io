# Works with macOS's make 3.81: no .ONESHELL, so multi-line recipes are
# joined with "; \" and start with "set -euo pipefail".
SHELL := /bin/bash

# help and test-hooks: shared with other repositories and managed by frip, don't edit it here.
include mk/common.mk

HUGO ?= hugo
MAGICK := $(shell command -v magick || echo convert)
VIDEOS ?= $(HOME)/.yarkie/videos
export TITLE TEXT
SITE := https://gotofritz.net/
# Auto-merge fails on a PR that is already mergeable ("clean status"), so merge it directly then.
MERGE_PR = { gh pr merge --auto --squash --delete-branch || gh pr merge --squash --delete-branch; }
# Prints the frontmatter tags of the files given, one per line, lowercased.
TAGS_AWK = 'FNR == 1 { fm = 0; on = 0 }; \
  /^---$$/ { fm++; next }; \
  fm != 1 { next }; \
  /^[a-z_]+:/ { on = /^tags:/ }; \
  on { l = tolower($$0); sub(/^[ \t]*-[ \t]+/, "", l); sub(/^tags:/, "", l); gsub(/[]["]/, "", l); \
       n = split(l, t, ","); for (i = 1; i <= n; i++) { gsub(/^[ \t]+|[ \t]+$$/, "", t[i]); if (t[i] != "") print t[i] } }'
# Prints a post's frontmatter description on one line, markdown links reduced to their text.
DESC_AWK = '/^---$$/ { fm++; next }; \
  fm != 1 { next }; \
  blk && (/^[ \t]/ || /^$$/) { sub(/^[ \t]+/, ""); if ($$0 != "") d = d (d == "" ? "" : " ") $$0; next }; \
  { blk = 0 }; \
  /^description:/ { v = $$0; sub(/^description:[ \t]*/, "", v); \
    if (v ~ /^[|>][-+]?$$/) blk = 1; else { gsub(/^["\047]|["\047]$$/, "", v); d = v } }; \
  END { while (match(d, /\[[^]]*\]\([^)]*\)/)) { m = substr(d, RSTART, RLENGTH); \
          d = substr(d, 1, RSTART - 1) substr(m, 2, index(m, "](") - 2) substr(d, RSTART + RLENGTH) }; \
        print d }'
# Default post: the one with the newest frontmatter date (folder names tie on same-day posts).
POST ?= $(shell awk 'FNR == 1 { fm = 0 } /^---$$/ { fm++; next } fm == 1 && /^date:/ { d = $$2; gsub(/"/, "", d); print d, FILENAME; nextfile }' content/blog/*/index.md | sort | tail -n 1 | sed 's|^[^ ]* ||; s|/index.md$$||')

.PHONY: serve build lint fmt qa tags list-posts drafts post til image pr mastodon publish

qa: lint build ## Everything that must pass before a PR

serve: ## Run the dev server, drafts included
	@$(HUGO) server -D --navigateToChanged

build: ## Build the site into ./public
	@$(HUGO) --gc --minify

lint: ## Check posts are date-prefixed, dated and have a feature image
	@set -euo pipefail; fail=0; \
	for d in content/blog/*/; do \
	  name=$$(basename "$$d"); \
	  [[ $$name =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}- ]] || { echo "$$d: folder not date-prefixed"; fail=1; }; \
	  grep -qE '^(date|publishdate):' "$$d/index.md" || { echo "$$d: no date in frontmatter"; fail=1; }; \
	  compgen -G "$$d/feature.*" >/dev/null || { echo "$$d: no feature image"; fail=1; }; \
	done; \
	exit $$fail

fmt: ## Format the files with uncommitted changes (not the templates)
	@dprint fmt --dirty --allow-no-files

tags: ## List existing tags by use, to reuse them
	@awk $(TAGS_AWK) content/blog/*/index.md | sort | uniq -c | sort -rn

list-posts: ## List all posts, drafts included, newest first
	@awk 'FNR == 1 { fm = 0; d = ""; p = ""; t = ""; s = "PUBLISHED" }; \
	  /^---$$/ { if (++fm == 2) print (d != "" ? d : p), s, t; next }; \
	  fm != 1 { next }; /^draft: *true/ { s = "DRAFT" }; \
	  /^(date|publishdate):/ { v = $$2; gsub(/["\047]/, "", v); v = substr(v, 1, 10) " " (length(v) > 10 ? substr(v, 12, 5) : "00:00"); \
	    if (/^date:/) d = v; else p = v }; \
	  /^title:/ { t = $$0; sub(/^title:[ \t]*/, "", t); gsub(/^["\047]|["\047]$$/, "", t) }' \
	  content/blog/*/index.md | sort -r | awk '{ printf "%s %s  %-9s  %s\n", $$1, $$2, $$3, substr($$0, length($$1 $$2 $$3) + 4) }'

drafts: ## List draft posts, newest first
	@awk 'FNR == 1 { fm = 0; d = ""; dr = 0 }; /^---$$/ { if (++fm == 2 && dr) print d, FILENAME; next }; \
	  fm != 1 { next }; /^draft: *true/ { dr = 1 }; /^date:/ { d = $$2; gsub(/"/, "", d); d = substr(d, 1, 10) }' \
	  content/blog/*/index.md | sort -r | sed 's|/index.md$$||'

post: ## New long-form post with a random image: make post TITLE="..."
til: ## New TIL post with a random image: make til TITLE="..."
post til:
	@set -euo pipefail; \
	[[ -n "$${TITLE:-}" ]] || { echo 'usage: make $@ TITLE="..."'; exit 1; }; \
	slug=$$(printf '%s' "$$TITLE" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$$//g'); \
	dir=content/blog/$$(date +%F)-$$slug; \
	HUGO_TITLE="$$TITLE" $(HUGO) new --kind $@ "$$dir/index.md"; \
	$(MAKE) --no-print-directory image POST="$$dir"

image: ## (Re)generate a random glitch feature image: make image [POST=dir] [VIDEO=file.mp4]
	@set -euo pipefail; \
	[[ -d "$(POST)" ]] || { echo "no such post: $(POST)"; exit 1; }; \
	tmp=$$(mktemp -d); trap 'rm -r "$$tmp"' EXIT; \
	src="$(VIDEO)"; \
	[[ -n "$$src" ]] || src=$$( (find "$(VIDEOS)" -type f -name '*.mp4' 2>/dev/null || true) | sort -R | head -n 1 || true); \
	if [[ -z "$$src" ]]; then \
	  echo "no videos in $(VIDEOS), generating a random source"; \
	  src=$$tmp/src.mp4; \
	  ffmpeg -loglevel error -f lavfi -t 4 \
	    -i "life=s=1280x720:random_seed=$$RANDOM:ratio=0.$$((RANDOM % 6 + 2)):mold=$$((RANDOM % 40)):life_color=$$(printf '#%06x' $$((RANDOM * RANDOM % 16777216))):death_color=$$(printf '#%06x' $$((RANDOM * RANDOM % 16777216)))" \
	    -pix_fmt yuv420p "$$src"; \
	fi; \
	probe() { ffprobe -v error -select_streams v:0 -show_entries "$$1" -of csv=p=0 "$$src"; }; \
	w=$$(probe stream=width); dur=$$(probe format=duration); \
	split=$$((w / 4 + RANDOM % (w / 2))); \
	ss=$$(awk -v d="$$dur" -v r=$$RANDOM 'BEGIN { print d * 0.2 + d * 0.6 * r / 32767 }'); \
	center="[0:v]crop=w=iw/2:h=ih/2:x=iw/4:y=ih/4"; \
	ffmpeg -loglevel error -y -ss "$$ss" -i "$$src" -filter_complex "$$center,scale=565:296" -frames:v 1 "$$tmp/orig.png"; \
	ffmpeg -loglevel error -y -ss "$$ss" -i "$$src" -filter_complex "$$center[c];[c]split=3[base][l][r]; \
	  [l]crop=w=$$((split - w / 4)):h=ih:x=0:y=0,shufflepixels,transpose=1,shufflepixels,transpose=2[lg]; \
	  [r]crop=w=$$((3 * w / 4 - split)):h=ih:x=$$((split - w / 4)):y=0,shufflepixels,transpose=2,shufflepixels,transpose=1[rg]; \
	  [base][lg]overlay=0:0[t];[t][rg]overlay=x=$$((split - w / 4)):y=0,scale=1130:592:force_original_aspect_ratio=increase,crop=565:296" \
	  -frames:v 1 "$$tmp/glitch.png"; \
	$(MAGICK) "$$tmp/orig.png" -colorspace Gray -normalize "$$tmp/mask.png"; \
	ffmpeg -loglevel error -y -i "$$tmp/glitch.png" -i "$$tmp/mask.png" -filter_complex "[0][1][1]displace" -frames:v 1 "$$tmp/disp.png"; \
	$(MAGICK) "$$tmp/disp.png" \( +clone -blur 0x5 \) "$$tmp/mask.png" -compose Blend -composite "$(POST)/feature.png"; \
	echo "created $(POST)/feature.png"
	open  "$(POST)/feature.png"

pr: ## Commit one post and open a PR for it: make pr [POST=dir] [MSG=...]
	@set -euo pipefail; \
	[[ "$$(git branch --show-current)" != main ]] || git switch -c "$(or $(BRANCH),post-$(notdir $(POST)))"; \
	git add "$(POST)"; \
	git diff --cached --quiet || git commit -m "$(or $(MSG),post: $(notdir $(POST)))"; \
	git push -u origin HEAD; \
	gh pr view >/dev/null 2>&1 || gh pr create --fill

mastodon: ## Toot a post (TEXT defaults to its description) and add the toot link: make mastodon [TEXT="..."] [POST=dir] [DRY_RUN=1], or URL=... to skip tooting
	@set -euo pipefail; \
	f="$(POST)/index.md"; \
	[[ -f "$$f" ]] || { echo "no such post: $(POST)"; exit 1; }; \
	! grep -q '^mastodon:' "$$f" || { echo "$(POST) already has a mastodon link. If it is wrong, delete the line by hand and rerun"; exit 1; }; \
	[[ -n "$(DRY_RUN)" || "$$(git branch --show-current)" == main ]] || { echo 'switch to main first, so the link gets its own PR'; exit 1; }; \
	url="$(URL)"; \
	if [[ -z "$$url" ]]; then \
	  text=$${TEXT:-$$(awk $(DESC_AWK) "$$f")}; \
	  [[ -n "$$text" ]] || { echo "$(POST) has no description, pass TEXT=..."; exit 1; }; \
	  row=$$(HUGO_BASEURL=$(SITE) $(HUGO) list all | grep -F "$$f,"); \
	  [[ $$row != *,true,http* ]] || { echo "$(POST) is a draft, publish it first"; exit 1; }; \
	  link=$$(grep -oE '$(SITE)[^,]*' <<<"$$row"); \
	  tags=$$(awk $(TAGS_AWK) "$$f" | awk '{ n = split($$0, w, /[^[:alnum:]_]+/); s = ""; \
	    for (i = 1; i <= n; i++) if (w[i] != "") s = s (s == "" ? w[i] : toupper(substr(w[i], 1, 1)) substr(w[i], 2)); \
	    if (s != "") print "#" s }' | paste -sd ' ' -); \
	  status=$$(printf '%s\n\n%s\n\n#blog #gotofritz %s' "$$text" "$$link" "$$tags"); \
	  if [[ -n "$(DRY_RUN)" ]]; then printf '%s\n' "$$status"; exit 0; fi; \
	  [[ ! -f .env ]] || source .env; \
	  [[ -n "$${MASTODON_TOKEN:-}" ]] || { echo 'set MASTODON_TOKEN in the environment or in .env, see README'; exit 1; }; \
	  resp=$$(curl -sS --fail-with-body -H "Authorization: Bearer $$MASTODON_TOKEN" --form-string "status=$$status" \
	    "https://$${MASTODON_INSTANCE:-hachyderm.io}/api/v1/statuses") || { echo "toot failed: $$resp"; exit 1; }; \
	  url=$$(jq -r .url <<<"$$resp"); \
	  echo "tooted $$url"; \
	fi; \
	awk -v url="$$url" 'n == 1 && /^mastodon:/ { next } /^---$$/ && ++n == 2 { print "mastodon: " url } { print }' "$$f" > "$$f.tmp"; \
	mv "$$f.tmp" "$$f"
	@[[ -n "$(DRY_RUN)" ]] || { $(MAKE) --no-print-directory pr POST="$(POST)" BRANCH="chore-add-mastodon-link-$(notdir $(POST))" MSG="chore: add mastodon link" \
	  && $(MERGE_PR); }

publish: ## Make sure a post is published on main via an auto-merge PR, wait until it is live, then toot it: make publish [POST=dir] [TEXT="..."] [WAIT=900]. A draft first gets today's date and folder prefix
	@set -euo pipefail; \
	post="$(POST)"; post=$${post%/}; f="$$post/index.md"; \
	[[ -f "$$f" ]] || { echo "no such post: $$post"; exit 1; }; \
	if grep -q '^draft: *true' "$$f"; then \
	  now=$$(date +%FT%T%z | sed -E 's/([0-9]{2})$$/:\1/'); \
	  awk -v d="$$now" 'n == 1 && /^date:/ { print "date: \"" d "\""; next } /^---$$/ { n++ } { print }' "$$f" > "$$f.tmp"; mv "$$f.tmp" "$$f"; \
	  new=$$(dirname "$$post")/$$(date +%F)-$$(basename "$$post" | sed -E 's/^[0-9]{4}-[0-9]{2}-[0-9]{2}-//'); \
	  if [[ "$$new" != "$$post" ]]; then \
	    if git ls-files --error-unmatch "$$f" >/dev/null 2>&1; then git mv "$$post" "$$new"; else mv "$$post" "$$new"; fi; \
	    echo "moved $$post to $$new"; post=$$new; f="$$post/index.md"; \
	  fi; \
	fi; \
	echo "publishing $$post"; \
	sed 's/^draft: *true/draft: false/' "$$f" > "$$f.tmp"; mv "$$f.tmp" "$$f"; \
	git fetch -q origin main; \
	if [[ -n "$$(git status --porcelain -- "$$post")" ]] || ! git show "origin/main:$$f" 2>/dev/null | grep -q '^draft: *false'; then \
	  ! $(HUGO) list future | grep -qF "$$f," || { echo "$$post is dated in the future, Hugo won't build it yet"; exit 1; }; \
	  $(MAKE) --no-print-directory pr POST="$$post" BRANCH="publish-$$(basename "$$post")" MSG="post: publish $$(basename "$$post")"; \
	  $(MERGE_PR); \
	else \
	  echo "$$post is already published on main, skipping the PR"; \
	fi; \
	git switch main; \
	link=$$(HUGO_BASEURL=$(SITE) $(HUGO) list all | grep -F "$$f," | grep -oE '$(SITE)[^,]*'); \
	wait=$(or $(WAIT),900); end=$$((SECONDS + wait)); \
	until curl -fsSo /dev/null "$$link" 2>/dev/null && git fetch -q origin main && git show "origin/main:$$f" | grep -q "^draft: *false"; do \
	  (( SECONDS < end )) || { echo "$$link not live after $${wait}s, run make mastodon once it is"; exit 1; }; \
	  echo "waiting for $$link"; sleep 30; \
	done; \
	git pull --ff-only; \
	$(MAKE) --no-print-directory mastodon POST="$$post"
