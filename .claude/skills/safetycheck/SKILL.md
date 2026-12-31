---
name: safetycheck
description: Check Sidekick for security holes and bugs, and fix them. Use when the owner sends /safetycheck website, /safetycheck app or /safetycheck all.
argument-hint: "[website, app or all]"
---

Security and bug check of: $ARGUMENTS (nothing given: all)

**Website** (private repo `dankordigital/sidekick-site`; attach it with `add_repo`, read its `CLAUDE.md`, above all what's marked as still open): getting downloads without permission, the admin sign-in, the admin and mail apps' keys, forms, limits on guessing, what the server gives away, anything secret in git, what happens when a file is damaged or a service is down, and whether the privacy page is still true. Then look at the live site from outside.

**App** (this repo): pairing and encryption, what a paired device can read or write, everything the server accepts before pairing, file names and paths, updates, permissions, dependencies with known problems, secrets in git, failed CI runs, and crashes or dead ends.

How:

1. Read the code that decides; don't trust notes or comments. Try each hole for real, on a local copy. Only light, harmless requests to the live site: no floods, no guessing, no emails to real people.
2. Fix what's clearly a bug or hole, smallest change first, with a test that failed before. Run the project's checks. Website fixes go live with a push; app fixes are released as `CLAUDE.md` says.
3. **Ask first** when a fix changes what people can do, breaks updates or installed apps, costs money, or deletes something.
4. Report in plain words: what's fixed and live, what's still open with the worst first, what couldn't be checked. Never put details of an open hole in this public repo.
