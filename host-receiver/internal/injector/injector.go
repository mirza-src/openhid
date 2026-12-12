package injector

import "github.com/openhid/host-receiver/internal/protocol"

// Backend performs OS-level input injection.
type Backend interface {
	KeyEvent(usage byte, down bool) error
	MouseButton(buttonBit byte, down bool) error
	MouseMove(dx, dy int8) error
	MouseScroll(vWheel, hWheel int8) error
	ConsumerEvent(usage uint16, down bool) error
	Close() error
}

// StateTracker diffs consecutive HID reports and emits edge events so OS input
// behaves identically to a physical keyboard & mouse.
type StateTracker struct {
	backend      Backend
	lastModMask  byte
	lastKeys     map[byte]struct{}
	lastButtons  byte
	lastConsumer uint16
}

func NewStateTracker(backend Backend) *StateTracker {
	return &StateTracker{
		backend:  backend,
		lastKeys: make(map[byte]struct{}),
	}
}

func (s *StateTracker) ApplyFrame(f protocol.Frame) error {
	switch f.Type {
	case protocol.FrameKeyboard:
		return s.applyKeyboard(f.Keyboard)
	case protocol.FrameMouse:
		return s.applyMouse(f.Mouse)
	case protocol.FrameConsumer:
		return s.applyConsumer(f.Consumer)
	case protocol.FrameReleaseAll:
		return s.ReleaseAll()
	default:
		return nil
	}
}

func (s *StateTracker) applyKeyboard(rep *protocol.KeyboardReport) error {
	if rep == nil {
		return nil
	}
	// Diff modifier bits (0xE0..0xE7)
	for bit := 0; bit < 8; bit++ {
		mask := byte(1 << bit)
		wasDown := (s.lastModMask & mask) != 0
		isDown := (rep.Modifiers & mask) != 0
		if wasDown != isDown {
			usage := byte(0xE0 + bit)
			if err := s.backend.KeyEvent(usage, isDown); err != nil {
				return err
			}
		}
	}
	s.lastModMask = rep.Modifiers

	nextKeys := make(map[byte]struct{}, 6)
	for _, k := range rep.Keys {
		if k != 0 {
			nextKeys[k] = struct{}{}
		}
	}

	// Keys released
	for k := range s.lastKeys {
		if _, stillDown := nextKeys[k]; !stillDown {
			if err := s.backend.KeyEvent(k, false); err != nil {
				return err
			}
		}
	}

	// Keys newly pressed
	for _, k := range rep.Keys {
		if k == 0 {
			continue
		}
		if _, wasDown := s.lastKeys[k]; !wasDown {
			if err := s.backend.KeyEvent(k, true); err != nil {
				return err
			}
		}
	}

	s.lastKeys = nextKeys
	return nil
}

func (s *StateTracker) applyMouse(rep *protocol.MouseReport) error {
	if rep == nil {
		return nil
	}
	for bit := 0; bit < 5; bit++ {
		mask := byte(1 << bit)
		wasDown := (s.lastButtons & mask) != 0
		isDown := (rep.Buttons & mask) != 0
		if wasDown != isDown {
			if err := s.backend.MouseButton(mask, isDown); err != nil {
				return err
			}
		}
	}
	s.lastButtons = rep.Buttons

	if rep.DX != 0 || rep.DY != 0 {
		if err := s.backend.MouseMove(rep.DX, rep.DY); err != nil {
			return err
		}
	}
	if rep.VWheel != 0 || rep.HWheel != 0 {
		if err := s.backend.MouseScroll(rep.VWheel, rep.HWheel); err != nil {
			return err
		}
	}
	return nil
}

func (s *StateTracker) applyConsumer(rep *protocol.ConsumerReport) error {
	if rep == nil {
		return nil
	}
	if s.lastConsumer != 0 && s.lastConsumer != rep.Usage {
		if err := s.backend.ConsumerEvent(s.lastConsumer, false); err != nil {
			return err
		}
	}
	if rep.Usage != 0 && rep.Usage != s.lastConsumer {
		if err := s.backend.ConsumerEvent(rep.Usage, true); err != nil {
			return err
		}
	}
	s.lastConsumer = rep.Usage
	return nil
}

func (s *StateTracker) ReleaseAll() error {
	if err := s.applyKeyboard(&protocol.KeyboardReport{}); err != nil {
		return err
	}
	if err := s.applyMouse(&protocol.MouseReport{}); err != nil {
		return err
	}
	if err := s.applyConsumer(&protocol.ConsumerReport{}); err != nil {
		return err
	}
	return nil
}
