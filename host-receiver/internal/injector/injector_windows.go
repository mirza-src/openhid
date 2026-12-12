//go:build windows

package injector

import (
	"fmt"
	"syscall"
	"unsafe"
)

const (
	inputMouse    uint32 = 0
	inputKeyboard uint32 = 1

	keyeventfExtendedKey uint32 = 0x0001
	keyeventfKeyUp       uint32 = 0x0002
	keyeventfScancode    uint32 = 0x0008

	mouseeventfMove       uint32 = 0x0001
	mouseeventfLeftDown   uint32 = 0x0002
	mouseeventfLeftUp     uint32 = 0x0004
	mouseeventfRightDown  uint32 = 0x0008
	mouseeventfRightUp    uint32 = 0x0010
	mouseeventfMiddleDown uint32 = 0x0020
	mouseeventfMiddleUp   uint32 = 0x0040
	mouseeventfXDown      uint32 = 0x0080
	mouseeventfXUp        uint32 = 0x0100
	mouseeventfWheel      uint32 = 0x0800
	mouseeventfHWheel     uint32 = 0x1000

	xButton1 uint32 = 0x0001
	xButton2 uint32 = 0x0002

	wheelDelta int32 = 120
)

var (
	user32        = syscall.NewLazyDLL("user32.dll")
	procSendInput = user32.NewProc("SendInput")
)

type mouseInput struct {
	dx          int32
	dy          int32
	mouseData   uint32
	dwFlags     uint32
	time        uint32
	dwExtraInfo uintptr
}

type keybdInput struct {
	wVk         uint16
	wScan       uint16
	dwFlags     uint32
	time        uint32
	dwExtraInfo uintptr
}

// winMouseWrap matches Windows INPUT size (40 bytes on amd64/arm64).
type winMouseWrap struct {
	inputType uint32
	mi        mouseInput
}

type winKeybdWrap struct {
	inputType uint32
	ki        keybdInput
	_pad      [8]byte
}

type windowsBackend struct{}

func NewBackend() (Backend, error) {
	if err := procSendInput.Find(); err != nil {
		return nil, fmt.Errorf("user32.SendInput unavailable: %w", err)
	}
	return &windowsBackend{}, nil
}

func sendInputPtr(ptr unsafe.Pointer, size uintptr) error {
	ret, _, err := procSendInput.Call(1, uintptr(ptr), size)
	if ret == 0 {
		return fmt.Errorf("SendInput failed: %w", err)
	}
	return nil
}

func (b *windowsBackend) KeyEvent(usage byte, down bool) error {
	m, ok := HIDToOS[usage]
	if !ok || m.WinScan == 0 {
		return nil
	}
	flags := keyeventfScancode
	if m.WinExt {
		flags |= keyeventfExtendedKey
	}
	if !down {
		flags |= keyeventfKeyUp
	}
	in := winKeybdWrap{
		inputType: inputKeyboard,
		ki: keybdInput{
			wScan:   m.WinScan,
			dwFlags: flags,
		},
	}
	return sendInputPtr(unsafe.Pointer(&in), unsafe.Sizeof(winMouseWrap{}))
}

func (b *windowsBackend) MouseButton(buttonBit byte, down bool) error {
	var mi mouseInput
	switch buttonBit {
	case 0x01:
		if down {
			mi.dwFlags = mouseeventfLeftDown
		} else {
			mi.dwFlags = mouseeventfLeftUp
		}
	case 0x02:
		if down {
			mi.dwFlags = mouseeventfRightDown
		} else {
			mi.dwFlags = mouseeventfRightUp
		}
	case 0x04:
		if down {
			mi.dwFlags = mouseeventfMiddleDown
		} else {
			mi.dwFlags = mouseeventfMiddleUp
		}
	case 0x08:
		mi.mouseData = xButton1
		if down {
			mi.dwFlags = mouseeventfXDown
		} else {
			mi.dwFlags = mouseeventfXUp
		}
	case 0x10:
		mi.mouseData = xButton2
		if down {
			mi.dwFlags = mouseeventfXDown
		} else {
			mi.dwFlags = mouseeventfXUp
		}
	default:
		return nil
	}
	in := winMouseWrap{inputType: inputMouse, mi: mi}
	return sendInputPtr(unsafe.Pointer(&in), unsafe.Sizeof(in))
}

func (b *windowsBackend) MouseMove(dx, dy int8) error {
	in := winMouseWrap{
		inputType: inputMouse,
		mi: mouseInput{
			dx:      int32(dx),
			dy:      int32(dy),
			dwFlags: mouseeventfMove,
		},
	}
	return sendInputPtr(unsafe.Pointer(&in), unsafe.Sizeof(in))
}

func (b *windowsBackend) MouseScroll(vWheel, hWheel int8) error {
	if vWheel != 0 {
		in := winMouseWrap{
			inputType: inputMouse,
			mi: mouseInput{
				mouseData: uint32(int32(vWheel) * wheelDelta),
				dwFlags:   mouseeventfWheel,
			},
		}
		if err := sendInputPtr(unsafe.Pointer(&in), unsafe.Sizeof(in)); err != nil {
			return err
		}
	}
	if hWheel != 0 {
		in := winMouseWrap{
			inputType: inputMouse,
			mi: mouseInput{
				mouseData: uint32(int32(hWheel) * wheelDelta),
				dwFlags:   mouseeventfHWheel,
			},
		}
		if err := sendInputPtr(unsafe.Pointer(&in), unsafe.Sizeof(in)); err != nil {
			return err
		}
	}
	return nil
}

func (b *windowsBackend) ConsumerEvent(usage uint16, down bool) error {
	m, ok := ConsumerToOS[usage]
	if !ok || m.WinVK == 0 {
		return nil
	}
	var flags uint32
	if !down {
		flags |= keyeventfKeyUp
	}
	in := winKeybdWrap{
		inputType: inputKeyboard,
		ki: keybdInput{
			wVk:     m.WinVK,
			dwFlags: flags,
		},
	}
	return sendInputPtr(unsafe.Pointer(&in), unsafe.Sizeof(winMouseWrap{}))
}

func (b *windowsBackend) Close() error {
	return nil
}
