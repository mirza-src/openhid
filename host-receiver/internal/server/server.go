package server

import (
	"crypto/subtle"
	"encoding/json"
	"log"
	"net/http"
	"os"
	"runtime"
	"sync"
	"time"

	"github.com/gorilla/websocket"
	"github.com/openhid/host-receiver/internal/injector"
	"github.com/openhid/host-receiver/internal/protocol"
)

const (
	authTimeout  = 10 * time.Second
	readTimeout  = 60 * time.Second
	pingInterval = 20 * time.Second
)

type authMessage struct {
	Type   string `json:"type"`
	Pin    string `json:"pin"`
	Device string `json:"device"`
}

type okMessage struct {
	Type string `json:"type"`
	Host string `json:"host"`
	OS   string `json:"os"`
}

type Server struct {
	pin      string
	hostname string
	backend  injector.Backend
	upgrader websocket.Upgrader

	mu         sync.Mutex
	activeConn *websocket.Conn
}

func New(pin, hostname string, backend injector.Backend) *Server {
	if hostname == "" {
		h, err := os.Hostname()
		if err != nil {
			hostname = "openhid-host"
		} else {
			hostname = h
		}
	}
	return &Server{
		pin:      pin,
		hostname: hostname,
		backend:  backend,
		upgrader: websocket.Upgrader{
			CheckOrigin: func(_ *http.Request) bool { return true },
		},
	}
}

func (s *Server) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("/ws", s.handleWS)
	mux.HandleFunc("/health", func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("ok\n"))
	})
	return mux
}

func (s *Server) handleWS(w http.ResponseWriter, r *http.Request) {
	conn, err := s.upgrader.Upgrade(w, r, nil)
	if err != nil {
		log.Printf("websocket upgrade failed: %v", err)
		return
	}
	defer conn.Close()

	// Auth handshake
	_ = conn.SetReadDeadline(time.Now().Add(authTimeout))
	msgType, raw, err := conn.ReadMessage()
	if err != nil || msgType != websocket.TextMessage {
		_ = conn.WriteControl(websocket.CloseMessage,
			websocket.FormatCloseMessage(4001, "auth required"),
			time.Now().Add(time.Second))
		return
	}

	var auth authMessage
	if err := json.Unmarshal(raw, &auth); err != nil || auth.Type != "auth" {
		_ = conn.WriteControl(websocket.CloseMessage,
			websocket.FormatCloseMessage(4001, "invalid auth payload"),
			time.Now().Add(time.Second))
		return
	}

	if subtle.ConstantTimeCompare([]byte(auth.Pin), []byte(s.pin)) != 1 {
		log.Printf("rejected client %q from %s: invalid PIN", auth.Device, r.RemoteAddr)
		_ = conn.WriteControl(websocket.CloseMessage,
			websocket.FormatCloseMessage(4001, "invalid pin"),
			time.Now().Add(time.Second))
		return
	}

	// Replace any previous active controller cleanly
	s.mu.Lock()
	if s.activeConn != nil {
		_ = s.activeConn.Close()
	}
	s.activeConn = conn
	s.mu.Unlock()

	defer func() {
		s.mu.Lock()
		if s.activeConn == conn {
			s.activeConn = nil
		}
		s.mu.Unlock()
	}()

	ack := okMessage{
		Type: "ok",
		Host: s.hostname,
		OS:   runtime.GOOS,
	}
	if err := conn.WriteJSON(ack); err != nil {
		return
	}

	deviceName := auth.Device
	if deviceName == "" {
		deviceName = r.RemoteAddr
	}
	log.Printf("client connected: %s (%s)", deviceName, r.RemoteAddr)

	tracker := injector.NewStateTracker(s.backend)
	defer func() {
		if err := tracker.ReleaseAll(); err != nil {
			log.Printf("release all error on disconnect: %v", err)
		}
		log.Printf("client disconnected: %s", deviceName)
	}()

	_ = conn.SetReadDeadline(time.Now().Add(readTimeout))
	conn.SetPongHandler(func(string) error {
		return conn.SetReadDeadline(time.Now().Add(readTimeout))
	})

	done := make(chan struct{})
	defer close(done)
	go func() {
		ticker := time.NewTicker(pingInterval)
		defer ticker.Stop()
		for {
			select {
			case <-ticker.C:
				if err := conn.WriteControl(websocket.PingMessage, nil, time.Now().Add(2*time.Second)); err != nil {
					return
				}
			case <-done:
				return
			}
		}
	}()

	for {
		mt, payload, err := conn.ReadMessage()
		if err != nil {
			return
		}
		_ = conn.SetReadDeadline(time.Now().Add(readTimeout))
		if mt != websocket.BinaryMessage {
			continue
		}
		frame, err := protocol.ParseFrame(payload)
		if err != nil {
			log.Printf("ignoring malformed frame: %v", err)
			continue
		}
		if err := tracker.ApplyFrame(frame); err != nil {
			log.Printf("inject error: %v", err)
		}
	}
}
