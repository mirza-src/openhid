package server

import (
	"encoding/json"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/gorilla/websocket"
)

type spyBackend struct {
	mu     sync.Mutex
	events []string
}

func (s *spyBackend) KeyEvent(usage byte, down bool) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if down {
		s.events = append(s.events, "key_down")
	} else {
		s.events = append(s.events, "key_up")
	}
	return nil
}

func (s *spyBackend) MouseButton(_ byte, _ bool) error    { return nil }
func (s *spyBackend) MouseMove(_, _ int8) error         { return nil }
func (s *spyBackend) MouseScroll(_, _ int8) error       { return nil }
func (s *spyBackend) ConsumerEvent(_ uint16, _ bool) error { return nil }
func (s *spyBackend) Close() error                      { return nil }

func (s *spyBackend) count() int {
	s.mu.Lock()
	defer s.mu.Unlock()
	return len(s.events)
}

func TestServerAuthAndReleaseOnDisconnect(t *testing.T) {
	sb := &spyBackend{}
	srv := New("123456", "test-host", sb)
	ts := httptest.NewServer(srv.Handler())
	defer ts.Close()

	wsURL := "ws" + strings.TrimPrefix(ts.URL, "http") + "/ws"

	// 1. Wrong PIN must be rejected with close code 4001
	badConn, _, err := websocket.DefaultDialer.Dial(wsURL, nil)
	if err != nil {
		t.Fatalf("dial failed: %v", err)
	}
	_ = badConn.WriteJSON(authMessage{Type: "auth", Pin: "000000", Device: "bad"})
	_, _, err = badConn.ReadMessage()
	if err == nil || !websocket.IsCloseError(err, 4001) {
		t.Fatalf("expected close 4001 for bad PIN, got %v", err)
	}
	_ = badConn.Close()

	// 2. Valid PIN authenticates, applies key press, and releases on disconnect
	conn, _, err := websocket.DefaultDialer.Dial(wsURL, nil)
	if err != nil {
		t.Fatalf("dial failed: %v", err)
	}
	if err := conn.WriteJSON(authMessage{Type: "auth", Pin: "123456", Device: "iphone"}); err != nil {
		t.Fatal(err)
	}
	_, ackRaw, err := conn.ReadMessage()
	if err != nil {
		t.Fatal(err)
	}
	var ack okMessage
	if err := json.Unmarshal(ackRaw, &ack); err != nil || ack.Type != "ok" || ack.Host != "test-host" {
		t.Fatalf("unexpected ack: %s", string(ackRaw))
	}

	// Send Ctrl+C pressed without sending release
	if err := conn.WriteMessage(websocket.BinaryMessage, []byte{0x01, 0x01, 0x00, 0x06, 0x00, 0x00, 0x00, 0x00, 0x00}); err != nil {
		t.Fatal(err)
	}
	_ = conn.Close()

	// Wait briefly for server defer ReleaseAll()
	deadline := time.Now().Add(2 * time.Second)
	for time.Now().Before(deadline) {
		if sb.count() == 4 { // 2 key_down + 2 key_up from ReleaseAll
			return
		}
		time.Sleep(20 * time.Millisecond)
	}
	t.Fatalf("expected 4 events (2 down + 2 up on disconnect), got %d: %+v", sb.count(), sb.events)
}
