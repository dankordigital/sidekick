---
name: post
description: Make a set of square images and a caption for a post about why Sidekick is worth getting. Use when the owner sends /post X or /post Instagram.
argument-hint: "[X or Instagram] [topic]"
---

Make a ready-to-post set of images for: $ARGUMENTS

No platform given: make it for both. No topic: why Sidekick is worth getting.

- **X:** 4 images (its limit), 1080×1080, that also work as a 2×2 grid. Caption under 280 characters.
- **Instagram:** a carousel of 5 to 7 images, 1080×1080. The first is a hook that makes you swipe, the last is the icon and getsidekick.app. Caption with up to 5 hashtags; links don't work in captions, so say "link in bio".

How:

1. One idea per image, a headline of at most 7 words, and one picture: the real app's screens (CI's renders, see `CLAUDE.md`), never a made-up screen. Good reasons: no more emailing yourself files, works without the internet, no account, encrypted, full quality, any size, phone controls the computer, Ping finds the phone, Windows, Mac, Linux, Android and iPhone.
2. Sidekick's look: #121212 page, #1c1c1c panels, Inter, white pills, one app colour per image, the "sk" icon. A set should look like a set, but not the same layout repeated.
3. Only what the app does today. No invented numbers, reviews or users, and nothing false about other apps. Downloads need an access code at the moment: check whether that's still so, and don't say "free" while it is.
4. Build them as HTML, render with Chromium at exactly the size above, and look at every image, also shrunk to phone size.
5. Send all the images in order, then the caption in a block to copy, and alt text for each image. You can't post them yourself: the owner does.
