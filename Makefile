# Works with macOS's make 3.81: no .ONESHELL, so multi-line recipes are
# joined with "; \" and start with "set -euo pipefail".
SHELL := /bin/bash
.DEFAULT_GOAL := help

HUGO ?= hugo
MAGICK := $(shell command -v magick || echo convert)
VIDEOS ?= $(HOME)/.yarkie/videos
export TITLE
# Default post: the most recent one (folders sort by date prefix).
POST ?= $(patsubst %/,%,$(lastword $(sort $(wildcard content/blog/*/))))

.PHONY: help serve build check tags post tip image pr mastodon

help: ## List all commands
	@grep -E '^[a-z-]+( [a-z-]+)*:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-12s %s\n", $$1, $$2}'

serve: ## Run the dev server, drafts included
	@$(HUGO) server -D --navigateToChanged

build: ## Build the site into ./public
	@$(HUGO) --gc --minify

check: ## Check posts are date-prefixed, dated and have a feature image
	@set -euo pipefail; fail=0; \
	for d in content/blog/*/; do \
	  name=$$(basename "$$d"); \
	  [[ $$name =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}- ]] || { echo "$$d: folder not date-prefixed"; fail=1; }; \
	  grep -qE '^(date|publishdate):' "$$d/index.md" || { echo "$$d: no date in frontmatter"; fail=1; }; \
	  compgen -G "$$d/feature.*" >/dev/null || { echo "$$d: no feature image"; fail=1; }; \
	done; \
	exit $$fail

tags: ## List existing tags by use, to reuse them
	@awk 'FNR == 1 { fm = 0; on = 0 }; \
	  /^---$$/ { fm++; next }; \
	  fm != 1 { next }; \
	  /^[a-z_]+:/ { on = /^tags:/ }; \
	  on { l = tolower($$0); sub(/^[ \t]*-[ \t]+/, "", l); sub(/^tags:/, "", l); gsub(/[]["]/, "", l); \
	       n = split(l, t, ","); for (i = 1; i <= n; i++) { gsub(/^[ \t]+|[ \t]+$$/, "", t[i]); if (t[i] != "") print t[i] } }' \
	  content/blog/*/index.md | sort | uniq -c | sort -rn

post tip: ## New long-form post / quick tip with random image: make post TITLE="..."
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
	git commit -m "$(or $(MSG),post: $(notdir $(POST)))"; \
	git push -u origin HEAD; \
	gh pr view >/dev/null 2>&1 || gh pr create --fill

mastodon: ## Add the Mastodon link to a post and republish it: make mastodon URL=... [POST=dir]
	@set -euo pipefail; \
	[[ -n "$(URL)" ]] || { echo 'usage: make mastodon URL=https://... [POST=dir]'; exit 1; }; \
	f="$(POST)/index.md"; \
	awk -v url="$(URL)" 'n == 1 && /^mastodon:/ { next } /^---$$/ && ++n == 2 { print "mastodon: " url } { print }' "$$f" > "$$f.tmp"; \
	mv "$$f.tmp" "$$f"
	@$(MAKE) --no-print-directory pr POST="$(POST)" BRANCH="chore-add-mastodon-link-$(notdir $(POST))" MSG="chore: add mastodon link"
	@gh pr merge --auto --squash --delete-branch
