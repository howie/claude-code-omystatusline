package context

import (
	"strings"
	"testing"

	"github.com/howie/claude-code-omystatusline/pkg/transcript"
)

func TestDetectAutocompactNone(t *testing.T) {
	lines := []transcript.Line{
		{Parsed: map[string]interface{}{"type": "user"}},
	}
	result := DetectAutocompact(lines)
	if result.Detected {
		t.Fatal("expected no autocompact detected")
		return
	}
}

func TestDetectAutocompactSummary(t *testing.T) {
	lines := []transcript.Line{
		{Parsed: map[string]interface{}{"type": "summary"}},
		{Parsed: map[string]interface{}{"type": "user"}},
		{Parsed: map[string]interface{}{"type": "summary"}},
	}
	result := DetectAutocompact(lines)
	if !result.Detected {
		t.Fatal("expected autocompact detected")
		return
	}
	if result.Count != 2 {
		t.Fatalf("expected count 2, got %d", result.Count)
		return
	}
}

func TestFormatAutocompact(t *testing.T) {
	// Not detected
	if FormatAutocompact(&AutocompactInfo{}) != "" {
		t.Fatal("expected empty for not detected")
		return
	}

	// Single compression
	result := FormatAutocompact(&AutocompactInfo{Detected: true, Count: 1})
	if !strings.Contains(result, "⚠ compressed") {
		t.Fatalf("expected compressed warning, got %q", result)
		return
	}

	// Multiple compressions
	result = FormatAutocompact(&AutocompactInfo{Detected: true, Count: 3})
	if !strings.Contains(result, "×3") {
		t.Fatalf("expected count in format, got %q", result)
		return
	}
}

// 現行 transcript 格式：壓縮事件是 system/compact_boundary，緊接一行 isCompactSummary 的
// user 訊息；一次壓縮只能算一次。
func TestDetectAutocompactCompactBoundary(t *testing.T) {
	lines := []transcript.Line{
		{Parsed: map[string]interface{}{"type": "system", "subtype": "compact_boundary"}},
		{Parsed: map[string]interface{}{"type": "user", "isCompactSummary": true}},
		{Parsed: map[string]interface{}{"type": "system", "subtype": "other"}},
		// 只有 type "system" 的 compact_boundary 才算壓縮事件。
		{Parsed: map[string]interface{}{"type": "user", "subtype": "compact_boundary"}},
	}
	result := DetectAutocompact(lines)
	if !result.Detected || result.Count != 1 {
		t.Fatalf("got detected=%v count=%d, want true/1", result.Detected, result.Count)
	}
}
