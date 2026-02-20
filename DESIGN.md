# Anno OpenClaw Skill — Design Document

**Date:** 2026-02-17
**Author:** Evolving Intelligence AI
**Status:** Draft

---

## 1. The Problem: OpenClaw Burns Tokens on Web Content

OpenClaw is the fastest-growing open-source AI agent (200K+ GitHub stars in 84 days). It turns LLMs into persistent personal assistants across Discord, Slack, Telegram, WhatsApp, and more. But it has a critical cost problem.

### Token Consumption Reality

- Context accumulates indefinitely — every new request re-sends the full conversation history
- A simple heartbeat check every 30 minutes sends ~120K tokens at ~$0.75/request
- Users routinely report $50-$200/month in API costs; outliers hit $200/day
- Web content is one of the largest context polluters: a single BBC article is 86K tokens of raw HTML

### Where Anno Fits

When OpenClaw fetches a web page today, it gets raw HTML — tens or hundreds of thousands of tokens of markup, scripts, ads, and navigation. That entire blob enters the context window. Every subsequent message in that session re-sends it.

**Anno reduces web content to clean structured text. Average: 93% fewer tokens.**

| Page Type | Raw HTML | Anno | Savings |
|-----------|----------|------|---------|
| News (BBC) | 86,399 tok | 806 tok | 99.1% |
| Docs (MDN) | 54,682 tok | 1,925 tok | 96.5% |
| Wiki (AI article) | 303,453 tok | 2,806 tok | 99.1% |
| Forum (Stack Overflow) | 287,846 tok | 1,661 tok | 99.4% |
| Tables (Wikipedia) | 291,843 tok | 792 tok | 99.7% |

**For a user who fetches 10 web pages/day, Anno could save 500K-2M tokens/day** — potentially $10-$50/day in API costs.

---

## 2. Strategic Positioning

### Target Audience

OpenClaw's user base is **not primarily developers**. Many are "vibe coders" and non-technical users who adopted OpenClaw because it works through familiar messaging apps. The skill must:

