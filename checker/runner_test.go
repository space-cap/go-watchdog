package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"
	"time"
)

func TestCheckerRunnerBatchingAndGracefulDrain(t *testing.T) {
	var mu sync.Mutex
	var receivedBatches [][]ReportPayload

	targetSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
	}))
	defer targetSrv.Close()

	hqSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("X-Checker-Token") != "test-token" {
			http.Error(w, "unauthorized", http.StatusUnauthorized)
			return
		}
		switch r.URL.Path {
		case "/api/checker/targets":
			targets := []Target{
				{ID: 1, Name: "t1", URL: targetSrv.URL, IntervalSeconds: 60, TimeoutSeconds: 2},
				{ID: 2, Name: "t2", URL: targetSrv.URL, IntervalSeconds: 60, TimeoutSeconds: 2},
				{ID: 3, Name: "t3", URL: targetSrv.URL, IntervalSeconds: 60, TimeoutSeconds: 2},
			}
			_ = json.NewEncoder(w).Encode(targets)
		case "/api/checker/report":
			var batch []ReportPayload
			if err := json.NewDecoder(r.Body).Decode(&batch); err != nil {
				http.Error(w, err.Error(), http.StatusBadRequest)
				return
			}
			mu.Lock()
			receivedBatches = append(receivedBatches, batch)
			mu.Unlock()
			w.WriteHeader(http.StatusOK)
		default:
			http.NotFound(w, r)
		}
	}))
	defer hqSrv.Close()

	runner := NewCheckerRunner(hqSrv.URL, "test-token", 30, 10, 3)
	runner.Start()

	// Wait briefly for initial 3 checks to run and trigger batchMaxSize=3 flush
	deadline := time.Now().Add(3 * time.Second)
	for time.Now().Before(deadline) {
		mu.Lock()
		count := len(receivedBatches)
		mu.Unlock()
		if count >= 1 {
			break
		}
		time.Sleep(25 * time.Millisecond)
	}

	runner.Stop()

	mu.Lock()
	defer mu.Unlock()
	if len(receivedBatches) != 1 {
		t.Fatalf("expected 1 batched report request, got %d", len(receivedBatches))
	}
	if len(receivedBatches[0]) != 3 {
		t.Fatalf("expected batch size 3, got %d", len(receivedBatches[0]))
	}
	for _, item := range receivedBatches[0] {
		if !item.IsSuccess || item.StatusCode != http.StatusOK {
			t.Fatalf("unexpected report result: %+v", item)
		}
	}
}
