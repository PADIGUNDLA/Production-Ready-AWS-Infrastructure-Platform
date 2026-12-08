package httpserver

import (
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestHealthAndReadiness(t *testing.T) {
	handler := New(slog.New(slog.NewTextHandler(io.Discard, nil)), "test", "")
	for _, path := range []string{"/healthz", "/readyz"} {
		t.Run(path, func(t *testing.T) {
			response := httptest.NewRecorder()
			handler.ServeHTTP(response, httptest.NewRequest(http.MethodGet, path, nil))
			if response.Code != http.StatusOK {
				t.Fatalf("status = %d, want %d", response.Code, http.StatusOK)
			}
		})
	}
}

func TestMetricsEndpointAndRequestCounter(t *testing.T) {
	handler := New(slog.New(slog.NewTextHandler(io.Discard, nil)), "test", "")
	page := httptest.NewRecorder()
	handler.ServeHTTP(page, httptest.NewRequest(http.MethodGet, "/", nil))
	metricsResponse := httptest.NewRecorder()
	handler.ServeHTTP(metricsResponse, httptest.NewRequest(http.MethodGet, "/metrics", nil))
	if !strings.Contains(metricsResponse.Body.String(), "http_requests_total 1") {
		t.Fatalf("metrics did not count the dashboard request: %s", metricsResponse.Body.String())
	}
	if !strings.Contains(page.Body.String(), "Production-Ready AWS Infrastructure Platform") {
		t.Fatal("dashboard response is missing its title")
	}
}
