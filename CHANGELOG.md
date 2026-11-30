# CHANGELOG

## [Unreleased]

## [3.0.0] - 2026-11-30

> 版號跳過 2.x：本檔下方的 2.0.0（2026-03-08）與 2.1.0（2026-03-25）從未打 tag 發布，
> 為避免重複與倒退，移除語音提醒這個 breaking change 以 3.0.0 發布。

### Removed

- remove the voice-reminder audio-notification plugin (`cmd/voice-reminder`, `pkg/voicereminder`,
  slash commands, TTS examples, installer audio step); `make uninstall` still cleans up leftovers
  from earlier installs

## [1.4.0] - 2026-11-30

### Bug Fixes

- follow Claude Code 2.1.332: Haiku 5.5 uses a 1M context window; dotted and `@date` model IDs
  parse correctly
- detect compactions recorded as `system`/`compact_boundary` in current transcripts
- a transcript line over 1 MiB no longer makes the whole transcript unreadable
- a decimal `context_window.used_percentage` no longer blanks the status line
- show GitLab merge requests as `MR !N`

### Features

- support Claude Code `subagentStatusLine` via a `--subagent` flag: renders per-subagent
  agent-panel rows (name, status, per-agent context bar) from the distinct tasks payload (#47);
  note that Claude Code 2.1.323 removed this setting
- add reusable `pkg/modelwindow` (stdlib-only model→context-window inference with a
  confidence signal) and `pkg/subagentstatus`; extract window logic out of `package main`
- add `statusline.TruncateToWidth`, an ANSI-aware hard width clamp bounding each subagent
  row to the payload's `columns`

### Notes

- verified via a real-payload spike that per-task `tokenCount` is current context occupancy
  (not cumulative), so the per-agent percentage bar is safe; the two-part #35/#36 non-demoting
  denominator guard is applied per task, and an untrusted denominator falls back to token-only

## [1.3.0] - 2026-06-18

### Features

- follow Claude Code statusline schema additions (repo/pr, safe context_window_size, agent.name)
- use input.session_name directly instead of transcript parsing (#31) (#34)
- read rate_limits from input JSON instead of OAuth API call (#30) (#33)
- add cache hit rate display to status line
- add smart line wrapping when status line exceeds terminal width
- auto-truncate status line to fit terminal width
- gradient progress bar, terminal detection, and separator styles
- add lines changed display, cost color thresholds, and zero-value hiding
- add claude-hud inspired features — tools, agents, todo, speed, git status, API limits
- upgrade to v2.0.0 for Claude 4.5/4.6 era
- enhance uninstall command to completely remove all installations

### Bug Fixes

- address mob-review findings (non-demoting window, dump perms, case-insensitive PR state)
- context window stuck at 100% for Fable 5 and [1m] sessions (#36)
- context window percentage always shows 100% (#35)
- correct worktree.original_cwd JSON field name (#29) (#32)
- update context window fallback to official 1M specs with future-proof version parsing (#28)
- use input.ContextWindow as primary source for token tracking (#27)
- calibrate context window by model family and infer from transcript (#26)
- eliminate double-read on ReadTail failure; fix ReadAll n=0 bug; update comments
- address second-round PR review — error propagation, HasData wiring, tests, comments
- address PR review — tests, type docs, AnalyzeDetailed fallback, wrapper
- show 📡 instead of 0% -- for local-agent-mode sessions
- warn on invalid STATUSLINE_MAX_TOKENS; improve test coverage
- auto-detect context window size from model ID
- bump result channel buffer to 14 and add FormatCacheDisplay test
- address PR review issues — error logging and division-by-zero guard
- split context segment so percentage survives narrow terminals
- reduce statusline visual clutter — smarter worktree labels, clearer separators
- address PR review issues — error handling, tests, doc comments
- apply gofmt -s formatting to truncate_test.go
- move voice-reminder slash commands to tracked commands/ directory
- filter <local-command-caveat> system messages from status line
- resolve worktree detection issue and bump version to 1.2.1
- resolve symlinks in git branch tests and update gitignore
- voice-reminder sound config and install script error, bump version to 1.1.1
- worktree detection with .worktrees/ directory (#9)
- make Go modules cache step non-blocking in CI
- update CI workflow paths for refactored project structure


All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

> Targets Claude Code statusline JSON schema **v2.1.90**.

### Added
- **Read `rate_limits` from input JSON** (#30): Claude Code v2.1.x+ provides API quota
  usage directly in the statusline input (`rate_limits.five_hour` / `seven_day` with
  `used_percentage` and `resets_at`). When present, the API limits section now uses this
  data with zero network latency and works for all auth methods. The OAuth usage-API call
  (`apilimits.Fetch()`, up to 2s timeout) is kept as a fallback for older Claude Code
  versions that don't supply `rate_limits`. New `apilimits.FromRateLimits()` builds the
  display info from the input data (percentages are 0-100, `resets_at` is a Unix epoch).
- **Read `session_name` from input JSON** (#31): Claude Code v2.1.x+ provides the session
  name (set via `/rename`) as a top-level `session_name` field. The session-name section
  now prefers it over scanning the transcript (`ExtractSessionName`), removing one
  transcript scan from the hot path and working correctly for worktree sessions whose
  transcript is metadata-only. Falls back to transcript parsing when the field is absent.

### Fixed
- **Worktree `original_cwd` field name mismatch** (#29): `Input.Worktree` mapped
  `OriginalRepoDir` to the JSON key `original_repo_dir`, but the official statusline
  schema uses `original_cwd`. The field was therefore always empty. Renamed to
  `OriginalCwd` (`original_cwd`) and added the previously missing
  `OriginalBranch` (`original_branch`) field.
- **`pkg/git` test isolation under git hooks**: `TestGetBranch_*` failed when run
  inside a git hook (e.g. pre-commit) or CI that exports `GIT_DIR` / `GIT_WORK_TREE` /
  `GIT_INDEX_FILE`. Those variables override `git -C <dir>`, redirecting queries on the
  temp test repo to the real repo. Added a `TestMain` that unsets inherited `GIT_*`
  variables before tests run.

## [2.1.0] - 2026-03-25

### Added
- **Claude-HUD inspired features** (10 new display sections):
  - **Active tools display**: Running tools with spinner animation and target path
  - **Subagent tracking**: Running subagents with type, model, description, and elapsed time
  - **Todo item tracking**: In-progress todo items with progress count
  - **API usage limits**: 5h/7d quota display via Anthropic OAuth API with caching
  - **Output speed tracking**: Real-time tokens/sec calculation
  - **Enhanced git status**: Dirty indicator (`*`), ahead/behind counts, file change stats
  - **Session name display**: Shows session name from `/rename` command
  - **Config file counts**: CLAUDE.md files, MCP servers, and hooks count
  - **Autocompact detection**: Visual indicator when context compression is triggered
  - **Lines changed display**: `+N/-M` lines added/removed in current session
- **User-configurable display** via `~/.claude/omystatusline/config.json`:
  - Toggle any section on/off individually
  - `display_mode`: `"expanded"` (multi-line, default) or `"compact"` (single-line)
  - `separator_style`: `"pipe"` (default), `"powerline"`, or `"nerdfont"`
- **Gradient progress bar**: Per-segment color gradient (green → yellow → orange → red)
- **Terminal capability detection** (`pkg/terminal`): Detects True Color / 256-color / ASCII
  - ASCII fallback mode via `CLAUDE_STATUSLINE_ASCII=1` renders as `[####------]`
- **Powerline / Nerd Font separators**: Configure via `config.json` or env vars
  (`CLAUDE_STATUSLINE_POWERLINE=1` / `CLAUDE_STATUSLINE_NERDFONT=1`)
- **Cost color thresholds**: Dim for < $5, yellow for ≥ $5, red for ≥ $10
- **Auto-truncation**: Status line automatically truncates to fit terminal width
- **Shared transcript reader** (`pkg/transcript`): Eliminates redundant file I/O across packages

### Fixed
- Filter `<local-command-caveat>` system messages from status line output
- Hide session time when value is `"0m"` to reduce visual clutter

### Architecture
- 8 new packages: `pkg/agents`, `pkg/apilimits`, `pkg/config`, `pkg/gitstatus`, `pkg/speed`, `pkg/terminal`, `pkg/todo`, `pkg/tools`, `pkg/transcript`
- Multi-line expanded output mode (default) with opt-in compact mode

## [2.0.0] - 2026-03-08

### Added
- **Configurable token limit**: `Analyze()` now accepts `maxTokens` parameter, supporting extended context (e.g., 1M tokens for Opus 4.6/Sonnet 4.6)
- **Environment variable `STATUSLINE_MAX_TOKENS`**: Users can set token limit without code changes (default: 200k)
- **Cost display**: Shows session cost (`💰 $X.XX`) when cost data is available
- **Structured worktree support**: Input struct now accepts `worktree` field with name/path/branch data from Claude Code, reducing git subprocess calls
- **Agent metadata fields**: `agent_id` and `agent_type` fields added to Input struct
- **New hook events for voice-reminder**: `PostToolUse`, `SessionStart`, `SessionEnd` events with corresponding messages and statistics
- **Claude 4.5/4.6 model tests**: Test coverage for new model naming (Opus 4.6, Sonnet 4.6, Haiku 4.5)
- `git.FormatWorktreeBranch()` function for structured worktree data formatting

### Changed
- `context.Analyze()` signature updated: `Analyze(transcriptPath string, maxTokens int) string`
- Voice reminder version bumped to 2.0.0
- Stats output now includes PostToolUse, SessionStart, and SessionEnd counters

## [1.2.1] - 2025-12-09

### Fixed
- Worktree detection logic to correctly handle main branch in non-worktree mode checks by normalizing paths to absolute (#issue-detected-by-user)

## [1.2.0] - 2025-10-22

### Added
- **Plugin architecture** with organized directory structure for better modularity
- **PreToolUse hook support** for real-time notifications when Claude Code uses tools
  - Notifications for AskUserQuestion events
  - Configurable filtering to control which tool uses trigger notifications
  - Integration with voice-reminder plugin
- **Claude Code v2.0.25+ statusline format support** for compatibility with latest releases
- **Voice-reminder plugin documentation** with comprehensive usage guide
- CLI flag support for installer with `--help` and `--version` options
- gofmt check integrated into `make lint` for consistent code formatting
- Chinese voice support for TTS notifications
- TTS voice test during installation for user verification
- Interactive installer with audio notification options
- Pre-push Git hook for quality checks

### Fixed
- Installer updated to use settings.json and properly configure PreToolUse hook
- Audio notification hook to use correct Claude Code event name
- TTS installation error when selecting option 3
- Compilation check in installer
- CI compatibility issues for cross-platform support

### Changed
- Migrated to new plugin architecture with organized directory structure
- Output binaries to `output/` directory instead of project root for cleaner workspace
- Enhanced installer with language selection (English/Chinese)
- Improved statusline formatting with additional tests

### Removed
- Redundant MIGRATION.md documentation file
- Redundant QUICK_START.md documentation file

## [1.1.0] - 2025-10-21

### Added
- **Timeout mechanism** for voice playback (10-second timeout) to prevent `say` command from hanging indefinitely
- **Automatic retry logic** with single retry on first failure for improved reliability
- **Fallback to system sounds** when voice playback times out or fails after retries
- **CLI flags** for voice-reminder binary:
  - `--help` / `-h`: Display usage information and features
  - `--version` / `-v`: Show version information
- Enhanced debug logging for timeout events and retry attempts
- Improved error handling with detailed logging for troubleshooting

### Fixed
- Voice reminder hanging issue when macOS `say` command gets stuck (#7)
  - Previously 50% success rate (2/4 attempts failed)
  - Now protected by timeout mechanism with automatic recovery
- Zombie processes left behind when `say` command hangs
- Silent failures when audio device is locked or TTS engine encounters errors

### Changed
- Voice playback now uses goroutines with timeout channels for better reliability
- Updated speaker.go to include `SpeakWithLogger` function for better integration with debug logging
- Improved voice-reminder architecture with separate functions for macOS and Linux platforms

### Technical Details
- Timeout protection: 10 seconds maximum wait time for voice playback
- Retry delay: 500ms between retry attempts
- Maximum retries: 1 attempt before falling back to system sound
- Process cleanup: Automatic kill of hung processes after timeout
- Logger integration: Timeout events and retries logged to debug log

## [0.1.1] - 2025-10-11

### Added
- Professional badges to README (License, Stars, Forks, Go Report Card, Release, Go Version, CI, Last Commit)
- GitHub Actions CI workflow for automated testing and linting
- GitHub Actions Release workflow for automated binary releases
- Go module support with go.mod file
- Go Report Card integration with A+ rating
- Cross-platform binary builds in CI/CD (Linux, macOS, Windows)

### Fixed
- License discrepancy in README (changed from MIT to Apache 2.0 to match LICENSE file)
- Linting errors in statusline.go (unchecked error returns, ineffectual assignments)
- Shell wrapper compatibility (changed shebang from zsh to bash for Ubuntu support)
- CI test for shell wrapper to properly set up binary location

### Changed
- Improved code formatting with go fmt
- Updated CI workflow to test on multiple Go versions (1.21, 1.22, 1.23)
- Enhanced error handling in JSON unmarshaling and file operations

## [0.1.0] - 2025-10-10

### Added
- Initial release of Claude Code Custom Status Line
- Model display with emoji badges (Opus 💛, Sonnet 💠, Haiku 🌸)
- Project information showing current directory name
- Git integration with branch detection and worktree support
- Smart git caching (5-second cache to optimize performance)
- Token consumption tracking with visual progress bar
- Color-coded usage warnings (Green < 60%, Gold 60-80%, Red ≥ 80%)
- Session time tracking with multi-session awareness
- User message context display in status line
- Parallel processing with concurrent goroutines
- Makefile for automated build and installation
- Comprehensive bilingual README (English/Chinese)
- FAQ section explaining Claude usage status and reset time checking
- Limitation warning feature documentation
- Installation guide and quick install script

### Technical Details
- Go-based implementation with performance optimizations
- Sub-100ms status update performance
- Efficient transcript parsing (last 100-200 lines only)
- ANSI color support for terminal display
- JSON-based configuration integration with Claude Code

### Documentation
- English and Chinese documentation
- Installation guides (quick and manual)
- Feature documentation for limitation warning system
- Testing documentation for developers
- Screenshot examples

[2.1.0]: https://github.com/howie/claude-code-omystatusline/releases/tag/v2.1.0
[2.0.0]: https://github.com/howie/claude-code-omystatusline/releases/tag/v2.0.0
[1.2.0]: https://github.com/howie/claude-code-omystatusline/releases/tag/v1.2.0
[1.1.0]: https://github.com/howie/claude-code-omystatusline/releases/tag/v1.1.0
[0.1.1]: https://github.com/howie/claude-code-omystatusline/releases/tag/v0.1.1
[0.1.0]: https://github.com/howie/claude-code-omystatusline/releases/tag/v0.1.0
