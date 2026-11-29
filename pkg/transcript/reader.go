package transcript

import (
	"bufio"
	"encoding/json"
	"errors"
	"io"
	"math"
	"os"
	"strings"
)

// Line 代表 transcript 中的一行
type Line struct {
	Raw    string
	Parsed map[string]interface{}
}

// ReadTail 讀取 transcript 檔案的最後 n 行並解析 JSON
func ReadTail(path string, n int) ([]Line, error) {
	if path == "" {
		return nil, nil
	}

	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer func() { _ = file.Close() }()

	// 不用 bufio.Scanner：任一行超過其上限就整份讀取失敗，而大型 tool result 與
	// api-request-blob 行可超過 1 MiB。
	reader := bufio.NewReader(file)
	var allLines []string
	for {
		line, err := reader.ReadString('\n')
		if err != nil && !errors.Is(err, io.EOF) {
			return nil, err
		}
		if line != "" {
			allLines = append(allLines, strings.TrimSuffix(strings.TrimSuffix(line, "\n"), "\r"))
		}
		if err != nil {
			break
		}
	}

	start := len(allLines) - n
	if start < 0 {
		start = 0
	}
	rawLines := allLines[start:]

	lines := make([]Line, 0, len(rawLines))
	for _, raw := range rawLines {
		l := Line{Raw: raw}
		if raw != "" {
			var parsed map[string]interface{}
			if err := json.Unmarshal([]byte(raw), &parsed); err == nil {
				l.Parsed = parsed
			}
		}
		lines = append(lines, l)
	}

	return lines, nil
}

// ReadAll 讀取 transcript 全部行並解析（用於需要完整記錄的情境）
func ReadAll(path string) ([]Line, error) {
	return ReadTail(path, math.MaxInt)
}

// FilterBySession 過濾出特定 session 的非 sidechain 行
func FilterBySession(lines []Line, sessionID string) []Line {
	var result []Line
	for _, l := range lines {
		if l.Parsed == nil {
			continue
		}
		if isSide, ok := l.Parsed["isSidechain"].(bool); ok && isSide {
			continue
		}
		if sid, ok := l.Parsed["sessionId"].(string); ok && sid == sessionID {
			result = append(result, l)
		}
	}
	return result
}
