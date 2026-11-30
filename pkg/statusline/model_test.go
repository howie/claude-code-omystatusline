package statusline

import (
	"encoding/json"
	"testing"
)

// TestInputWorktreeParsing 驗證 worktree 欄位能正確從官方 Claude Code statusline
// schema 解析。此測試對應 #29：先前 OriginalCwd 誤用 "original_repo_dir" key，
// 官方從未提供該 key，導致該欄位永遠為空字串。
func TestInputWorktreeParsing(t *testing.T) {
	// 取自官方 statusline JSON schema（worktree 區段）。
	raw := `{
		"worktree": {
			"name": "my-feature",
			"path": "/path/to/.claude/worktrees/my-feature",
			"branch": "worktree-my-feature",
			"original_cwd": "/path/to/project",
			"original_branch": "main"
		}
	}`

	var input Input
	if err := json.Unmarshal([]byte(raw), &input); err != nil {
		t.Fatalf("Unmarshal failed: %v", err)
	}

	tests := []struct {
		name string
		got  string
		want string
	}{
		{"Name", input.Worktree.Name, "my-feature"},
		{"Path", input.Worktree.Path, "/path/to/.claude/worktrees/my-feature"},
		{"Branch", input.Worktree.Branch, "worktree-my-feature"},
		{"OriginalCwd", input.Worktree.OriginalCwd, "/path/to/project"},
		{"OriginalBranch", input.Worktree.OriginalBranch, "main"},
	}
	for _, tc := range tests {
		if tc.got != tc.want {
			t.Errorf("Worktree.%s = %q, want %q", tc.name, tc.got, tc.want)
		}
	}
}

// TestInputRateLimitsParsing 驗證 rate_limits 欄位能正確從官方 Claude Code statusline
// schema 解析。此測試對應 #30：used_percentage 為 0-100 浮點，resets_at 為 Unix epoch。
func TestInputRateLimitsParsing(t *testing.T) {
	// 取自官方 statusline JSON schema（rate_limits 區段）。
	raw := `{
		"rate_limits": {
			"five_hour": {
				"used_percentage": 23.5,
				"resets_at": 1738425600
			},
			"seven_day": {
				"used_percentage": 41.2,
				"resets_at": 1738857600
			}
		}
	}`

	var input Input
	if err := json.Unmarshal([]byte(raw), &input); err != nil {
		t.Fatalf("Unmarshal failed: %v", err)
	}

	if got := input.RateLimits.FiveHour.UsedPercentage; got != 23.5 {
		t.Errorf("FiveHour.UsedPercentage = %v, want 23.5", got)
	}
	if got := input.RateLimits.FiveHour.ResetsAt; got != 1738425600 {
		t.Errorf("FiveHour.ResetsAt = %d, want 1738425600", got)
	}
	if got := input.RateLimits.SevenDay.UsedPercentage; got != 41.2 {
		t.Errorf("SevenDay.UsedPercentage = %v, want 41.2", got)
	}
	if got := input.RateLimits.SevenDay.ResetsAt; got != 1738857600 {
		t.Errorf("SevenDay.ResetsAt = %d, want 1738857600", got)
	}
}

// TestInputPRAndRepoParsing 驗證 Claude Code v2.1.154+ 新增的 pr 與 workspace.repo
// 欄位能正確解析（取自官方 statusline JSON schema）。
func TestInputPRAndRepoParsing(t *testing.T) {
	raw := `{
		"workspace": {
			"current_dir": "/x",
			"added_dirs": ["/extra/one", "/extra/two"],
			"repo": { "host": "github.com", "owner": "anthropics", "name": "claude-code" }
		},
		"pr": {
			"number": 1234,
			"url": "https://github.com/anthropics/claude-code/pull/1234",
			"review_state": "approved"
		}
	}`

	var input Input
	if err := json.Unmarshal([]byte(raw), &input); err != nil {
		t.Fatalf("Unmarshal failed: %v", err)
	}

	if got := input.Workspace.Repo.Host; got != "github.com" {
		t.Errorf("Repo.Host = %q, want github.com", got)
	}
	if got := input.Workspace.Repo.Owner; got != "anthropics" {
		t.Errorf("Repo.Owner = %q, want anthropics", got)
	}
	if got := input.Workspace.Repo.Name; got != "claude-code" {
		t.Errorf("Repo.Name = %q, want claude-code", got)
	}
	if got := len(input.Workspace.AddedDirs); got != 2 {
		t.Errorf("len(AddedDirs) = %d, want 2", got)
	}
	if got := input.PR.Number; got != 1234 {
		t.Errorf("PR.Number = %d, want 1234", got)
	}
	if got := input.PR.URL; got != "https://github.com/anthropics/claude-code/pull/1234" {
		t.Errorf("PR.URL = %q, unexpected", got)
	}
	if got := input.PR.ReviewState; got != "approved" {
		t.Errorf("PR.ReviewState = %q, want approved", got)
	}
}

