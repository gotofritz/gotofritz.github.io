---
title: {{ printf "TIL: %s" (getenv "HUGO_TITLE") | jsonify }}
date: "{{ .Date }}"
draft: true

description: |-
  TODO: what you learned, in one or two sentences.

tags: ["til"]
---
