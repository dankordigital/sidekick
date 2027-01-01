---
name: post
description: Make a ready-to-publish post about Sidekick for X, Instagram or Reddit, with pictures and text. Use when the owner sends /post X, /post Instagram or /post Reddit, with or without a topic.
argument-hint: "[X, Instagram or Reddit] [topic or subreddit]"
---

Make a ready-to-publish post for: $ARGUMENTS

No platform given: ask which. No topic: why Sidekick is worth getting.

## X and Instagram: pictures and a caption

- **X:** 4 or 5 images, 1080×1080 (made at double size). The feed may cut them to a wide strip, so keep the words in the middle 55% of the height. Text under 280 characters that ends with a question anyone can answer. No hashtags; the address goes on the last picture, not in the text.
- **Instagram:** 5 to 7 images to swipe through, 1080×1080, JPEG for publishing. The first is a hook, the last is the icon and getsidekick.app. Up to 5 hashtags; say "link in bio".

1. One idea per image, a headline of at most 7 words, and one picture: the app's real screens (CI's renders, or sharper captures of the website's demo), never a made-up one.
2. Sidekick's look: near-black, Inter, white pills, one app colour glowing per image, the "sk" icon. A set should look like a set, but not the same layout repeated.
3. Build them as HTML, render with Chromium, and look at every image, also small and cropped the way the feed does it.

## Reddit: a text post for one community at a time

1. **Check the account first** (Composio): age, karma, and whether the last posts are visible (`removed_by_category` empty). If the last one was hidden or the account is under a week old, don't publish: write the post, say why it waits, and suggest helpful comments to build karma.
2. **Read that subreddit's rules and labels now**, they change. Promotion banned, AI-written posts banned, or karma or age too low: say so and suggest another. Never work around a rule or a filter.
3. **One subreddit per post and every few days**, each written fresh for that community. Never the same text in several.
4. **Write like a person who made something:** a plain title without hype, the problem, what it does in a few bullets, what it does NOT do, where it stands, the demo link and the site, then a real question. Use "we" and say we make it. Never invent a personal story, users or numbers.
5. After publishing, check that others can see it. If Reddit hid it, stop, tell the owner, and give them a short message for the moderators.

## Always

- **Only what's true today.** Check `CLAUDE.md` for what the app does, and the live website for whether Sidekick is out, coming soon or needs a code. Never state a price or a date the owner hasn't given. Test that what the post links to works (the wishlist form, the demo).
- **Send the finished pictures and text first.** Publish only after a clear yes to that post; for a set time, use a timer plus a backup.
- **Publishing:** PostDovo (connector, since 1 Jan 2027) for Instagram, TikTok, YouTube and X; Composio for Reddit only. The same accounts are still in Composio too, so look at what's already up before posting. PostDovo: up to 10 posts a day per platform, videos up to 100 MB, Instagram and TikTok carousels of 4 to 10 pictures. YouTube videos come out private unless its publishing defaults say public: check after posting. X costs PostDovo credits (150 text, 300 with a picture or video, 200 more with a link): say the price first, or give the owner a ready-filled link (`https://x.com/intent/post?text=…`).
- Instagram wants AI-made realistic voices or pictures marked as such: do it.
