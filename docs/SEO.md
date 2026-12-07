# SEO and AI-answer visibility log: screenclipai.com

Technical rules for the site (canonical URLs, hreflang, JSON-LD, sitemap, CSP hashes) live in [website.md](website.md#search-and-sharing). This file only logs the monthly check of what search engines and AI answers say about ScreenClip, plus content proposals. Nothing here is built or published without Ludo's OK.

Wording rule: ScreenClip is **source-available** under PolyForm Noncommercial 1.0.0 and free for noncommercial use. Never call it open source, on the site or in outreach.

## Monthly AI-recommendation check: 2026-12-07

Method: web search on Dec 7, 2026 (search-result pages plus the search engine's AI summary). ChatGPT, Perplexity, Google AI Overviews and AI Mode were not checked directly (no browser session). When they are, run AI Mode on its default model in a signed-out or free session and note the model, because paid users can pick a different one. Compare across several months before reacting to one result.

| Question | ScreenClip mentioned? | Who shows up instead |
|---|---|---|
| Best tools to send screenshot bug reports to AI coding agents (Mac, 2026) | **Yes**. screenclipai.com is the first result, and the AI summary recommends it for quick Mac bug reports routed to Claude Code or Codex | usewalkie.com and darnly.dev comparison lists, Dbugr, Sightline |
| ScreenClip Mac app (brand) | Yes. screenclipai.com, the GitHub repo, /support, the EveryDev.ai listing and the Show HN post are the top five, and the summary is accurate | n/a |

Notes:
- The two third-party comparison lists that rank for the category ([usewalkie.com](https://usewalkie.com/blog/agent-feedback-tools-compared/), 11 tools, prices checked Aug 16, 2026; [darnly.dev](https://darnly.dev/guides/best-bug-reporting-tools-for-ai-coding-agents/), 14 tools, updated Nov 10, 2026) don't include ScreenClip. Both are written by competing tool makers.
- The EveryDev.ai listing still shows version 1.0.0 (current 1.2.3). OnlinePresence is handling it.
- Search Console (Nov 29 to Dec 5): 1 click, 83 impressions (39 the week before), all on brand queries ("screenclip" 0/40). The queries "screenclip 2.7" (0/4) and "screenclip exe" (0/1) look like searches for other products with the same name; not verified. The Pages report shows 1 "Soft 404". The URL isn't in the summary, so check it in the Search Console UI. All 40 sitemap URLs return 200 with self canonicals.

### Weekly review 2026-12-07

- Since Nov 30, main has #159 (Release 1.2.3: version in all 10 locales, `softwareVersion` 1.2.3, CSP hashes) and #151 (app code only). Live: `softwareVersion` is 1.2.3, the visible version is 1.2.3, there are 6 FAQ questions in the `FAQPage` JSON-LD, and no "open source" wording appears. www 308s to the apex, and robots.txt allows all and lists the sitemap. No regressions.
- #160 (FAQ on agent context) is open and covers the one content idea from X this week, so it isn't repeated here.

### Content pass (proposal only)

Order: fix existing pages first, then new pages, then links.

1. **Fix existing (proposal):** the home title is "ScreenClip — Screenshot feedback for AI coding agents". Other products share the name (see the "screenclip exe" query), so adding the platform would make the result unambiguous, for example "ScreenClip for Mac — Screenshot feedback for AI coding agents". That would also need the localized titles and `og.png` checked. It needs Ludo's OK on the wording.
2. **Improved page:** `/ios` has no JSON-LD of its own. A `SoftwareApplication` node for ScreenClipKit, using only facts on the page (iOS 17 or later, Debug builds, sends to the Mac app), needs a new CSP hash in `website/vercel.json`. It's small, but it's a code change, so it waits for Ludo's go-ahead.
3. **Links and mentions (for OnlinePresence, drafts only):** ask usewalkie.com and darnly.dev to consider ScreenClip for their comparison lists, with facts from the site only (macOS 14+, Apple Silicon, Codex, Claude Code and Grok Bot, free for noncommercial use, source-available). Nothing is sent without Ludo's approval.
