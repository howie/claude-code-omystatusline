package modelwindow

import "testing"

func TestInfer(t *testing.T) {
	cases := []struct {
		name          string
		modelID       string
		wantSize      int
		wantConfident bool
	}{
		// Empty: fail-safe fallback, NOT confident (callers must not draw a % from a guess).
		{"empty", "", Window200K, false},
		// Explicit [1m] marker wins over everything, confident.
		{"opus-1m-marker", "claude-opus-4-8[1m]", Window1M, true},
		{"sonnet-1m-marker-uppercase", "claude-sonnet-4-5[1M]", Window1M, true},
		// Haiku follows the version rule: 4.5 and older are 200K, 5.5 is 1M.
		{"haiku", "claude-haiku-4-5", Window200K, true},
		{"haiku-dated", "claude-haiku-4-5-20251001", Window200K, true},
		{"haiku-35-legacy-order", "claude-3-5-haiku-20241022", Window200K, true},
		{"haiku-55-1m", "claude-haiku-5-5", Window1M, true},
		{"haiku-55-bedrock", "anthropic.claude-haiku-5-5", Window1M, true},
		// Gateway dotted spelling and Vertex @date suffix must parse like dashed IDs.
		{"opus-dotted", "claude-opus-4.8", Window1M, true},
		{"opus-vertex-date", "claude-opus-4-8@20260101", Window1M, true},
		{"haiku-45-vertex-date", "claude-haiku-4-5@20251001", Window200K, true},
		{"unknown-claude-family-dotted", "claude-nova-4.6", Window1M, true},
		{"known-family-without-claude-dotted", "sonnet-4.6", Window1M, true},
		// 非 Claude 模型的 "." 不拆版本號，否則版本規則會誤推 1M 而低報百分比。
		{"non-claude-glm-dotted", "glm-4.6", Window200K, false},
		{"non-claude-gpt-dotted", "gpt-5.1", Window200K, false},
		{"non-claude-kimi-dotted", "kimi-k2.5", Window200K, false},
		{"non-claude-qwen-dotted", "qwen3.5-coder", Window200K, false},
		// Known families by version, confident either way.
		{"sonnet-46-1m", "claude-sonnet-4-6", Window1M, true},
		{"sonnet-45-200k", "claude-sonnet-4-5", Window200K, true},
		{"opus-48-1m", "claude-opus-4-8", Window1M, true},
		{"opus-45-200k", "claude-opus-4-5", Window200K, true},
		{"fable-5-1m", "claude-fable-5", Window1M, true},
		{"sonnet-5-default-1m", "claude-sonnet-5", Window1M, true},
		// Known family with unparseable version defaults to 200K but stays confident
		// (a sonnet/opus/fable id is still a recognized family).
		{"sonnet-unparseable-version", "claude-sonnet-20250514", Window200K, true},
		// Unknown family resolved by version rule (major>=5 or 4.6+): confident 1M.
		{"unknown-family-major5", "claude-mythos-5", Window1M, true},
		{"unknown-family-4-6", "claude-nova-4-6", Window1M, true},
		// Unknown family that only reaches the 200K guess: NOT confident.
		{"unknown-family-guess-200k", "claude-future-1", Window200K, false},
		{"unknown-family-no-version", "totally-unknown", Window200K, false},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			size, confident := Infer(tc.modelID)
			if size != tc.wantSize || confident != tc.wantConfident {
				t.Errorf("Infer(%q) = (%d, %v), want (%d, %v)",
					tc.modelID, size, confident, tc.wantSize, tc.wantConfident)
			}
		})
	}
}

func TestVersion(t *testing.T) {
	cases := []struct {
		id        string
		wantMajor int
		wantMinor int
	}{
		{"claude-sonnet-4-6", 4, 6},
		{"claude-opus-4-7-20251001", 4, 7},
		{"claude-sonnet-4-5-20250929", 4, 5},
		{"claude-sonnet-5-0", 5, 0},
		{"claude-opus-4-1-20250805", 4, 1},
		{"claude-haiku-4-5", 4, 5},
		// Single version number (no minor) falls back to {major}.0.
		{"claude-fable-5", 5, 0},
		{"claude-sonnet-4-20250514", 4, 0},
		{"claude-sonnet-4-", 4, 0},
		{"claude-future-1", 1, 0},
		// No parseable integer at all.
		{"claude-sonnet-20250514", -1, -1},
		{"", -1, -1},
		{"sonnet-4-10", 4, 10},
	}
	for _, tc := range cases {
		t.Run(tc.id, func(t *testing.T) {
			maj, min := version(tc.id)
			if maj != tc.wantMajor || min != tc.wantMinor {
				t.Errorf("version(%q) = (%d, %d), want (%d, %d)", tc.id, maj, min, tc.wantMajor, tc.wantMinor)
			}
		})
	}
}
