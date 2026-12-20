---
title: "BDD without the overhead: OpenSpec and LLMs"
date: "2026-12-18T12:02:06Z"
draft: true

description: |-
  I have always liked BDD, but writing and maintaining the specs was never
  worth it on my own projects. With LLMs doing the typing, it finally is.
  GitHub's spec-kit was too heavy for me; OpenSpec is lighter and much
  closer to BDD. Here is how it works, and how I linked its scenarios to
  my tests.

tags: ["bdd", "llm", "coding agents", "python"]
---

## TL;DR

- BDD's idea is good: describe behaviour as scenarios, keep them as the source of truth. The cost was the overhead.
- LLMs remove most of that overhead: they write the specs, and keep them up to date.
- GitHub's spec-kit works, but burns an extraordinary amount of tokens.
- OpenSpec is lighter: plain Markdown specs, changes proposed as deltas, merged when built.
- OpenSpec does not link scenarios to tests, so specs drift. I added a pytest marker and a `make scenarios` check that fails on untested or unknown scenarios. The same idea works in Swift, with a Swift Testing trait.
- Running the cycle on a local model (mlx-lm and opencode, 64 GB Mac) was painfully slow. The cause was not RAM but a 67k-token prompt that opencode sent before I had typed anything.
- Agents skip steps. I wrote the explore, propose, apply, archive cycle into `AGENTS.md`, with what each step may and may not do.

## Why BDD never stuck

- Big fan of BDD (behaviour-driven development) for years.
- Scenarios in plain language: given / when / then. Readable by anyone, checked by the test runner.
- In practice: Gherkin `.feature` files, step definitions, glue code. Two sources of truth to keep in sync.
- On personal projects, the overhead always won. The specs rotted or never got written.

## LLMs change the maths

- Writing specs is mostly typing and rephrasing. LLMs are good at both.
- The agent writes the spec before the code, and updates it when the code changes.
- The spec also becomes the agent's context: it tells it what the app does, not just what the code says.
- So the cost that killed BDD is mostly gone.

## spec-kit: too many tokens

- First tried GitHub's [spec-kit](https://github.com/github/spec-kit).
- TODO: what I built with it, and what it produced.
- It burns an extraordinary amount of tokens. TODO: numbers if I have them.
- Too heavy for a one-person project.

## OpenSpec: closer to BDD