// TestInputAgentEffortThinkingParsing 驗證巢狀 agent.name（取代死欄位 agent_id/agent_type）
// 以及 effort.level、thinking.enabled 能正確解析。
func TestInputAgentEffortThinkingParsing(t *testing.T) {
	raw := `{
		"agent": { "name": "security-reviewer" },
		"effort": { "level": "high" },
		"thinking": { "enabled": true }
	}`

	var input Input
	if err := json.Unmarshal([]byte(raw), &input); err != nil {
		t.Fatalf("Unmarshal failed: %v", err)
	}

	if got := input.Agent.Name; got != "security-reviewer" {
		t.Errorf("Agent.Name = %q, want security-reviewer", got)
	}
	if got := input.Effort.Level; got != "high" {
		t.Errorf("Effort.Level = %q, want high", got)
	}
	if !input.Thinking.Enabled {
		t.Error("Thinking.Enabled = false, want true")
	}
}

// TestInputContextWindowParsing 驗證抽成 named type 後的 context_window 仍正確解析，
// 含官方 schema 的 used_percentage / context_window_size / current_usage。
func TestInputContextWindowParsing(t *testing.T) {
	raw := `{
		"context_window": {
			"total_input_tokens": 15500,
			"context_window_size": 1000000,
			"used_percentage": 8,
			"remaining_percentage": 92,
			"current_usage": {
				"input_tokens": 8500,
				"output_tokens": 1200,
				"cache_creation_input_tokens": 5000,
				"cache_read_input_tokens": 2000
			}
		}
	}`

	var input Input
	if err := json.Unmarshal([]byte(raw), &input); err != nil {
		t.Fatalf("Unmarshal failed: %v", err)
	}

	cw := input.ContextWindow
	if cw.ContextWindowSize != 1_000_000 {
		t.Errorf("ContextWindowSize = %d, want 1000000", cw.ContextWindowSize)
	}
	if cw.UsedPercentage != 8 {
		t.Errorf("UsedPercentage = %v, want 8", cw.UsedPercentage)
	}
	if cw.CurrentUsage.CacheReadInputTokens != 2000 {
		t.Errorf("CurrentUsage.CacheReadInputTokens = %d, want 2000", cw.CurrentUsage.CacheReadInputTokens)
	}
}

// TestInputSessionNameParsing 驗證 top-level session_name 欄位能正確解析。
// 此測試對應 #31：優先使用 input.session_name，免去掃描 transcript。
func TestInputSessionNameParsing(t *testing.T) {
	raw := `{"session_id":"abc123","session_name":"my-session"}`

	var input Input
	if err := json.Unmarshal([]byte(raw), &input); err != nil {
		t.Fatalf("Unmarshal failed: %v", err)
	}

	if input.SessionName != "my-session" {
		t.Errorf("SessionName = %q, want %q", input.SessionName, "my-session")
	}
	if input.SessionID != "abc123" {
		t.Errorf("SessionID = %q, want %q", input.SessionID, "abc123")
	}

	// 缺 session_name 時應為空字串（觸發 fallback 到 transcript 掃描）。
	var empty Input
	if err := json.Unmarshal([]byte(`{"session_id":"x"}`), &empty); err != nil {
		t.Fatalf("Unmarshal failed: %v", err)
	}
	if empty.SessionName != "" {
		t.Errorf("missing session_name should be empty, got %q", empty.SessionName)
	}
}

// used_percentage 可能是小數；型別不符會讓整份 payload decode 失敗、狀態列整條消失。
func TestInputDecimalContextPercentage(t *testing.T) {
	var in Input
	raw := `{"context_window":{"used_percentage":8.5,"remaining_percentage":91.5}}`
	if err := json.Unmarshal([]byte(raw), &in); err != nil {
		t.Fatalf("unmarshal: %v", err)
	}
	if got := in.ContextWindow.UsedPercentage; got != 8.5 {
		t.Errorf("UsedPercentage = %v, want 8.5", got)
	}
	if got := in.ContextWindow.RemainingPercentage; got != 91.5 {
		t.Errorf("RemainingPercentage = %v, want 91.5", got)
	}
}

// pr.kind 必須解析進 PR.Kind，否則 GitLab merge request 會被顯示成 PR。
func TestInputPRKindParsing(t *testing.T) {
	var input Input
	if err := json.Unmarshal([]byte(`{"pr":{"number":12,"kind":"mr"}}`), &input); err != nil {
		t.Fatalf("Unmarshal failed: %v", err)
	}
	if got := input.PR.Kind; got != "mr" {
		t.Errorf("PR.Kind = %q, want mr", got)
	}
}
