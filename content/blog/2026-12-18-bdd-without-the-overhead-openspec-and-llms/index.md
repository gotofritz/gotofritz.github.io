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

## Next

- Opened (TODO: or will open) a feature request on OpenSpec: a language-neutral `openspec coverage` that compares scenarios with a list of tags each project collects its own way.
- TODO: link to the issue.
