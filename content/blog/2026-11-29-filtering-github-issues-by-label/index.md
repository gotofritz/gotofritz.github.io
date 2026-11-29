---
title: "Filtering GitHub Issues by Label"
date: "2026-11-29T13:37:54Z"
draft: true

description: |-
  Three label filters for the GitHub issues search box:

  - `is:issue no:label` finds issues with no label at all.
  - `is:issue -label:not-this label:this-label label:and-this` combines filters with AND: issues with both `this-label` and `and-this`, but not `not-this`.
  - `is:issue label:either-this-label,or-that-one` uses a comma for OR: issues with either label.

tags: ["tips", "github"]
---
