# A simple status line for Claude Code

I have used a status line in Claude Code for about six months. This is a cleaned-up version of it, written to share: one line at the bottom of Claude Code with what I want to see the moment I switch to a session.

```
🤖 Opus 5.5 ⚡medium │ 5h ██░░░░ 43% ↻9m │ 7d ███░░░ 60% ↻3d │ ctx 306k/1000k (31%) │ 📁 my-app ⎇main* │ ❄️ 37°C │ 💠 11.4GB │ 🐳 2 │ ⏰ 11:20 SGT
```

| Part | What it shows |
|---|---|
| 🤖 model ⚡effort | Which model this session runs, and how hard it thinks |
| 5h | Your 5-hour usage limit, used so far, and ↻ time until it resets (subscription plans only) |
| 7d | Your weekly usage limit, used so far, and ↻ time until it resets (subscription plans only) |
| ctx | Tokens used in this session's context window, out of its size, and the percent |
| 📁 ⎇ | The folder this session works in, and its git branch (* = uncommitted changes) |
| 💠 | Memory (RAM) in use on your computer |
| ❄️ 🌡️ 🔥 💥 | Chip temperature, with an icon: ❄️ under 60°C, 🌡️ 60-79, 🔥 80-94, 💥 95 and up (macOS with the optional helper; Linux, see below) |
| 🐳 | Running Docker containers (only shown when there are some) |
| ⏰ | Your local time and short time zone name (SGT, EST, JST...). Set `STATUSLINE_TZ` to use your own label. |

With an API key instead of a subscription, the 5h and 7d parts stay hidden.

## Set it up (about 2 minutes)

1. Install `jq` if you don't have it: `brew install jq` (Mac) or `sudo apt install jq` (Ubuntu/Debian). The script also uses `git` and `perl` when they are there (both come with macOS and most Linux systems); without them, the branch and Docker parts just stay hidden.
2. Save `statusline.sh` as `~/.claude/statusline.sh` and make it runnable:
   ```
   chmod +x ~/.claude/statusline.sh
   ```
3. Add this to `~/.claude/settings.json` (merge it in if the file already has settings):
   ```json
   {
     "statusLine": {
       "type": "command",
       "command": "~/.claude/statusline.sh"
     }
   }
   ```
4. Start a new Claude Code session. The line shows at the bottom.

If the line is almost empty (only memory and time), `jq` is missing or not on your PATH.

Prefer to let Claude do it? Type `/statusline` in Claude Code and paste this README.

## Optional: chip temperature on a Mac

macOS has no simple built-in command to read the chip temperature without `sudo`. `soc-temp.c` is a small helper that reads it. Build it once, from this repo's folder (needs Xcode Command Line Tools: `xcode-select --install`):

```
clang -O2 -o ~/.claude/soc-temp soc-temp.c -framework CoreFoundation -framework IOKit
```

The status line finds `~/.claude/soc-temp` by itself. No helper, no temperature; nothing else changes.

**What the number means:** the hottest reading among the Apple chip's own sensors (the "SoC", system on a chip: CPU, GPU and more on one chip). It is one number for the chip, not a separate CPU or GPU temperature, and not the battery or the case. It is a quick "is my Mac working hard?" signal, useful when you run local models.

The helper uses undocumented macOS calls, so a future macOS update may break it. If it stops working, the temperature just disappears.

Credit: reading Apple Silicon sensors this way (IOHID, usage page 0xff00, usage 5) is a known technique used in several open-source tools, for example [gopsutil](https://github.com/shirou/gopsutil). `soc-temp.c` is a short version written for this repo.

## What depends on your machine

The block marked "Machine-specific part" in the script reads memory, temperature and Docker. Memory and temperature work on macOS and Linux; anywhere else they stay empty and the rest of the line still shows.

- **macOS:** memory works out of the box; temperature needs the helper above.
- **Linux:** memory via `free`; temperature from `/sys/class/thermal/thermal_zone0/temp`. Which zone is the CPU differs between machines.
- **Windows:** not tried. The script needs bash (for example WSL or Git Bash); I don't know yet how Claude Code runs it there.

**Tested on:** macOS on Apple Silicon (default bash 3.2). **Not tested** on Linux, Windows or Intel Macs. Reports welcome.

## It does not replace Activity Monitor

This is a glance, refreshed from time to time, not a full monitor. For detail (which app uses the memory, per-core load, GPU history), open Activity Monitor on a Mac, or `htop` on Linux.

## Make it yours

Ask Claude Code something like "add this session's cost to my status line", then "show me what you changed".

## License

MIT (see LICENSE). Provided as is, with no support promised.
