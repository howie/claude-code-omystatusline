package transcript

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestReadTail(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, "transcript.log")

	lines := []string{
		`{"type":"user","sessionId":"s1","message":{"role":"user","content":"hello"}}`,
		`{"type":"assistant","sessionId":"s1","message":{"role":"assistant","content":"hi"}}`,
		`not json line`,
		`{"type":"user","sessionId":"s2","message":{"role":"user","content":"bye"}}`,
	}
	if err := os.WriteFile(path, []byte(strings.Join(lines, "\n")), 0644); err != nil {
		t.Fatal(err)
		return
	}

	result, err := ReadTail(path, 3)
	if err != nil {
		t.Fatal(err)
		return
	}

	if len(result) != 3 {
		t.Fatalf("expected 3 lines, got %d", len(result))
		return
	}

	// 第一行是第 2 行（index 1）— "assistant" line
	if result[0].Parsed == nil {
		t.Fatal("expected second line to be valid JSON")
		return
	}

	// 第二行不是有效 JSON
	if result[1].Parsed != nil {
		t.Fatal("expected 'not json line' to have nil Parsed")
		return
	}
}

func TestReadAll(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, "transcript.log")
	content := `{"a":1}
{"b":2}
{"c":3}
`
	if err := os.WriteFile(path, []byte(content), 0644); err != nil {
		t.Fatal(err)
		return
	}
	result, err := ReadAll(path)
	if err != nil {
		t.Fatal(err)
		return
	}
	if len(result) != 3 {
		t.Fatalf("ReadAll: expected 3 lines, got %d", len(result))
		return
	}
}

func TestReadTailEmptyPath(t *testing.T) {
	result, err := ReadTail("", 10)
	if err != nil {
		t.Fatal("expected no error for empty path")
		return
	}
	if result != nil {
		t.Fatal("expected nil result for empty path")
		return
	}
}

func TestFilterBySession(t *testing.T) {
	lines := []Line{
		{Parsed: map[string]interface{}{"sessionId": "s1", "isSidechain": false}},
		{Parsed: map[string]interface{}{"sessionId": "s2", "isSidechain": false}},
		{Parsed: map[string]interface{}{"sessionId": "s1", "isSidechain": true}},
		{Parsed: map[string]interface{}{"sessionId": "s1"}},
		{Parsed: nil},
	}

	result := FilterBySession(lines, "s1")
	if len(result) != 2 {
		t.Fatalf("expected 2 lines for session s1, got %d", len(result))
		return
	}
}

// 單行超過 1 MiB（大型 tool result、api-request-blob）不可讓整份 transcript 讀取失敗。
func TestReadTailOversizedLine(t *testing.T) {
	path := filepath.Join(t.TempDir(), "big.jsonl")
	big := `{"type":"user","pad":"` + strings.Repeat("x", 2*1024*1024) + `"}`
	body := big + "\r\n" + `{"type":"assistant"}`
	if err := os.WriteFile(path, []byte(body), 0o600); err != nil {
		t.Fatal(err)
	}
	lines, err := ReadTail(path, 200)
	if err != nil {
		t.Fatalf("ReadTail: %v", err)
	}
	if len(lines) != 2 || lines[0].Parsed["type"] != "user" || lines[1].Parsed["type"] != "assistant" {
		t.Fatalf("got %d lines, want user+assistant", len(lines))
	}
}
