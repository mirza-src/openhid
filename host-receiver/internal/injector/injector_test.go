package injector

import (
	"testing"

	"github.com/openhid/host-receiver/internal/protocol"
)

type recordedEvent struct {
	kind  string
	code  uint16
	down  bool
	dx    int8
	dy    int8
	vw    int8
	hw    int8
}

type mockBackend struct {
	events []recordedEvent
}

func (m *mockBackend) KeyEvent(usage byte, down bool) error {
	m.events = append(m.events, recordedEvent{kind: "key", code: uint16(usage), down: down})
	return nil
}

func (m *mockBackend) MouseButton(buttonBit byte, down bool) error {
	m.events = append(m.events, recordedEvent{kind: "mbtn", code: uint16(buttonBit), down: down})
	return nil
}

func (m *mockBackend) MouseMove(dx, dy int8) error {
	m.events = append(m.events, recordedEvent{kind: "mmove", dx: dx, dy: dy})
	return nil
}

func (m *mockBackend) MouseScroll(vWheel, hWheel int8) error {
	m.events = append(m.events, recordedEvent{kind: "mscroll", vw: vWheel, hw: hWheel})
	return nil
}

func (m *mockBackend) ConsumerEvent(usage uint16, down bool) error {
	m.events = append(m.events, recordedEvent{kind: "cons", code: usage, down: down})
	return nil
}

func (m *mockBackend) Close() error { return nil }

func TestStateTracker6KROAndReleaseAll(t *testing.T) {
	mb := &mockBackend{}
	st := NewStateTracker(mb)

	// Press LCtrl + C
	f1, _ := protocol.ParseFrame([]byte{0x01, 0x01, 0x00, 0x06, 0x00, 0x00, 0x00, 0x00, 0x00})
	if err := st.ApplyFrame(f1); err != nil {
		t.Fatal(err)
	}
	if len(mb.events) != 2 || mb.events[0].code != 0xE0 || !mb.events[0].down || mb.events[1].code != 0x06 || !mb.events[1].down {
		t.Fatalf("unexpected events after Ctrl+C press: %+v", mb.events)
	}

	// Keep LCtrl, swap C -> V
	mb.events = nil
	f2, _ := protocol.ParseFrame([]byte{0x01, 0x01, 0x00, 0x19, 0x00, 0x00, 0x00, 0x00, 0x00})
	if err := st.ApplyFrame(f2); err != nil {
		t.Fatal(err)
	}
	if len(mb.events) != 2 || mb.events[0].code != 0x06 || mb.events[0].down || mb.events[1].code != 0x19 || !mb.events[1].down {
		t.Fatalf("unexpected events after swap C->V: %+v", mb.events)
	}

	// Hold left mouse button and consumer key
	f3, _ := protocol.ParseFrame([]byte{0x02, 0x01, 0x05, 0xFB, 0x00, 0x00})
	_ = st.ApplyFrame(f3)
	f4, _ := protocol.ParseFrame([]byte{0x03, 0xE9, 0x00})
	_ = st.ApplyFrame(f4)

	// ReleaseAll should release LCtrl, V, mouse left, consumer 0x00E9
	mb.events = nil
	if err := st.ReleaseAll(); err != nil {
		t.Fatal(err)
	}
	if len(mb.events) != 4 {
		t.Fatalf("expected 4 release events, got %d: %+v", len(mb.events), mb.events)
	}
	for _, ev := range mb.events {
		if ev.down {
			t.Fatalf("expected all ReleaseAll events to have down=false, got %+v", ev)
		}
	}
}
