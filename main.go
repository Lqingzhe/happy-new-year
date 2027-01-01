package main

import (
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"time"

	newerror "github.com/Lqingzhe/go-common-tool/error"
	newlog "github.com/Lqingzhe/go-common-tool/log"
)

type req struct {
	TraceID  string `json:"trace_id"`
	Operator string `json:"operator"`
	DwellMs  string `json:"dwell_ms"`
}

func main() {
	logger := newlog.InitLog("listener", 0, "./log/output.log")
	if _, err := resolveHTMLFile(); err != nil {
		logger.LogInitFatal(err, "resolve html failed")
	}
	addr := os.Getenv("LISTEN_ADDR")
	if addr == "" {
		addr = ":80"
	}
	http.Handle("/", newListen(logger))
	err := http.ListenAndServe(addr, nil)
	if err != nil {
		logger.LogInitFatal(err, "begin listener failed")
		return
	}
}

type listen struct {
	logger newlog.Logger
}

func newListen(logger newlog.Logger) *listen {
	return &listen{
		logger: logger,
	}
}

func resolveHTMLFile() (string, error) {
	entries, err := os.ReadDir(".")
	if err != nil {
		return "", err
	}
	var files []string
	for _, entry := range entries {
		if entry.IsDir() {
			continue
		}
		if strings.EqualFold(filepath.Ext(entry.Name()), ".html") {
			files = append(files, entry.Name())
		}
	}
	if len(files) == 0 {
		return "", fmt.Errorf("no .html file found in working directory")
	}
	if len(files) > 1 {
		sort.Strings(files)
		return "", fmt.Errorf("multiple .html files found in working directory: %s", strings.Join(files, ", "))
	}
	return files[0], nil
}

func serveHTML(w http.ResponseWriter, r *http.Request) {
	path, err := resolveHTMLFile()
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	data, err := os.ReadFile(path)
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store, max-age=0")
	w.Header().Set("X-Content-Type-Options", "nosniff")
	w.Header().Set("Content-Length", strconv.Itoa(len(data)))
	w.WriteHeader(http.StatusOK)
	if r.Method == http.MethodHead {
		return
	}
	_, _ = w.Write(data)
}

func (l *listen) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	if r.Method == http.MethodGet || r.Method == http.MethodHead {
		switch r.URL.Path {
		case "/", "/index.html", "/happynewyear", "/新年快乐.html":
			serveHTML(w, r)
		case "/favicon.ico":
			w.WriteHeader(http.StatusNoContent)
		default:
			http.NotFound(w, r)
		}
		return
	}
	if r.Method == http.MethodOptions {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "POST, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
		w.WriteHeader(http.StatusNoContent)
		return
	}
	l.handleEvent(w, r)
}

func (l *listen) handleEvent(w http.ResponseWriter, r *http.Request) {
	defer r.Body.Close()
	begin := time.Now()
	logger := l.logger
	defer func(l newlog.Logger) {
		logger.AddLatencyAndTime(begin).Log()
	}(logger)
	data, _ := io.ReadAll(r.Body)
	request := req{}
	err := json.Unmarshal(data, &request)
	if err != nil {
		logger = logger.AddLevel(newerror.LevelError).
			AddOperation("analyse json").
			AddTraceID("nil").
			AddError(err, newerror.CodeInvalidJSON).
			AddHttpCode(http.StatusBadRequest)
		w.WriteHeader(http.StatusBadRequest)
		a, _ := json.Marshal(map[string]any{"data": map[string]any{}, "message": "json parse error", "code": newerror.CodeInvalidJSON})
		w.Write(a)
		return
	}
	logger = logger.AddOtherInfo("dwell_ms", request.DwellMs).
		AddOperation(request.Operator).
		AddTraceID(request.TraceID).
		AddHttpCode(http.StatusOK).
		AddLevel(newerror.LevelInfo)
	w.Header().Set("Access-Control-Allow-Origin", "*")
	w.WriteHeader(http.StatusOK)
	a, _ := json.Marshal(map[string]any{"data": map[string]any{}, "message": "success", "code": newerror.CodeSuccess})
	w.Write(a)
}
