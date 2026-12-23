# The Failure Log

Complete, including the entries that embarrass the author. A build system you cannot read the failures of is a slot machine. These are the failures of the Bridge setup and the builds it carried, December 2026, in the order they taught their lessons.

## 1. The agent disabled itself (Dec 22, 2026)

A de-bloat batch disabled packages by name pattern: com.facebook.appmanager, com.facebook.system, com.facebook.services, com.facebook.aura. The last one is the Muse app itself. The agent's own check for "is Muse among these" searched package names for the word "muse," found nothing, and reported the coast clear. The package name contains no "muse." Lesson, now a standing rule: verify a package's identity, never its name pattern. com.facebook.* is permanently off-limits on the builder's phone. Cost: one dropped call, two minutes, one rule that will never be broken again.

## 2. The wire dies on the bench, not the phone (Dec 22-23, 2026, three times)

The connection between bench and phone failed three times in two days. Every time, the cause was bench-side: the ADB daemon or the small forwarder script had stopped. The phone, the pairing, and the tunnel never changed once. Twice, the first instinct was to troubleshoot the phone. Lesson: check your own plumbing first. A guide that teaches re-pairing for this failure teaches fixing the wrong end.

## 3. The lab that the shell cannot enter (Dec 22, 2026)

The plan was to install test builds into Samsung's Secure Folder (a separate user profile) through the shell. Knox refuses the ADB shell access to that user entirely. The install command fails, permanently, by design. The claim that it would work had already been made out loud before it was tested. Lesson: a capability is not real until it has been run. Lab installs now happen from inside the Folder, by hand, and the handbook says so.

## 4. The store that does not stock the tool (Dec 22, 2026)

The builder was sent to find Shizuku in F-Droid. Shizuku is not on F-Droid. It never was. The search came up empty and the builder was blamed by the silence. Lesson: verify the shelf before you send anyone to it. The correct channels were the Play Store and GitHub releases.

## 5. The guardrail that cried wolf (Dec 23, 2026)

The ship harness's first live run stopped an install cold: the app declared a permission outside its contract. The permission was one the app defines for itself (AndroidX's DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION), a guard for its own receivers, not a request for access to anything. A false positive. The audit was narrowed to real access requests, and the run shipped clean. Lesson: a guardrail that cannot tell a lock from a key will eventually lock you out of your own house. Precision is part of safety. The stop still counts as the harness working: it stopped, a human read the evidence, the rule got sharper.

## 6. The app that said yes to a head shake (Dec 22, 2026)

Anchor & Intent, an app that reads small movements as answers for people who cannot speak, kept answering YES while its tester was shaking his head no and talking. Speech fired the mouth switch, and the scan restarted at YES after every answer. In simulation, that is 52 to 67 percent false yeses. Lesson: a simulator's pass is not a pass. The fix was structural (one chosen switch, a fitted hold time, the scan continuing instead of restarting, a runaway stop), and the failure is the reason the app is safer than its first design.

## 7. The snapshot that held one table in seventeen (Dec 23, 2026)

A database restore drill proved the restore procedure worked perfectly and the backups did not: the snapshot carried data for 1 of 17 tables. The "backups" were tables inside the production database itself, never exported. Lesson: a backup is a restore you have watched succeed. Until then it is a hope with a filename. A migration stayed frozen until a complete snapshot plus a verified restore exist.

## What this log is for

Every entry above changed a rule, a script, or a design. That is the whole test of a failure log: if nothing in your setup is different because of it, you are keeping a diary, not a log.
