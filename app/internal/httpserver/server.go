package httpserver

import (
	"bytes"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"log/slog"
	"net/http"
	"strconv"
	"sync/atomic"
	"time"
)

type metrics struct {
	requests  atomic.Uint64
	inFlight  atomic.Int64
	latencyNS atomic.Uint64
}

type span struct {
	TraceID           string      `json:"traceId"`
	SpanID            string      `json:"spanId"`
	Name              string      `json:"name"`
	Kind              int         `json:"kind"`
	StartTimeUnixNano string      `json:"startTimeUnixNano"`
	EndTimeUnixNano   string      `json:"endTimeUnixNano"`
	Attributes        []attribute `json:"attributes"`
	Status            spanStatus  `json:"status"`
}

type attribute struct {
	Key   string      `json:"key"`
	Value stringValue `json:"value"`
}

type stringValue struct {
	String string `json:"stringValue"`
}

type spanStatus struct {
	Code int `json:"code"`
}

func New(logger *slog.Logger, serviceName, otlpEndpoint string) http.Handler {
	m := &metrics{}
	traces := make(chan span, 256)
	if otlpEndpoint != "" {
		go traceWorker(traces, otlpEndpoint, serviceName, logger)
	}

	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("ok\n"))
	})
	mux.HandleFunc("GET /readyz", func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("ready\n"))
	})
	mux.HandleFunc("GET /metrics", func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Content-Type", "text/plain; version=0.0.4; charset=utf-8")
		_, _ = fmt.Fprintf(w, "# HELP http_requests_total Total HTTP requests handled.\n# TYPE http_requests_total counter\nhttp_requests_total %d\n# HELP http_requests_in_flight Current HTTP requests being handled.\n# TYPE http_requests_in_flight gauge\nhttp_requests_in_flight %d\n# HELP http_request_duration_seconds_sum Total request duration in seconds.\n# TYPE http_request_duration_seconds_sum counter\nhttp_request_duration_seconds_sum %f\n", m.requests.Load(), m.inFlight.Load(), float64(m.latencyNS.Load())/float64(time.Second))
	})
	mux.HandleFunc("GET /", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		_, _ = w.Write([]byte(dashboardHTML))
	})

	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/metrics" || r.URL.Path == "/healthz" || r.URL.Path == "/readyz" {
			mux.ServeHTTP(w, r)
			return
		}
		started := time.Now()
		m.inFlight.Add(1)
		rw := &statusWriter{ResponseWriter: w, status: http.StatusOK}
		mux.ServeHTTP(rw, r)
		elapsed := time.Since(started)
		m.inFlight.Add(-1)
		m.requests.Add(1)
		m.latencyNS.Add(uint64(elapsed))
		logger.Info("http request", "method", r.Method, "path", r.URL.Path, "status", rw.status, "duration_ms", elapsed.Milliseconds())
		if otlpEndpoint != "" {
			select {
			case traces <- newSpan(r, serviceName, started, time.Now(), rw.status):
			default:
				logger.Warn("trace queue full; dropping span")
			}
		}
	})
}

type statusWriter struct {
	http.ResponseWriter
	status int
}

func (w *statusWriter) WriteHeader(status int) {
	w.status = status
	w.ResponseWriter.WriteHeader(status)
}

func newSpan(r *http.Request, service string, start, end time.Time, status int) span {
	traceID := make([]byte, 16)
	spanID := make([]byte, 8)
	if _, err := rand.Read(traceID); err != nil {
		traceID = []byte("0000000000000000")
	}
	if _, err := rand.Read(spanID); err != nil {
		spanID = []byte("00000000")
	}
	code := 1
	if status >= http.StatusInternalServerError {
		code = 2
	}
	return span{
		TraceID: hex.EncodeToString(traceID), SpanID: hex.EncodeToString(spanID),
		Name: r.Method + " " + r.URL.Path, Kind: 2,
		StartTimeUnixNano: strconv.FormatInt(start.UnixNano(), 10),
		EndTimeUnixNano:   strconv.FormatInt(end.UnixNano(), 10),
		Attributes: []attribute{
			{Key: "http.request.method", Value: stringValue{String: r.Method}},
			{Key: "http.route", Value: stringValue{String: r.URL.Path}},
			{Key: "http.response.status_code", Value: stringValue{String: strconv.Itoa(status)}},
			{Key: "service.name", Value: stringValue{String: service}},
		},
		Status: spanStatus{Code: code},
	}
}

func traceWorker(queue <-chan span, endpoint, service string, logger *slog.Logger) {
	client := &http.Client{Timeout: 2 * time.Second}
	for item := range queue {
		payload := map[string]any{"resourceSpans": []any{map[string]any{
			"resource":   map[string]any{"attributes": []any{map[string]any{"key": "service.name", "value": map[string]string{"stringValue": service}}}},
			"scopeSpans": []any{map[string]any{"scope": map[string]string{"name": service}, "spans": []span{item}}},
		}}}
		body, err := json.Marshal(payload)
		if err != nil {
			logger.Warn("could not encode trace", "error", err)
			continue
		}
		request, err := http.NewRequest(http.MethodPost, endpoint+"/v1/traces", bytes.NewReader(body))
		if err != nil {
			logger.Warn("could not create trace request", "error", err)
			continue
		}
		request.Header.Set("Content-Type", "application/json")
		response, err := client.Do(request)
		if err != nil {
			logger.Warn("trace export failed", "error", err)
			continue
		}
		_ = response.Body.Close()
		if response.StatusCode >= http.StatusBadRequest {
			logger.Warn("trace collector rejected span", "status", response.StatusCode)
		}
	}
}

const dashboardHTML = `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Production-Ready AWS Infrastructure Platform</title><style>body{font:16px system-ui;background:#0b1220;color:#e5edf8;margin:0}.wrap{max-width:900px;margin:8vh auto;padding:32px}.card{background:#121e31;border:1px solid #263750;border-radius:16px;padding:28px}h1{margin-top:0;color:#7dd3fc}.pill{display:inline-block;background:#123d39;color:#99f6e4;padding:7px 12px;border-radius:20px}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:12px;margin-top:22px}.tile{padding:16px;border-radius:12px;background:#192940}</style></head><body><main class="wrap"><section class="card"><span class="pill">Platform demo</span><h1>Production-Ready AWS Infrastructure Platform</h1><p>A small Go service instrumented for Prometheus metrics, JSON logs, and OpenTelemetry traces.</p><div class="grid"><div class="tile"><strong>Health</strong><p><a href="/healthz">/healthz</a></p></div><div class="tile"><strong>Readiness</strong><p><a href="/readyz">/readyz</a></p></div><div class="tile"><strong>Metrics</strong><p><a href="/metrics">/metrics</a></p></div></div></section></main></body></html>`
