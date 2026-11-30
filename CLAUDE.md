# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**Claude Code Custom Status Line** is a rich, context-aware status line for Claude Code that displays:
- Current git branch and worktree detection
- Token consumption tracking with visual progress bar
- Session time tracking and multi-session awareness
- Last user message for context recall
- Optional audio notifications via the voice-reminder plugin

The project uses Go 1.21+ with a modular architecture separating concerns into reusable packages in `pkg/`.

## Quick Commands

### Build & Installation
```bash
make build                # Compile Go binaries
make install              # Interactive install (recommended, includes audio setup)
make install-simple       # Simple install (status line only, no audio)
make clean                # Remove compiled output
```

### Development
```bash
make test                 # Run tests
make fmt                  # Format code with gofmt
make lint                 # Run gofmt + golangci-lint checks
make install-hooks        # Install Git pre-commit/pre-push hooks
make uninstall            # Completely remove all installations
```

### Single Test
```bash
go test -v -run TestNamePattern ./path/to/package
# Example: go test -v -run TestGetBranch ./pkg/git
```

## Project Architecture

The codebase follows a clear separation of concerns:

### Key Directories

- **`cmd/`** - Application entry points
  - `cmd/statusline/` - Main status line binary (reads JSON from Claude Code via stdin)
  - `cmd/voice-reminder/` - Voice reminder plugin binary

- **`pkg/`** - Reusable packages (the core logic)
  - `pkg/git/` - Git branch detection, worktree checking, 5-second caching
  - `pkg/context/` - Token usage analysis and progress bar generation
  - `pkg/session/` - Time tracking, multi-session detection, daily accumulation
  - `pkg/statusline/` - Core formatting, color definitions, message extraction
  - `pkg/voicereminder/` - Audio notification handling (optional plugin)

- **`scripts/`** - Installation and wrapper scripts
  - `install.sh` - Interactive installer
  - `statusline-wrapper.sh` - Wrapper script called by Claude Code
  - `statusline.sh` - Bash fallback implementation

- **`docs/`** - Documentation with feature guides and architecture details

### Data Flow

```
Claude Code
    ↓
JSON Input (stdin) containing session metadata
    ↓
cmd/statusline/main.go parses and coordinates:
    ├─ pkg/git.GetBranch() [cached 5 sec] or input.Worktree structured data
    ├─ pkg/session.CalculateTotalHours()
    ├─ pkg/context.Analyze(path, maxTokens) [configurable via STATUSLINE_MAX_TOKENS]
    └─ pkg/statusline.ExtractUserMessage()
    ↓
Results collected via channels
    ↓
Formatted status line output to stdout
```

### Design Principles

1. **Concurrent processing**: Git, context, and session data fetched in parallel goroutines
2. **Smart caching**: Git branch cached to avoid performance overhead
3. **Graceful degradation**: Missing data (failed git calls, missing files) doesn't break output
4. **Efficient I/O**:
   - Only last 100-200 lines of transcript read
   - Uses structured JSON parsing
5. **Modular testing**: Each package independently testable with unit tests

## Important Implementation Details

### Git Module (`pkg/git/`)
- Uses 5-second cache with mutex to reduce `git` command calls
- Detects worktrees via `.worktrees/` directory structure
- Gracefully handles non-git directories by returning empty string

