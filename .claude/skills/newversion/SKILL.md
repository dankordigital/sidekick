---
name: newversion
description: Build and release a new version of Sidekick with the changes the owner describes. Use when the owner sends /newversion or /update followed by what to add or change.
argument-hint: "[what the new version should have or change]"
---

Make and release a new version of Sidekick with: $ARGUMENTS

1. Nothing described: list what's finished but not released yet (`git log` since the last tag) and ask what else should go in.
2. Pull first. Read `CLAUDE.md` and, for the release itself, `VERSIONS.md`. Ask only about choices that are really the owner's; otherwise pick the sensible one and say so.
3. Build it for all five platforms (Windows, Mac, Linux, Android, iPhone), in the app's look, with every new text through `tr`/`trn` in all languages. If a platform can't do it, say so in the app and to the owner.
4. Check: format, analyze, tests, and look at the changed screens at phone, tablet and computer size.
5. Release as "Releasing" in `CLAUDE.md` says: push, wait for CI to be green, next version number (patch for fixes, minor for features, unless the owner names one), run the release, add it to `VERSIONS.md` and `HISTORY.md`. Then check that the release has all its files and that the website offers it.
6. If the website, its demo, the privacy policies or the install guides are no longer true, update them too.
7. Tell the owner what's new in a few plain lines, and what only a real device can confirm.
