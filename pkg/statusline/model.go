package statusline

// 輸入資料結構 - 支援 Claude Code v2.0.25+ 的新 JSON 格式
type Input struct {
	HookEventName string `json:"hook_event_name,omitempty"` // v2.0.25+ 新增
	SessionID     string `json:"session_id"`
	// SessionName 為 Claude Code v2.1.x+ 直接提供的 session 名稱（/rename 等自訂名稱，
	// 或 AI 產生的標題）。
	// 存在時優先使用，免去掃描 transcript（ExtractSessionName）；worktree session 的
	// metadata-only transcript 也能正確取得。
	SessionName    string `json:"session_name,omitempty"`
	TranscriptPath string `json:"transcript_path,omitempty"`
	Cwd            string `json:"cwd,omitempty"` // v2.0.25+ 新增
	Model          struct {
		ID          string `json:"id,omitempty"` // v2.0.25+ 新增
		DisplayName string `json:"display_name"`
	} `json:"model"`
	Workspace struct {
		CurrentDir string `json:"current_dir"`
		ProjectDir string `json:"project_dir,omitempty"` // v2.0.25+ 新增
		// AddedDirs 為透過 /add-dir 或 --add-dir 加入的額外目錄（multi-root session）。
		// 目前僅 model 不渲染，保留作為未來訊號。
		AddedDirs []string `json:"added_dirs,omitempty"`
		// Repo 為 Claude Code v2.1.154+ 由 origin remote 解析的 repo 身分
		//（host/owner/name，如 github.com/anthropics/claude-code）。
		// 在 git repo 外或無 origin remote 時不提供。目前作為 PR URL 的 fallback 來源。
		Repo struct {
			Host  string `json:"host,omitempty"`
			Owner string `json:"owner,omitempty"`
			Name  string `json:"name,omitempty"`
		} `json:"repo,omitempty"`
	} `json:"workspace"`
	Version     string `json:"version,omitempty"` // v2.0.25+ 新增
	OutputStyle struct {
		Name string `json:"name,omitempty"`
	} `json:"output_style,omitempty"` // v2.0.25+ 新增
	Cost struct {
		TotalCostUSD       float64 `json:"total_cost_usd,omitempty"`
		TotalDurationMs    int64   `json:"total_duration_ms,omitempty"`
		TotalAPIDurationMs int64   `json:"total_api_duration_ms,omitempty"`
		TotalLinesAdded    int     `json:"total_lines_added,omitempty"`
		TotalLinesRemoved  int     `json:"total_lines_removed,omitempty"`
	} `json:"cost,omitempty"` // v2.0.25+ 新增
	// ContextWindow 為 Claude Code 直接提供的 context window 使用量。
	// 此欄位比 transcript 解析更準確（worktree session 也能正確讀取），
	// 應優先使用此欄位，transcript 作為 fallback。
	// ContextWindowSize == 0 表示舊版 Claude Code 不提供 CurrentUsage 資料；> 0 才視為有效。
	ContextWindow ContextWindow `json:"context_window,omitempty"`
	// Agent.Name 為當前 subagent context 名稱（--agent flag 或 agent 設定時提供）。
	// 官方 schema 為巢狀 "agent.name"（舊版本誤用 flat agent_id/agent_type，從未收到值）。
	// 與 pkg/agents 由 transcript 推導的歷史 agents line 不同，勿混用。
	Agent struct {
		Name string `json:"name,omitempty"`
	} `json:"agent,omitempty"`
	// Effort 為當前 reasoning effort（low/medium/high/xhigh/max）。
	// 模型不支援 effort 參數時不提供。目前僅 model 不渲染。
	Effort struct {
		Level string `json:"level,omitempty"`
	} `json:"effort,omitempty"`
	// Thinking 為 extended thinking 是否啟用。目前僅 model 不渲染。
	Thinking struct {
		Enabled bool `json:"enabled,omitempty"`
	} `json:"thinking,omitempty"`
	// PR 為當前分支的 open pull request（Claude Code v2.1.154+）。
	// 找到 open PR 前、非 git repo、或 PR 已 merge/close 時不提供。
	// ReviewState 可能獨立缺席（approved/pending/changes_requested/draft）。
	PR struct {
		Number      int    `json:"number,omitempty"`
		URL         string `json:"url,omitempty"`
		ReviewState string `json:"review_state,omitempty"`
		// Kind 為 "mr" 時代表 GitLab merge request（v2.1.234+）；GitHub PR 不提供。
		Kind string `json:"kind,omitempty"`
	} `json:"pr,omitempty"`
	Worktree struct {
		Name string `json:"name,omitempty"`
		Path string `json:"path,omitempty"`
		// Branch 為 worktree 目前所在的分支（對應官方 schema 的 "branch"）。
		Branch string `json:"branch,omitempty"`
		// OriginalCwd 為進入 worktree 前的原始工作目錄（官方 schema key 為 "original_cwd"）。
		// 注意：舊版本曾誤用 "original_repo_dir"，但官方 statusline schema 從未提供該 key，
		// 故 OriginalCwd 在修正前永遠為空字串。
		OriginalCwd string `json:"original_cwd,omitempty"`
		// OriginalBranch 為進入 worktree 前的原始分支（官方 schema 的 "original_branch"）。
		OriginalBranch string `json:"original_branch,omitempty"`
	} `json:"worktree,omitempty"`
	// RateLimits 為 Claude Code v2.1.x+ 直接提供的 API 配額使用量。
	// 存在時可直接顯示，免去向 OAuth usage API 發 HTTP 請求（見 pkg/apilimits）。
	// 欄位語意與 OAuth API 不同：UsedPercentage 已是 0-100 的百分比（非 0-1 分數），
	// ResetsAt 為 Unix epoch 秒（非 RFC3339 字串）。
	// 判斷是否提供此資料：ResetsAt > 0（feature 存在時一定有重置時間）。
	RateLimits struct {
		FiveHour struct {
			UsedPercentage float64 `json:"used_percentage,omitempty"`
			ResetsAt       int64   `json:"resets_at,omitempty"`
		} `json:"five_hour,omitempty"`
		SevenDay struct {
			UsedPercentage float64 `json:"used_percentage,omitempty"`
			ResetsAt       int64   `json:"resets_at,omitempty"`
		} `json:"seven_day,omitempty"`
	} `json:"rate_limits,omitempty"`
}