1. **Install with zero configuration** — `npm install` or brew, one env var at most
2. **Activate automatically** — the LLM should choose Anno over raw fetch without user intervention
3. **Work with any LLM provider** — not just Anthropic (OpenAI hired OpenClaw's creator; the ecosystem is provider-agnostic)

### Competitive Positioning

Anno is **not** another summarizer. The `summarize` skill already exists in OpenClaw. Anno's differentiation:

| Feature | Raw fetch | summarize.sh | Anno |
|---------|-----------|-------------|------|
| Token reduction | 0% | 80-95% (lossy) | 93% (lossless content) |
| Preserves structure | N/A | No (prose summary) | Yes (headings, lists, tables, links) |
| Confidence scoring | No | No | Yes (ensemble + quality score) |
| Batch processing | Manual | No | Yes (up to 10 URLs parallel) |
| JavaScript rendering | No | Via Firecrawl ($) | Built-in (Playwright) |
| Crawling | No | No | Yes (depth + page limits) |
| Cost | Free (tokens expensive) | API key required | Self-hosted (free) |

**Positioning statement:** "Anno is the web content layer for OpenClaw. It makes every web fetch 90%+ cheaper by extracting clean content before it hits your LLM context window."

### Why Non-Developers Will Adopt It

1. **Pain is visceral** — API bills are the #1 complaint in OpenClaw communities
2. **Savings are immediate and measurable** — Anno can report token reduction on every fetch
3. **No behavior change required** — once installed, the LLM automatically routes web fetches through Anno
4. **One-time setup** — install Anno, start the server, done

---

## 3. Architecture: How It Works

### Option A: Sidecar Service (Recommended)

```
User → OpenClaw Gateway → LLM decides to fetch web content
                            ↓
                       Anno Skill (SKILL.md)
                            ↓
                       curl → Anno HTTP API (localhost:5213)
                            ↓
                       Clean structured text back to LLM
```

Anno runs as a **sidecar service** alongside the OpenClaw Gateway. The skill is a SKILL.md file that teaches the LLM to use `curl` to call Anno's HTTP API instead of fetching pages directly.

**Why sidecar:**
- Anno already has a production HTTP API with streaming, batch, and crawl endpoints
- No code changes to OpenClaw itself
- Works with any LLM provider (the skill is just prompt instructions + curl commands)
- User can run Anno on the same machine or a separate server
- Matches OpenClaw's architecture pattern (skills are text-based instructions, not code plugins)

### Option B: npm Package (Future)

For tighter integration, Anno could be imported as a Node.js library within an OpenClaw extension. This would bypass HTTP overhead but requires OpenClaw extension development (TypeScript, lives in `extensions/` not `skills/`). This is a future option once the skill proves product-market fit.

### Deployment Topology

```
Dedicated Ubuntu Server (i5, 24GB DDR5, 500GB SSD)
├── OpenClaw Gateway (Node.js, port 18789)
├── Anno Server (Node.js, port 5213)
├── Redis (optional, for Anno caching)
└── Chromium (for Anno's Playwright rendering)
```

Both services are lightweight Node.js processes. Anno's memory footprint is ~100MB idle, ~300MB when rendering with Playwright. The dedicated server has plenty of headroom.

---

## 4. Skill Implementation

### SKILL.md

The core deliverable. Based on analysis of 51 existing OpenClaw skills, here is the proposed skill:

```markdown
---
name: anno
description: >-
  Extract clean, structured content from web pages with 93% fewer tokens
  than raw HTML. Use Anno instead of directly fetching web pages to
  dramatically reduce context window usage and API costs. Supports
  single URLs, batch fetching (up to 10), and full site crawling.
homepage: https://github.com/evo-hydra/anno
metadata:
  {
    "openclaw":
      {
        "emoji": "📄",
        "requires": { "bins": ["curl"] },
        "primaryEnv": "ANNO_BASE_URL",
      },
  }
---

# Anno — Web Content Extraction

Extract clean, structured text from any web page. Reduces token usage
by 90-99% compared to raw HTML. Always use Anno when you need to read
web pages — it saves massive amounts of tokens and money.

## When to use (trigger phrases)

Use this skill INSTEAD of directly fetching any web page. Trigger on:

- Any URL the user shares or asks you to read/check/summarize
- "fetch this page", "read this article", "what does this page say"
- "get content from [URL]", "extract [URL]"
- "check this website", "look at this link"
- Research tasks that involve reading web pages
- Heartbeat tasks that monitor web pages

IMPORTANT: Do NOT use curl to fetch raw HTML from websites. Always
route through Anno to save tokens. A single web page can be 50,000-
300,000 tokens of raw HTML. Anno reduces that to 800-3,000 tokens.

## Setup

Anno runs as a local service. Default: http://localhost:5213

### Quick install

Option 1 — npm (recommended):
```bash
npm install -g @evointel/anno --legacy-peer-deps
anno start
```

Option 2 — from source:
```bash
git clone https://github.com/evo-hydra/anno.git
cd anno && npm install --legacy-peer-deps && npm run build
npm start
```

Verify it's running:
```bash
curl -s http://localhost:5213/health | head -c 200
```

Set the base URL if not using default:
```bash
export ANNO_BASE_URL=http://localhost:5213
```

## Fetch a single page

```bash
curl -s -X POST "${ANNO_BASE_URL:-http://localhost:5213}/v1/content/fetch" \
  -H "Content-Type: application/json" \
  -d "{\"url\": \"URL_HERE\"}" 2>&1 | head -c 8000
```

The response is NDJSON (newline-delimited JSON). Each line is a JSON
object with a `type` field. Look for `type: "content"` for the
extracted text. Key fields in the content event:

- `content` — the clean extracted text (markdown format)
- `title` — the page title
- `confidence` — extraction quality score (0-1)
- `tokenReduction` — percentage of tokens saved vs raw HTML

## Fetch with JavaScript rendering (SPAs, dynamic sites)

For sites that require JavaScript to load content:

```bash
curl -s -X POST "${ANNO_BASE_URL:-http://localhost:5213}/v1/content/fetch" \
  -H "Content-Type: application/json" \
  -d "{\"url\": \"URL_HERE\", \"options\": {\"render\": true}}" 2>&1 | head -c 8000
```

## Batch fetch (up to 10 URLs at once)

When you need multiple pages, batch them for efficiency:

```bash
curl -s -X POST "${ANNO_BASE_URL:-http://localhost:5213}/v1/content/batch-fetch" \
  -H "Content-Type: application/json" \
  -d "{\"urls\": [\"URL1\", \"URL2\", \"URL3\"]}" 2>&1 | head -c 16000
```

## Crawl a website

For broader research, crawl multiple pages from a site:

```bash
curl -s -X POST "${ANNO_BASE_URL:-http://localhost:5213}/v1/crawl" \
  -H "Content-Type: application/json" \
  -d "{\"url\": \"URL_HERE\", \"options\": {\"maxDepth\": 2, \"maxPages\": 10}}"
```

Check crawl status:
```bash
curl -s "${ANNO_BASE_URL:-http://localhost:5213}/v1/crawl/JOB_ID"
```

Get crawl results:
```bash
curl -s "${ANNO_BASE_URL:-http://localhost:5213}/v1/crawl/JOB_ID/results" | head -c 16000
```

## Token savings reference

| Page Type | Raw HTML | Anno | Reduction |
|-----------|----------|------|-----------|
| News | 86,399 tok | 806 tok | 99.1% |
| Docs | 54,682 tok | 1,925 tok | 96.5% |
| Wiki | 303,453 tok | 2,806 tok | 99.1% |
| Forum | 287,846 tok | 1,661 tok | 99.4% |
| Blog | 21,510 tok | 2,647 tok | 87.7% |

Average: 93% reduction across 20 benchmark pages.

## Health check

```bash
curl -s "${ANNO_BASE_URL:-http://localhost:5213}/health"
```

## Notes

- Anno extracts content, it does not summarize. The full article
  text is preserved — just without HTML markup, scripts, ads, and
  navigation.
- For pages that are already minimal (plain text, small HTML), Anno
  may not provide significant reduction. That's fine — it still
  returns clean text.
- Anno respects robots.txt by default.
- If Anno is not running, fall back to direct curl but warn the user
  about increased token usage.
```

### Key Design Decisions in the SKILL.md

1. **Strong trigger language** — "ALWAYS use Anno when you need to read web pages" and "Do NOT use curl to fetch raw HTML." LLMs follow strong directives. This ensures the LLM routes through Anno without user intervention.

2. **Token savings table** — Concrete numbers help the LLM explain the value when users ask "why is this skill installed?"

3. **Fallback behavior** — If Anno isn't running, the skill instructs the LLM to warn about increased costs. This avoids blocking the user.

4. **`head -c 8000`** — Pipes output through head to prevent huge responses from overwhelming the context. The LLM can request more if needed.

5. **ANNO_BASE_URL env var** — Matches OpenClaw's pattern of environment-variable-based configuration. Default is localhost:5213 so zero config for the common case.

6. **No binary requirement beyond curl** — curl is universally available. This means the skill works immediately on any system without installing Anno CLI tools. The user just needs the Anno server running.

---

## 5. Installation & Distribution

### Phase 1: Local Skill (Now)

Copy the SKILL.md into the user's OpenClaw skills directory:

```bash
mkdir -p ~/.openclaw/skills/anno
cp SKILL.md ~/.openclaw/skills/anno/SKILL.md
```

Or clone directly:

```bash
cd ~/.openclaw/skills
git clone https://github.com/evo-hydra/openclaw-anno.git anno
```

### Phase 2: ClawHub Publication (After Validation)

Publish to ClawHub so any OpenClaw user can install with:

```bash
openclaw skill install anno
```

Requirements for ClawHub publication:
- GitHub account at least 1 week old (we have evo-hydra)
- Valid SKILL.md with frontmatter
- Basic validation passes (valid JSON metadata, required fields)

### Phase 3: Built-in Skill (Aspirational)

If adoption is strong, submit a PR to `openclaw/openclaw` to include Anno in the default skills directory (like `weather`, `github`, etc.). This would make Anno available out-of-the-box for all OpenClaw users.

---

## 6. Making the LLM Choose Anno

The critical challenge: **how do we ensure the LLM uses Anno instead of fetching pages directly?**

### Strategy 1: Strong SKILL.md Directives (Primary)

The SKILL.md uses imperative language:
- "Use this skill INSTEAD of directly fetching any web page"
- "Do NOT use curl to fetch raw HTML from websites"
- "Always route through Anno to save tokens"

This works because OpenClaw injects all active skill descriptions into the system prompt. The LLM sees these instructions on every turn.

### Strategy 2: Token Savings Framing (Reinforcement)

The skill emphasizes cost savings — LLMs are trained to be helpful, and reducing costs is clearly helpful. Including concrete numbers ("99.1% reduction") makes the benefit undeniable.

### Strategy 3: Trigger Phrase Coverage

The "When to use" section covers broad triggers:
- Any URL shared by the user
- Any research task
- Any monitoring/heartbeat task involving web pages

This ensures the skill activates on the widest possible range of web-fetch scenarios.

### Strategy 4: Graceful Degradation

If Anno is down, the skill tells the LLM to fall back to direct fetch with a warning. This prevents the skill from breaking the user's workflow while still nudging them to keep Anno running.

---

## 7. Development Roadmap

### Milestone 1: MVP Skill (This Week)

- [x] Research OpenClaw skill format
- [x] Design document (this file)
- [x] Create SKILL.md (with install metadata for auto-install)
- [ ] Test with local OpenClaw installation
- [ ] Verify LLM correctly routes web fetches through Anno
- [ ] Test with multiple LLM providers (Claude, GPT, Gemini)

### Milestone 2: Polish & Publish (Next Week)

- [x] Add `anno setup openclaw` command (+ 9 other platforms: Cursor, Windsurf, VS Code, ChatGPT, Gemini, Grok, Kimi K, Ollama)
- [x] Create systemd/launchd service file for Anno (matches OpenClaw's daemon pattern)
- [ ] Write ClawHub listing description
- [ ] Publish to ClawHub
- [x] Create setup guide for non-developers (README.md + install.sh)

### Milestone 3: Deep Integration (Month 2)

- [ ] OpenClaw extension (TypeScript, `extensions/anno/`) for direct API calls without curl
- [ ] Integration with OpenClaw's model-usage skill for token savings reporting
- [ ] Heartbeat optimization: detect when heartbeat checks fetch web pages and auto-route through Anno
- [ ] MCP bridge: expose Anno as an MCP server within OpenClaw's MCP infrastructure

### Milestone 4: Ecosystem (Month 3+)

- [ ] Submit PR to include Anno in OpenClaw's default skills
- [ ] Blog post: "How Anno Saves OpenClaw Users $X/month"
- [ ] OpenClaw community showcase
- [ ] Integration with OpenClaw's `session-logs` skill for token savings analytics

---

## 8. Risk Assessment

### Technical Risks

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Anno server not running | Medium | Medium | Fallback to direct fetch + warning |
| Port conflict (5213) | Low | Low | Configurable via ANNO_BASE_URL |
| Playwright not installed | Medium | Low | Rendering is optional; most pages work without it |
| Anno returns error | Low | Low | SKILL.md instructs fallback |
| Large pages overwhelm context | Medium | Medium | `head -c 8000` truncation in SKILL.md |

### Market Risks

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| OpenClaw adds native content extraction | Medium | High | Ship fast, build community, become the standard |
| ClawHub supply chain concerns | Medium | Medium | Anno is open-source, verifiable, from known org |
| OpenClaw ecosystem changes after OpenAI acquisition | Medium | Medium | Keep Anno provider-agnostic |
| summarize.sh absorbs Anno's use case | Low | Medium | Different value prop (extraction vs. summarization) |

### Security Considerations

- Anno includes SSRF protection (blocks internal/private network requests)
- Anno respects robots.txt by default
- Anno does not handle authentication — no risk of credential leakage
- No API keys required to run (self-hosted)
- ClawHub had 341 malicious skills found — our skill is open-source and verifiable

---

## 9. Success Metrics

1. **Adoption**: 100+ ClawHub installs within first month
2. **Token savings**: Users report measurable reduction in API bills
3. **LLM routing**: >90% of web fetches go through Anno (not direct curl)
4. **Retention**: Users keep the skill installed after 30 days
5. **Community**: Featured in "awesome-openclaw-skills" list

---

## 10. File Structure (This Repository)

```
openclaw-anno/
├── DESIGN.md          ← This document
├── SKILL.md           ← The OpenClaw skill definition
├── README.md          ← User-facing setup guide
├── install.sh         ← One-line installer script
└── service/
    ├── anno.service   ← systemd unit file
    └── com.evointel.anno.plist  ← macOS launchd plist
```

---

## Appendix A: OpenClaw Skill Format Reference

Skills are defined by a single `SKILL.md` file with YAML frontmatter:

```yaml
---
name: skill-name                    # Required. Lowercase, hyphenated.
description: One-line description   # Required. What the skill does.
homepage: https://example.com       # Optional. Link to docs/repo.
metadata:
  openclaw:
    emoji: "📄"                     # Display emoji in ClawHub
    requires:                       # Runtime requirements
      bins: ["curl"]                # Required binaries
      env: ["API_KEY"]              # Required env vars
    primaryEnv: "API_KEY"           # Main config env var
    install:                        # Installation instructions
      - id: npm
        kind: node
        package: "@evointel/anno"
        bins: ["anno"]
        label: "Install Anno (npm)"
---
```

The body is Markdown that gets injected into the LLM's system prompt when the skill is active. It should contain:
- **When to use** — trigger phrases and conditions
- **Quick start** — minimal commands to get started
- **Common operations** — the main commands/APIs
- **Notes** — edge cases, limitations, tips

## Appendix B: Key OpenClaw Architecture Details

- **Gateway**: WebSocket server at `ws://127.0.0.1:18789`
- **Skills directory**: `~/.openclaw/skills/` (user) or `skills/` in the repo
- **Extensions**: TypeScript plugins in `extensions/`, declared in `package.json`
- **Config**: `openclaw config set key value`
- **Cron**: `openclaw cron add` for scheduled tasks
- **Runtime**: Node.js >= 22, TypeScript, pnpm
- **Test suite**: 4,156 tests across 600 files

## Appendix C: Sources

- [OpenClaw GitHub](https://github.com/openclaw/openclaw)
- [OpenClaw Docs](https://docs.openclaw.ai/)
- [OpenClaw Wikipedia](https://en.wikipedia.org/wiki/OpenClaw)
- [ClawHub GitHub](https://github.com/openclaw/clawhub)
- [OpenClaw Token Cost Guide](https://help.apiyi.com/en/openclaw-token-cost-optimization-guide-en.html)
- [NotebookCheck: OpenClaw Token Costs](https://www.notebookcheck.net/Free-to-use-AI-tool-can-burn-through-hundreds-of-Dollars-per-day-OpenClaw-has-absurdly-high-token-use.1219925.0.html)
- [Kaspersky: OpenClaw Security](https://www.kaspersky.com/blog/openclaw-vulnerabilities-exposed/55263/)
- [Anno GitHub](https://github.com/evo-hydra/anno)
- [Anno npm](https://www.npmjs.com/package/@evointel/anno)
