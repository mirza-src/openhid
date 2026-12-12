//go:build darwin && cgo

package injector

/*
#cgo LDFLAGS: -framework ApplicationServices -framework CoreGraphics -framework CoreFoundation
#include <ApplicationServices/ApplicationServices.h>

static void postKey(uint16_t keyCode, bool down, uint64_t flags) {
    CGEventRef ev = CGEventCreateKeyboardEvent(NULL, (CGKeyCode)keyCode, down);
    if (ev) {
        if (flags != 0) {
            CGEventSetFlags(ev, (CGEventFlags)flags);
        }
        CGEventPost(kCGHIDEventTap, ev);
        CFRelease(ev);
    }
}

static void postMouseMove(double dx, double dy, uint32_t buttons) {
    CGEventRef cur = CGEventCreate(NULL);
    CGPoint pt = CGEventGetLocation(cur);
    if (cur) CFRelease(cur);
    pt.x += dx;
    pt.y += dy;

    CGEventType typ = kCGEventMouseMoved;
    CGMouseButton btn = kCGMouseButtonLeft;
    if (buttons & 0x01) {
        typ = kCGEventLeftMouseDragged;
        btn = kCGMouseButtonLeft;
    } else if (buttons & 0x02) {
        typ = kCGEventRightMouseDragged;
        btn = kCGMouseButtonRight;
    } else if (buttons & 0x04) {
        typ = kCGEventOtherMouseDragged;
        btn = kCGMouseButtonCenter;
    }

    CGEventRef ev = CGEventCreateMouseEvent(NULL, typ, pt, btn);
    if (ev) {
        CGEventSetIntegerValueField(ev, kCGMouseEventDeltaX, (int64_t)dx);
        CGEventSetIntegerValueField(ev, kCGMouseEventDeltaY, (int64_t)dy);
        CGEventPost(kCGHIDEventTap, ev);
        CFRelease(ev);
    }
}

static void postMouseButton(uint8_t buttonBit, bool down) {
    CGEventRef cur = CGEventCreate(NULL);
    CGPoint pt = CGEventGetLocation(cur);
    if (cur) CFRelease(cur);

    CGEventType typ;
    CGMouseButton btn;
    if (buttonBit == 0x01) {
        typ = down ? kCGEventLeftMouseDown : kCGEventLeftMouseUp;
        btn = kCGMouseButtonLeft;
    } else if (buttonBit == 0x02) {
        typ = down ? kCGEventRightMouseDown : kCGEventRightMouseUp;
        btn = kCGMouseButtonRight;
    } else {
        typ = down ? kCGEventOtherMouseDown : kCGEventOtherMouseUp;
        btn = kCGMouseButtonCenter;
    }
    CGEventRef ev = CGEventCreateMouseEvent(NULL, typ, pt, btn);
    if (ev) {
        CGEventPost(kCGHIDEventTap, ev);
        CFRelease(ev);
    }
}

static void postScroll(int32_t v, int32_t h) {
    CGEventRef ev = CGEventCreateScrollWheelEvent(NULL, kCGScrollEventUnitLine, 2, v, -h);
    if (ev) {
        CGEventPost(kCGHIDEventTap, ev);
        CFRelease(ev);
    }
}
*/
import "C"

type darwinBackend struct {
	buttons uint32
	flags   uint64
}

func NewBackend() (Backend, error) {
	return &darwinBackend{}, nil
}

func (b *darwinBackend) KeyEvent(usage byte, down bool) error {
	// Update CGEventFlags for modifiers so chords like Cmd+C work properly on macOS
	switch usage {
	case 0xE0, 0xE4: // Ctrl
		b.setFlag(0x40000, down)
	case 0xE1, 0xE5: // Shift
		b.setFlag(0x20000, down)
	case 0xE2, 0xE6: // Alt/Option
		b.setFlag(0x80000, down)
	case 0xE3, 0xE7: // Cmd/GUI
		b.setFlag(0x100000, down)
	}

	m, ok := HIDToOS[usage]
	if !ok || !m.HasMac {
		return nil
	}
	C.postKey(C.uint16_t(m.MacKeyCode), C.bool(down), C.uint64_t(b.flags))
	return nil
}

func (b *darwinBackend) setFlag(flag uint64, down bool) {
	if down {
		b.flags |= flag
	} else {
		b.flags &^= flag
	}
}

func (b *darwinBackend) MouseButton(buttonBit byte, down bool) error {
	if down {
		b.buttons |= uint32(buttonBit)
	} else {
		b.buttons &^= uint32(buttonBit)
	}
	C.postMouseButton(C.uint8_t(buttonBit), C.bool(down))
	return nil
}

func (b *darwinBackend) MouseMove(dx, dy int8) error {
	C.postMouseMove(C.double(dx), C.double(dy), C.uint32_t(b.buttons))
	return nil
}

func (b *darwinBackend) MouseScroll(vWheel, hWheel int8) error {
	C.postScroll(C.int32_t(vWheel), C.int32_t(hWheel))
	return nil
}

func (b *darwinBackend) ConsumerEvent(_ uint16, _ bool) error {
	return nil
}

func (b *darwinBackend) Close() error {
	return nil
}
