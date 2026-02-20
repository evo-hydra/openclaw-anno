# Anno for OpenClaw

Web content extraction skill for [OpenClaw](https://github.com/openclaw/openclaw). Reduces token usage by **93%** on web page fetches by extracting clean, structured text before it hits your LLM context window.

| Page Type | Raw HTML | With Anno | Savings |
|-----------|----------|-----------|---------|
| News (BBC) | 86,399 tok | 806 tok | 99.1% |
| Docs (MDN) | 54,682 tok | 1,925 tok | 96.5% |
| Wiki | 303,453 tok | 2,806 tok | 99.1% |
| Forum (SO) | 287,846 tok | 1,661 tok | 99.4% |
| Blog | 21,510 tok | 2,647 tok | 87.7% |

## Install

### Option 1: Anno CLI (recommended)

```bash
npm install -g @evointel/anno --legacy-peer-deps
anno setup openclaw
anno start
```

### Option 2: One-line installer

```bash
curl -fsSL https://raw.githubusercontent.com/evo-hydra/openclaw-anno/main/install.sh | bash
```

### Option 3: Manual

```bash
mkdir -p ~/.openclaw/skills/anno
curl -fsSL https://raw.githubusercontent.com/evo-hydra/openclaw-anno/main/SKILL.md \
  -o ~/.openclaw/skills/anno/SKILL.md
```

Then restart OpenClaw to pick up the skill.

## How it works

Anno runs as a local HTTP service (port 5213) alongside your OpenClaw Gateway. Once the skill is installed, your LLM automatically routes web fetches through Anno instead of fetching raw HTML directly.

```
User shares URL in chat
  -> OpenClaw LLM sees the Anno skill instructions
  -> LLM calls Anno API via curl (localhost:5213)
  -> Anno extracts clean content (headings, text, tables, links)
  -> LLM receives 800-3,000 tokens instead of 50,000-300,000
```

No behavior change required. The LLM handles the routing automatically.

## Keep Anno running

To ensure Anno is always available when OpenClaw needs it:

### Linux (systemd)

```bash
sudo cp service/anno.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now anno
```

### macOS (launchd)

```bash
cp service/com.evointel.anno.plist ~/Library/LaunchAgents/
launchctl load ~/Library/LaunchAgents/com.evointel.anno.plist
```

## Anno vs summarize

Both skills can coexist. They serve different purposes:

| | Anno | summarize |
|---|---|---|
| **What it does** | Extracts full content (lossless) | Summarizes to prose (lossy) |
| **Structure** | Preserves headings, tables, lists, links | Prose paragraph |
| **Token reduction** | 93% average | 80-95% |
| **Dependencies** | Self-hosted, free | Requires API key |
| **Batch/Crawl** | Yes (up to 10 URLs, full site crawl) | No |
| **JS rendering** | Built-in (Playwright) | Via Firecrawl ($) |

Use **Anno** when you want to read a page properly. Use **summarize** when you want the gist.

## Configuration

The only configuration is the Anno server URL:

```bash
export ANNO_BASE_URL=http://localhost:5213  # default, usually not needed
```

## Verify

```bash
# Check Anno is running
curl -s http://localhost:5213/health

# Test extraction
curl -s -X POST http://localhost:5213/v1/content/fetch \
  -H "Content-Type: application/json" \
  -d '{"url": "https://example.com"}' | head -c 2000
```

## Links

- [Anno](https://github.com/evo-hydra/anno) - Web content extraction engine
- [Anno on npm](https://www.npmjs.com/package/@evointel/anno)
- [OpenClaw](https://github.com/openclaw/openclaw) - AI assistant gateway
- [DESIGN.md](./DESIGN.md) - Technical design document

## License

MIT
