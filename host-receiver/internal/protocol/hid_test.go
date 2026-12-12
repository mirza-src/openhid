package protocol

import "testing"

func TestParseCanonicalVectors(t *testing.T) {
	t.Run("Vector 1: Ctrl+C pressed", func(t *testing.T) {
		raw := []byte{0x01, 0x01, 0x00, 0x06, 0x00, 0x00, 0x00, 0x00, 0x00}
		f, err := ParseFrame(raw)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if f.Type != FrameKeyboard || f.Keyboard == nil {
			t.Fatalf("expected keyboard frame")
		}
		if f.Keyboard.Modifiers != 0x01 || f.Keyboard.Keys[0] != 0x06 {
			t.Fatalf("unexpected keyboard payload: %+v", f.Keyboard)
		}
	})

	t.Run("Vector 2: Keyboard all released", func(t *testing.T) {
		raw := []byte{0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00}
		f, err := ParseFrame(raw)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if f.Keyboard.Modifiers != 0 || f.Keyboard.Keys != [6]byte{} {
			t.Fatalf("expected zeroed keyboard report, got %+v", f.Keyboard)
		}
	})

	t.Run("Vector 3: Mouse move +10,-5 with Left button held", func(t *testing.T) {
		raw := []byte{0x02, 0x01, 0x0A, 0xFB, 0x00, 0x00}
		f, err := ParseFrame(raw)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if f.Type != FrameMouse || f.Mouse == nil {
			t.Fatalf("expected mouse frame")
		}
		if f.Mouse.Buttons != 0x01 || f.Mouse.DX != 10 || f.Mouse.DY != -5 || f.Mouse.VWheel != 0 || f.Mouse.HWheel != 0 {
			t.Fatalf("unexpected mouse payload: %+v", f.Mouse)
		}
	})

	t.Run("Vector 4: Mouse scroll v=-3, h=+2", func(t *testing.T) {
		raw := []byte{0x02, 0x00, 0x00, 0x00, 0xFD, 0x02}
		f, err := ParseFrame(raw)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if f.Mouse.VWheel != -3 || f.Mouse.HWheel != 2 {
			t.Fatalf("unexpected scroll payload: %+v", f.Mouse)
		}
	})

	t.Run("Vector 5: Consumer Volume Up (0x00E9)", func(t *testing.T) {
		raw := []byte{0x03, 0xE9, 0x00}
		f, err := ParseFrame(raw)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if f.Type != FrameConsumer || f.Consumer == nil || f.Consumer.Usage != 0x00E9 {
			t.Fatalf("unexpected consumer payload: %+v", f.Consumer)
		}
	})

	t.Run("Vector 6: Release All", func(t *testing.T) {
		raw := []byte{0xFF}
		f, err := ParseFrame(raw)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if f.Type != FrameReleaseAll {
			t.Fatalf("expected release all frame, got 0x%02x", f.Type)
		}
	})
}

func TestParseErrors(t *testing.T) {
	cases := [][]byte{
		{},
		{0x01, 0x00},
		{0x02, 0x00, 0x00},
		{0x03, 0x00},
		{0xFF, 0x00},
		{0x42, 0x01},
	}
	for _, tc := range cases {
		if _, err := ParseFrame(tc); err == nil {
			t.Errorf("expected error for frame %x", tc)
		}
	}
}