### Context Module (`pkg/context/`)
- Analyzes transcript to estimate token count
- `AnalyzeDetailedFromLines(lines, maxTokens)` - returns `ContextData` with bar, info, percentage
- `InferModelFromLines(lines)` - reads `message.model` from last usage entry; used for mixed-model sessions
- `maxTokens` (denominator) resolution chain (`resolveMaxTokens()`, `cmd/statusline/main.go`; later layers override earlier):
  1. Model inference: transcript `message.model` (preferred for mixed-model sessions) → `input.Model.ID` fallback → `contextWindowForModel()`
  2. **Validated `input.ContextWindow.ContextWindowSize`** (`contextWindowFromInput()`): trusted as denominator **only** when it equals a known capacity (200K or 1M) **and is non-demoting** (`inputWindow >= contextWindowForModel()`). It can rescue an under-estimate (an unrecognized 1M model inferred as 200K) but never demotes a true 1M window to 200K — because the field's semantics are not yet verified against a real payload, and demotion is the dangerous `#35/#36` inflated-% direction. The allow-set rejects legacy current-usage values and the model-inference layer remains the fallback — **fail-safe by construction**, never remove `contextWindowForModel()`
  3. `[1m]` marker on `input.Model.ID` forces 1M — transcript model IDs never carry the suffix, so inference alone underestimates 1M-beta sessions; overrides a validated input window (mixed-model trade-off)
  4. `STATUSLINE_MAX_TOKENS` env var is the **unconditional final override**
  - Token count (numerator) uses `input.ContextWindow.CurrentUsage` when available (more accurate than transcript); falls back to transcript parsing. The bar percentage is always recomputed from tokens/maxTokens in `pkg/context` — Claude Code's precomputed `used_percentage` is NOT used for the bar, to keep bar rendering internally consistent
  - To capture a real payload for schema verification: `STATUSLINE_DUMP_INPUT=<path>` writes the raw stdin JSON (inert unless set)
- Model context window mapping (in `contextWindowForModel()`, `cmd/statusline/main.go`; **official Anthropic specs**):
  - ID containing `[1m]`: 1M (takes precedence over family/version rules)
  - Haiku/Sonnet/Opus/Fable major ≥ 5 OR (major==4 AND minor ≥ 6): 1M | others: 200K
  - Unknown non-empty families apply the same version rule (major ≥ 5 → 1M); otherwise 200K with a stderr warning | empty: `DefaultMaxTokens`
  - Version parsed via `version()` (`pkg/modelwindow`): splits on `-` and `@`, and on `.` only for Claude model IDs (`isClaudeID()`: contains `claude` or a known family name), scans from end for two consecutive small integers (< 100), ignores date suffixes; single-version IDs (e.g. `claude-fable-5`) fall back to `{major}.0`
  - Per the 2026 official catalog, every current model is 1M, including Haiku 5.5; Haiku 4.5 and the 4.5-and-older Sonnet/Opus remain 200K. The default model Sonnet 5 (`claude-sonnet-5`, no `[1m]` variant) is already covered: it parses to `(5,0)` and the `major ≥ 5` rule maps it to 1M — no special-casing needed. `claude-mythos-5` is not in the named-family switch but still resolves to 1M via the unknown-family `major ≥ 5` branch (no stderr warning).
- Generates visual progress bar (██████░░░░ format)
- Color-coded warnings: green (<60%), gold (60-80%), red (≥80%)
- Auto-compact: the `autocompact` section (`DetectAutocompact`) only **passively detects** compactions already recorded in the transcript (`type:"system"` + `subtype:"compact_boundary"`, legacy `type:"summary"`, or a system message containing `autocompact`/`context window`/`compressed`); it never triggers or predicts one. Actual auto-compact is Claude Code core behavior keyed to the model's context window, with an internal threshold that is **not** exposed in the statusline stdin JSON (no `tokens_until_autocompact` field). On a 1M window it fires only near ~900K tokens, so it rarely triggers — this is expected, not a bug. The red bar at ≥80% (≈800K on 1M) is the existing near-limit signal.

### Session Module (`pkg/session/`)
- Stores session data in `~/.claude/session-tracker/`
- Tracks daily accumulated time across multiple sessions
- Intelligently groups sessions: gaps >10 minutes create new intervals
- Returns formatted time like "2h45m" and session count like "[3 sessions]"

