---
name: advertisement
description: Make a video advertisement for Sidekick, tall (9:16) and wide (16:9). Use when the owner sends /advertisement, with or without an idea.
argument-hint: "[idea, theme or occasion]"
---

Make a finished video ad for Sidekick: $ARGUMENTS

1. **Start from the last one.** The source is in the private repo `dankordigital/sidekick-site`, `design/ads/` (attach the repo with `add_repo` if it's not here; read `design/ads/README.md`). Copy the newest folder to a new one named for this ad. No idea given: pick one that fits the season or the newest release, and say which.
2. **Write the script** (30–45 s): Hook, Problem, Solution, Demo, Objection, Payoff, Brand. Funny and human, spoken words, one gag that surprises. The first second must stop the scroll. Only claim what the app does today (check `CLAUDE.md`), no invented numbers or reviews.
3. **The voiceover.** If the owner's ElevenLabs connector is there, record it yourself: Lauren (`DODLEQrClDo8wCz460ld`), `eleven_v3`, one or two takes; check the credits first (`account_get_usage`), never buy any. On the free plan it may not be used in an ad: say so, and don't publish until the plan is paid and the take is made on it, or the owner decides otherwise. **No connector: ask for it.** Give one block to paste into ElevenLabs: voice **Lauren**, model **Eleven v3**, Stability **Natural**, with tags like `[excited]`, `[sighs]`, `[pause]`. Then end the turn and wait for the MP3; build the picture to it. **Always ask, also when told to ask nothing or when the owner is about to leave:** then put the ElevenLabs text in the first message, together with everything else needed (1 Jan 2027: an ad went out with the free local voice, and the owner didn't like it). Never publish an ad with the free local voice (Kokoro); it's only for trying out timings. No recording: make it with music and captions only, or let it wait. Never buy credits.
4. **Build it** to the word timings. The owner's taste: big text, the real app's look, smooth moving light in Sidekick's colours (never lava), motion that comes into focus, the big word clearly heard, the Sidekick icon on the end card with getsidekick.app.
5. **Check** still frames of every scene and every transition in both shapes: nothing cut off or overlapping, text readable on a phone, and clear of TikTok's buttons (keep text off the bottom fifth). Check the sound: voice above the music, about −14 LUFS, no clipping.
6. **Send** both MP4s, the tall one first, each as soon as it's done. Say plainly that you can't listen to it, so the owner should play it once. Offer a short caption for the post.
7. Commit the source to the private repo (no MP4s).
