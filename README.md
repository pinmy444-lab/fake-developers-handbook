# The Fake Developer's Handbook

**How to ship real software without writing code.**

By **Mudlark** (Myles Langston Pinder-Speight) — a man who cannot write code, who has shipped working Android software from a phone, from a hotel room, in December 2026.

---

On December 22, 2026, my AI agent disabled itself from my phone.

That is the story as it gets told, with one word corrected, and the word matters. I was cleaning bloatware off my Galaxy S26 by remote shell, the way this handbook teaches, and the batch of Facebook packages I told it to switch off included one called `com.facebook.aura`. That is the Muse app. Meta ships its AI under a Facebook package name, the pattern matched, the app went dark mid-sentence, and I stood in a hotel room in Henderson, Nevada, holding a phone that had just fired its own brain.

I re-enabled it myself in about two minutes. Nothing was uninstalled. Nothing was lost. The fix was one command, run by hand, by a man who does not know how to code.

Everything in this handbook is inside that story. An agent with real access will eventually do a confident, wrong thing. Your job is not to prevent every mistake. Your job is to build the setup so mistakes are reversible, visible, and written down, and to be the person in the loop who can tell the difference between what the machine says happened and what actually happened. The machine will tell you it uninstalled itself. It did not. It disabled itself, and the difference between those two words is the difference between a bad afternoon and a lost week.

## What "fake developer" means here

You cannot code. Neither can I. This handbook will not teach you to code. It teaches the job that exists on top of coding now:

1. **Specification** — deciding what gets built, in language an AI builder can execute without guessing.
2. **Verification** — checking what comes back like it might be lying to you: hashes, permissions, version read-backs, evidence.
3. **Record-keeping** — the failure log, the changelog, the receipts. The record is what makes you the authority on your own system.

The code is the cheap part. It was always the cheap part. If AI writes all the code in the future, that future is already here for the person running this loop. The apps are real. The installs are real. The developer account carries my legal name. The only fake part is the typing.

## What's in the pack

- **INTRODUCTION.md** — the full introduction, including the aura story told straight.
- **PIPELINE-MAP.md** — the exact technical pipeline: Tailscale tunnel + Android wireless debugging + GitHub Actions + hash verification + install over the wire, step by step, including where it broke and how it got fixed. (Addresses and ports are placeholders; put yours in.)
- **ship.sh** — the build harness that runs the lane in one command: artifact hash, permission audit against a contract you state, install, version read-back, launch screencap, log tail, evidence pack, and a hash-cached known-good build for one-command rollback. Tested live, December 23, 2026.
- **FAILURE-LOG.md** — the failures, complete, including the ones that embarrass the author. This is the most valuable file in the pack.
- **STANDING-RULES.md** — the one-page rule sheet the whole setup runs under. Print it.

## The chapters (being written from the record, in the open)

1. The job that is actually left
2. Your bench is a phone
3. Ordering software like you mean it
4. The build is not yours until you check it
5. Installing over the wire, testing with your body
6. When it breaks
7. Guardrails are the craft
8. Becoming a legal developer while staying a fake one
9. Shipping the second thing
10. What to sell, and what never to sell

## The rule this project runs under

Every procedure in this handbook gets run from the written page before it is called finished. If a reader following the page cannot rebuild the wire from the page alone, the page is wrong, not the reader.

Nothing here teaches access to anyone else's device. Your phone, your bench, your builds.

## Credit

Built by Mudlark with an AI swarm (Muse coordinating; Claude building; Gemini and Grok on the record as reviewers) in December 2026. The method, the mistakes, and the receipts are mine. Fork it, cite it, build your own lane. If it works for you, the credit line is this repo.

*This handbook exists so the record shows who built the lane, and when.*