- Then tried [OpenSpec](https://github.com/Fission-AI/OpenSpec). Much better fit.
- Lighter: a handful of Markdown files, a small CLI, skills for the agent.
- Scenarios read like BDD: `WHEN` / `THEN` under each requirement.

## How OpenSpec works

- `openspec/specs/<capability>/spec.md` says what the app does today. Each requirement has a `SHALL` sentence and one or more `#### Scenario:` blocks with `WHEN` and `THEN` bullets.
- A new feature starts as a change in `openspec/changes/<name>/`: a `proposal.md` (why), a `design.md` (how), a `tasks.md` checklist, and delta specs that say which requirements are added, modified or removed.
- The agent works through the tasks, ticking them off.
- `openspec archive <name>` merges the deltas into `openspec/specs/` and moves the change to `changes/archive/`. The specs now describe the new behaviour.
- `openspec validate` checks the structure of specs and changes.
- TODO: example of a real requirement and scenario from miyagi.

## Making the agent follow the cycle

- OpenSpec ships skills for each step. Having them installed is not enough: given a clear task, the agent goes straight to the code.
- It happened to me. I asked it to explore an issue in Luthor, answered its questions, and it was about to start coding with no proposal written.
- When I asked whether it would have proposed first anyway, the honest answer was: only because I asked.
- So the order now lives in `AGENTS.md`, in both projects, as a cycle:
  1. **Explore**: read the issue, the code and the specs, and report. No code, no OpenSpec files, no branch, no PR.
  2. **Propose**: write the proposal, delta spec, design and tasks. OpenSpec files and a **draft** PR only. Then stop and wait for my review.
  3. **Iterate** on the proposal as many rounds as I want, on the same branch and PR. A changed requirement changes the spec first, never only the code.
  4. **Apply**: only once I have accepted the proposal. Tests first, then the code, ticking `tasks.md` as it goes.
  5. **Archive** in the same PR, before it is marked ready. A PR whose change is still in `openspec/changes/` stays a draft.
- Two details that made it work:
  - Each step names its skill, and says "a user's 'go', or answers to your questions, is not a reason to skip a step".
  - "If you are about to write code with no accepted proposal for a change in behaviour, stop and go back." A rule for the moment the agent catches itself.
- Iterating is where it paid off. On Luthor's issue 321 I read the proposal and asked for one more thing: make a finished block draggable, since dragging is another way to change times. That was a spec edit in the draft PR. Doing it after the code would have meant rewriting code.
- TODO: is the draft PR as a review gate worth mentioning more? It is the one thing I would copy to any project.

## The gap: scenarios and tests are not linked

- Noticed an obsolete scenario in miyagi's specs. The code had moved on; the spec had not.
- `openspec validate` was happy: it only checks the Markdown is well formed.
- Gherkin catches this, because every step must match a step definition. OpenSpec has no such link.

## What I did about it

- Tag each test with the scenario it covers:

```python
@pytest.mark.scenario("practice-log", "Run logged")
def test_completed_run_is_logged(...) -> None:
```

- A small check, `make scenarios` (part of `make qa`, so CI runs it), fails on:
  - a scenario with no test
  - a tag that names no scenario: this is what catches a stale scenario
  - a scenario name used twice in one spec
- It reads the scenarios with `openspec show --json`, so only what OpenSpec itself parses counts. It reads the tags from the tests' syntax trees, without running them.
- Luthor is a Swift app, so there it is a trait on the test, `.scenario("practice-log", "Run logged")`, and the check is a small Node script (`make specs`) that reads the same `openspec show --json` output and greps the Swift sources. Same three failures.
- Not-yet-built scenarios: only `openspec/specs/` is checked. A change's scenarios join when the change is archived. Archiving becomes "this is built, and tested".
- Running it the first time found more than the one stale scenario:
  - four changes that were built but never archived, so half the specs were missing
  - three scenarios all called "Nothing active"
  - a report format that had changed since the spec was written
  - three scenarios with no test at all
- TODO: how long it took, and whether it was worth it.

## Running it on a local model

I tried the OpenSpec explore step against a local model instead of a paid API. It chugged for 20 minutes and got nowhere. Here is what I found.

The setup:

- Machine: a Mac with 64 GB of RAM.
- Server: `mlx_lm.server` with `mlx-community/Qwen3.8-27B-4bit`, a dense 27B model in 4-bit.
- Client: opencode, pointed at the server.

```sh
mlx_lm.server --model mlx-community/Qwen3.8-27B-4bit --port 8081 \
  --max-tokens 4096 --prompt-cache-size 1 --prefill-step-size 1024 \
  --prompt-concurrency 1 --decode-concurrency 1 \
  --chat-template-args '{"enable_thinking": false}'
```

What I assumed: the model is too big for the machine, and I need to close apps.

What was true:

- RAM was not the problem. A 4-bit 27B model is about 15 to 16 GB.
- The server log shows prompt processing: `Prompt processing progress: 2048/43370`. It moved 1024 tokens every 14 seconds, about 74 tokens per second. A 43k-token prompt is about 10 minutes before the model says a word.
- With `--prompt-cache-size 1`, any other request evicts the cached prompt. opencode sends side requests, so the whole prompt was processed again and again.
- Then I sent "say hi" and watched the log: **67,215 tokens** for two words. So the prompt was huge before any task.

Where the 67k came from:

- Not the project: the same total showed in an empty folder.
- Not an MCP server or opencode's own config: I had none.
- `~/.claude`: opencode reads Claude Code's global files, so my `CLAUDE.md` and every skill went into each request. Renaming that folder took the prompt from 67,215 to 25,672 tokens. That is about 41k tokens of skills I was not even using.
- What is left (25k) is opencode's own system prompt and tool definitions.
- A project `AGENTS.md` adds more. Luthor's is 73 KB, around 18 to 20k tokens, and `CLAUDE.md` imports it. miyagi's is 13 KB.

A small trap on the way: opencode found my config in `~/.opencode/opencode.jsonc` only when run under my home folder. In `/tmp` it found none. It walks up from the folder you start in.

What I would change, and have not yet tested (TODO: results):

- A mixture-of-experts model: `Qwen3-Coder-30B-A3B` has about 30B parameters but only about 3B active per token, so prompt processing should be several times faster.
- `--prompt-cache-size 8`, so the prompt is processed once per session and later turns only process the new tokens.
- `--max-tokens 8192`, so a long file edit is not cut off.
- In opencode's config:

```jsonc
"limit": { "context": 65536, "output": 8192 },
"compaction": { "auto": true, "keep": { "tokens": 15000 } }
```

The original `"context": 8192` was lower than the 25k prompt alone.

- Keep `~/.claude` away from opencode while testing, or turn off its Claude compatibility (TODO: check the exact setting).

Lessons:

- Read the server log: tokens per second and prompt size tell you more than the CPU graph.
- Send "say hi" first. If that is a big number, trim the prompt before anything else.
- With a local model, the prompt is the budget. Skills, `AGENTS.md` and tool definitions all cost minutes.
- This also argues for a short `AGENTS.md`. TODO: split Luthor's code map into its own doc.

## Next

- Opened a feature request on OpenSpec: [issue 2446](https://github.com/Fission-AI/OpenSpec/issues/2446). Asked for a way to list all scenarios, an `openspec coverage` that checks a list of tags each project collects its own way, and a warning on duplicate scenario names.
- An OpenSpec contributor [replied the same day](https://github.com/Fission-AI/OpenSpec/issues/2446#issuecomment-7852244927). They agree it is a real gap: `validate` checks the form of a spec, not whether it is still true.
- Listing scenarios: yes, but as a flag on `list` (`openspec list --scenarios --json`), not a new command. The output should leave room for a stable scenario `id`, which other issues already ask for.
- Coverage: to be continued in [issue 900](https://github.com/Fission-AI/OpenSpec/issues/900), an older proposal to bridge spec-driven development and TDD. That discussion leans towards a comment in the test, `@openspec <capability>#<scenario>`, that OpenSpec scans itself. My version has each project produce its own tag list. Still open: which of the two, and what to do with scenarios in changes not yet archived.
- No commitment: on issue 900 the maintainers called the direction reasonable but put it behind bigger work, such as monorepo support.
- Duplicates: they want them keyed on spec, requirement and name. Same name under different requirements is fine. OpenSpec's own specs have five such repeats, so my stricter rule would fail on them. My check does flag those; TODO: relax it to match.
- They asked me to share the pytest adapter as an example. TODO: post it on the issue.
- TODO: if `@openspec` comments win, a Swift trait and a pytest marker would both become plain comments. Simpler, but no longer checked by the test runner.
