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
- OpenSpec does not link scenarios to tests, so specs drift. I added a pytest marker and a `make scenarios` check that fails on untested or unknown scenarios.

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