### Statusline Module (`pkg/statusline/`)
- `builder.go`: Core formatting logic, message extraction, system message filtering. `FormatPRBadge()` renders an open-PR badge (`PR #N`, or `MR !N` when `pr.kind` is `mr`, + review-state glyph), wrapped in an OSC 8 hyperlink in non-ASCII terminals (gated by `cfg.Sections.PR`, priority 6 segment)
- `color.go`: ANSI color constants (gold for Opus, cyan for Sonnet, pink for Haiku)
- `model.go`: Data structures (Input, Result, ContextInfo). Input mirrors the official statusline schema, incl. `workspace.repo`, `pr.{number,url,review_state,kind}`, nested `agent.name` (the old flat `agent_id`/`agent_type` were dead fields), `effort.level`, `thinking.enabled`, `workspace.added_dirs`. `ContextWindow` is a named type (shared with `contextWindowFromInput()`)
- `truncate.go`: `VisibleWidth()` skips both CSI color sequences and OSC 8 hyperlinks (URL contributes 0 width) so truncation/wrap math stays correct with PR badges

### Voice Reminder Plugin
- Separate Go binary in `cmd/voice-reminder/`
- Runs as a Claude Code hook to play audio notifications
- Supports hook events: Notification, Stop, SubagentStop, PreToolUse, PostToolUse, SessionStart, SessionEnd
- Can be enabled/disabled via slash commands
- Supports system sounds, custom audio files, and text-to-speech

## Common Development Tasks

### Adding a New Information Source
1. Create a new package in `pkg/` (e.g., `pkg/diagnostics/`)
2. Implement the data collection function
3. Add a goroutine in `cmd/statusline/main.go` that calls it
4. Update the result switch statement to handle the new type
5. Modify the output formatting in the printf statement

### Testing a Specific Feature
```bash
# Test git branch detection
go test -v ./pkg/git

# Test context tracking
go test -v ./pkg/context

# Run all tests with verbose output
go test -v -count=1 ./...
```

### Code Quality
- All code must pass `gofmt -s` (checked by `make lint`)
- Use `golangci-lint` for linting (configured in CI)
- Comment exported functions and non-obvious logic
- Write unit tests for new functionality
- Tests depending on package constants must reference the constant, not its literal value
  (e.g. `context.DefaultMaxTokens` not `200_000`)

## Installation File Structure

After `make install`, files are organized under `~/.claude/omystatusline/`:
```
~/.claude/omystatusline/
├── bin/
│   ├── statusline-go              # Main status line binary
│   └── statusline-wrapper.sh      # Wrapper script
├── scripts/
│   └── statusline.sh             # Bash fallback
└── plugins/
    └── voice-reminder/           # Optional plugin (if installed)
```

The project uses symlinks in `~/.claude/commands/` to integrate voice-reminder slash commands with Claude Code's native command system.

## Requirements

- **Go 1.21+** (for compilation)
- **Git** (for branch detection)
- **golangci-lint** (for linting, installed via `brew install golangci-lint` on macOS)
- Terminal with ANSI color support

## Key Files to Know

- `README.md` - Complete user-facing documentation with bilingual content
- `Makefile` - All build, test, and installation automation
- `cmd/statusline/main.go` - Entry point and orchestration logic
- `docs/guides/architecture.md` - Detailed architecture explanation
- `CHANGELOG.md` - Version history and feature additions

## Debugging

```bash
# Print segment widths, token count, and termWidth to stderr
echo '<json>' | STATUSLINE_DEBUG=1 ~/.claude/omystatusline/bin/statusline-go
```

## Performance Considerations

- Status line updates should complete in <100ms
- Memory usage typically <10MB
- Git operations cached for 5 seconds to avoid repeated calls
- Only reads necessary portions of transcript files (last 100-200 lines)

## Error Handling Patterns

All external operations (git commands, file reads) use graceful fallback:
- Missing git repo → return empty string (status line still works)
- Missing transcript file → return empty message
- Malformed JSON → exit with error (upstream issue)
- File permission errors → continue with reduced functionality

This ensures the status line never breaks Claude Code's operation even if individual components fail.
