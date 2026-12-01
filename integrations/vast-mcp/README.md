# Timewalk from Claude, through a Vast.ai MCP

Ask Claude: *"Make a Timewalk world from this photo: <link>"*. It rents the cheapest fitting GPU, builds the world and the GPU stops itself.

This uses [groupthink-dev/vastai-blade-mcp](https://github.com/groupthink-dev/vastai-blade-mcp) (MIT, 16 Vast tools) plus a patch that adds:

- `timewalk_build_world`: photo link + title in. Picks the cheapest single 96 GB GPU under your cap, rents it from the public Timewalk template with your photo, and returns the instance ID and expected cost (full ~70 min, quick ~50 min).
- `timewalk_world_status`: building or stopped, and cost so far.
- Spend guards in code on every rental: price cap (`VASTAI_MAX_DPH`, default $3/hr), no multi-GPU offers unless allowed, and the balance must cover an hour.
- Two upstream fixes: GPU memory filters now mean GB (before, `{gte:96}` matched every GPU), and template rentals keep the template's image.

## Install

```bash
git clone https://github.com/safwaankira/timewalk && cd timewalk
bash integrations/vast-mcp/install.sh        # builds into ~/vastai-timewalk-mcp
```

Add it to Claude Desktop or Claude Code (`claude mcp add` or the JSON config):

```json
{
  "mcpServers": {
    "vastai": {
      "command": "node",
      "args": ["/Users/you/vastai-timewalk-mcp/dist/index.js"],
      "env": {
        "VASTAI_API_KEY": "your Vast API key (cloud.vast.ai/cli)",
        "VASTAI_WRITE_ENABLED": "true",
        "VASTAI_MAX_DPH": "2"
      }
    }
  }
}
```

## Use

> Make a Timewalk world from https://example.org/old-street.jpg called "Park Street, 1890s", quick mode.

Claude calls `timewalk_build_world` (it must pass `confirm: true`, so it asks you first), then `timewalk_world_status` to follow along. Add a Hugging Face write token to get your own live site at `<you>-timewalk.static.hf.space`; without one, the world opens in the instance's SplatKit app and the GPU stops 30 minutes after the build.

## Status

The guards and env parsing are unit-tested (`tests/utils/timewalk.test.ts` in the patch). A live rental through the MCP hasn't been run yet; the same templates built both worlds on the live site.
