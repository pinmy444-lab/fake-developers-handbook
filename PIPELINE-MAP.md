# The Bridge — exact technical pipeline, as run

Mapped Dec 23, 2026, from the Bridge changelog, the build-verify record, and the live setup. This is the source document for any guide, portfolio piece, or service built on the Bridge. Where the record and a sales description disagree, the record wins.

## The opening anecdote (the one that sells it)

During a de-bloat pass on Dec 22, 2026, the agent disabled a batch of Facebook packages by name pattern. The Muse app itself ships under the package name com.facebook.aura, so the batch took the agent's own app down mid-call. The builder re-enabled it himself minutes later. Precision matters here, because retellings keep getting it wrong: it was a disable (pm disable-user), not an uninstall. Nothing was removed from the phone, and the fix was one enable command. That reversibility is the point of the story: the guardrail that exists now (verify a package's identity before touching it; com.facebook.* permanently off-limits) was written because the failure was cheap to undo and expensive to repeat. An automated agent with shell access to your phone will eventually classify something wrong. Build so that being wrong is reversible.

## What it is

A solo builder's phone (Galaxy S26, SM-S942U) wired to a cloud bench (this VM) so that Android builds move from a GitHub Actions run to a verified install on the device with no laptop in the loop. The laptop is school-only by the builder's choice.

## The pipeline, step by step

1. **Spec and build order.** The builder (Myles) sets the spec; an AI builder (Claude) writes the code in a private GitHub repo (example: anchor-and-intent, package com.anchorintent.app).
2. **Remote compile.** GitHub Actions builds the APK on GitHub's runners. The phone never compiles anything. Current verified run for Anchor v0.3.1: run 51286367982, commit 4b41e2a, 69 core tests passing.
3. **Artifact pull.** The bench downloads the artifact zip from GitHub (24,799,376 bytes for v0.3.1).
4. **Hash verification.** SHA-256 of the downloaded zip is checked against the digest GitHub displays (7d1c7b67... matched). The extracted APK is hashed separately (c8033f6c... for v0.3.1) and recorded.
5. **Permission audit before install.** aapt2 reads the APK's declared permissions on the bench. Anchor's contract: CAMERA + VIBRATE only. Anything beyond the contract stops the install.
6. **The wire.** Tailscale joins the phone and the bench to one tailnet (bench <bench-tailnet-ip>, phone <phone-tailnet-ip>). Android wireless debugging on the phone listens on a paired port (<connect-port>). A small Python forwarder on the bench (`connect_forward.py`) relays the bench's local ADB port through the Tailscale tunnel proxy to the phone's debug port. `adb connect 127.0.0.1:<connect-port>` completes the path.
7. **Install over the wire.** `adb install` pushes the verified APK to the phone. Version confirmed afterward with dumpsys (versionName 0.3.1, versionCode 5).
8. **Evidence back over the same wire.** Screencaps (`screencap`) return to the bench in seconds: test screens, face-number diagnostics, dialogs. The builder tests on his own face and body; the bench reads the pictures.
9. **Settings work.** The same shell carries device tuning (animation scales 0.5) and package management, under standing rules (below).

## Where it broke, and the fix (the part guides usually omit)

- **The recurring failure is bench-side, never the phone.** Twice (Dec 22 evening, Dec 23 early morning) the connection died because the bench's ADB daemon and forwarder processes stopped. The phone, the pairing, and the tunnel never changed. Fix: relaunch the forwarder with the port as its argument (`connect_forward.py <connect-port>`; without the argument it dies instantly with an index error), then `adb connect`. No re-pairing has ever been needed. Lesson, learned twice: check bench plumbing before touching the phone.
- **Secure Folder is a wall, not a room, from the shell's side.** Samsung Knox refuses ADB shell access to user 150 entirely. `adb install --user 150` fails. Lab installs inside the Folder happen from inside it (its own browser/Play Store), by the builder's hand. Any guide that promises shell installs into Knox containers is lying.
- **Package names lie.** Disabling packages by name pattern nearly killed the operation: the Muse app itself is `com.facebook.aura`, and a batch disable aimed at Facebook bloat took the builder's own agent down mid-call. Standing rule since: verify a package's identity before touching it; `com.facebook.*` is permanently off-limits on this phone.
- **Root is not available** on this model (US carrier Samsung, locked bootloader). The pipeline is built to need nothing root would give it.

## Standing rules the pipeline runs under

- Announce every on-phone action before firing it. Never type into a field the builder may be using.
- Installs are hash-verified and permission-audited before they touch the device.
- The builder's hands do what the shell cannot: sign-ins, Secure Folder work, anything Knox-walled.

## What already runs on it

- Anchor & Intent: v0.2.1 through v0.3.1 built, verified, installed, and field-tested over the wire (Dec 22-23, 2026).
- Screencap evidence loop for test results and diagnostics.
- Device tuning and the privacy sweep baseline (Dec 22, 2026).

## Status of the gap list (updated Dec 23, 2026, ~7:50 AM PT)

- **Build harness: BUILT AND PROVEN.** `ship.sh` runs the whole lane in one command: artifact hash, permission audit against a stated contract, install, version read-back, launch screencap, logcat tail, evidence pack per run, and a known-good cache. First live run Dec 23, 2026 on Anchor v0.3.1: the audit correctly stopped on a permission the app defines for itself (AndroidX's DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION), the audit was narrowed to real access requests, and the run then shipped clean. Rollback was exercised immediately after: cached APK hash-verified and reinstalled, Success.
- **Logcat: LIVE.** A 200-line log tail is part of every ship evidence pack now.
- **Screen stream: PROVEN.** scrcpy 3.3.3 recorded 12 seconds of the phone's live screen over the tunnel to the bench (frame verified: the builder's own chat, timestamped). Interactive control is untested: the bench has no display, so control runs headless or not at all until an endpoint exists.
- **Cold-restart drill: STILL OWED.** Kill the whole connection and restore it from this document alone, timed.
- **Reverse tunnel (bench web build into the phone's browser): UNTESTED.**
