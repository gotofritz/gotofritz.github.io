---
title: "Switching from iTerm2 to cmux"
date: "2026-12-05T10:00:00+01:00"
draft: true

description: |-
  I finally moved off iTerm2 and onto [cmux](https://cmux.com/), a macOS terminal built on Ghostty and aimed at running lots of coding agents side by side.

tags: [
 "macos",
 "cli",
 "iterm",
 "tools",
]
---

## TL;DR

- I was on iTerm2, grudgingly, because I never had time to research alternatives.
- I tried [herdr](https://herdr.dev/) and the only part I really liked was the tmux-style splitting.
- So I switched to a terminal that specialises in that: cmux.
- The only setup I needed was one line of Ghostty config.

## Why I left iTerm2

- It worked, and I never had the time to look around.

## Why not herdr

- herdr is an app for running coding agents, where the agent itself can change layout, keys and themes.
- It didn't really offer anything exciting for me, except for the tmux part.
- So why not adopt a terminal that specialises in that?

## The one customisation

cmux is built on Ghostty and reads the Ghostty config file. On macOS the Option key types special characters by default, which breaks Alt shortcuts in the shell. This makes the right Option key act as Alt and leaves the left one alone:

```
❯ mkdir -p ~/.config/ghostty/
❯ echo 'macos-option-as-alt = right' >> ~/.config/ghostty/config
```

### A shortcut to clear notification

Another customisation is the clear notification command. With [cmux one can customise notifications](https://cmux.com/docs/notifications) in many ways, and add a little icon to the workspace list

```bash
make build && cmux notification --title "Built" \
  --body "Phew that was hard work"
```

![A screenshot of the workspace tab show a circled 1 with the text "Phew that was hard work"](./notification.png)

Notifications are only cleared if you are in another workspace, and sometimes they pile up. There is both a clear notification CLI command, and a menu entry. The CLI command is a bit long to type, and the menu version doesn't have a shortcut. I could have created an alias for the CLI command, but I opted for adding a shortcut in `~/.config/cmux/cmux.json` instead

```json
...
     "shortcuts" : {
       "bindings" : {
         "clearAllNotifications" : "cmd+opt+n",
         "newBrowserWorkspace" : "",
...
```

The shortcut I picked was already assigned to a command I don't need, so I had to disable that as well.

## cmux features to investigate next

I am not too familiar with these yet. Notes to self, from the [docs](https://cmux.com/docs/getting-started):

- **The `cmux` CLI**: install it into the PATH from the command palette (⌘⇧P), then script things like `cmux list-workspaces` or `cmux notify`.
- **Workspaces, panes and surfaces**: the sidebar "tabs" are workspaces, each split into panes, each pane holding tabs. Worth learning the [model](https://cmux.com/docs/concepts).
- **Splits**: ⌘D right, ⌘⇧D down, ⌥⌘+arrows to move between them, ⌘⇧↩ to zoom a pane.
- **Canvas mode**: a freeform, pannable 2D layout of panes (⌃⌘C), with ⌃⌘T to tidy it into a grid.
- **Workspace groups**: collapsible named sections in the sidebar.
- **Session restore**: relaunching brings back windows, panes, working directories and some scrollback. Claude Code and other agents can resume their sessions too.
- **Agent notifications**: a notification panel (⌘⇧I), jump to the latest unread (⌘⇧U), and Claude Code hooks to ping me when an agent is done.
- **Agent hibernation**: kills idle background agents to free RAM and resumes them when I visit the tab. Off by default.
- **Embedded browser**: open one in a pane with ⌘⇧L, with devtools.
- **Diff viewer**: ⌃⌘⇧D, with vim-style keys to jump between hunks.
- **Custom shortcuts**: in Settings or `~/.config/cmux/cmux.json`, including tmux-style chords like `ctrl+b` then `c`.
- **Other things in the docs I haven't even opened yet**: SSH, remote tmux mirroring, the iOS app, the Dock, the Task Manager.