// ContextWindow mirrors Claude Code's context_window object from the status line input.
type ContextWindow struct {
	// TotalInputTokens / TotalOutputTokens：目前 context 內的 token 量（取自最近一次 API 回應），
	// 僅供參考，不用於進度條。
	TotalInputTokens  int `json:"total_input_tokens,omitempty"`
	TotalOutputTokens int `json:"total_output_tokens,omitempty"`
	// ContextWindowSize is Claude Code's reported context window size. Per current docs it is the
	// model's MAXIMUM capacity (200000, or 1000000 for extended context). Historically this field
	// carried the current usage instead, which caused the "always 100%" bug (#35/#36) — so it is
	// trusted as the percentage denominator ONLY when it matches a known capacity (see
	// contextWindowFromInput in cmd/statusline). Otherwise the model-inference path remains the
	// source of truth. > 0 still indicates CurrentUsage data is available.
	ContextWindowSize int          `json:"context_window_size,omitempty"`
	CurrentUsage      ContextUsage `json:"current_usage,omitempty"`
	// UsedPercentage / RemainingPercentage：由 Claude Code 計算，僅供參考。
	// 進度條使用 BuildFromTokens 自行計算，保持與 bar 渲染邏輯一致。
	// 用 float64：收到小數時若型別是 int，整份 payload 會 decode 失敗。
	UsedPercentage      float64 `json:"used_percentage,omitempty"`
	RemainingPercentage float64 `json:"remaining_percentage,omitempty"`
}

// ContextUsage holds per-API-call token counts from Claude Code's context_window.current_usage.
// OutputTokens is parsed but intentionally excluded from context pressure calculations:
// context window pressure is determined by input+cache tokens; output tokens extend from the
// same window but don't independently consume context space (consistent with usageFromLines in tracker.go).
type ContextUsage struct {
	InputTokens              int `json:"input_tokens,omitempty"`
	OutputTokens             int `json:"output_tokens,omitempty"`
	CacheCreationInputTokens int `json:"cache_creation_input_tokens,omitempty"`
	CacheReadInputTokens     int `json:"cache_read_input_tokens,omitempty"`
}

// 結果通道資料
type Result struct {
	Type string
	Data interface{}
}
