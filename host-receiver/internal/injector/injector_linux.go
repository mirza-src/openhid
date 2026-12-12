//go:build linux

package injector

import (
	"encoding/binary"
	"errors"
	"fmt"
	"os"
	"syscall"
	"unsafe"

	"golang.org/x/sys/unix"
)

const (
	uiSetEvBit   = 0x40045564
	uiSetKeyBit  = 0x40045565
	uiSetRelBit  = 0x40045566
	uiDevSetup   = 0x405c5503
	uiDevCreate  = 0x5501
	uiDevDestroy = 0x5502

	evSyn = 0x00
	evKey = 0x01
	evRel = 0x02

	synReport = 0x00

	relX      = 0x00
	relY      = 0x01
	relHWheel = 0x06
	relWheel  = 0x08

	btnLeft   = 0x110
	btnRight  = 0x111
	btnMiddle = 0x112
	btnSide   = 0x113
	btnExtra  = 0x114

	busUSB = 0x03
)

type inputID struct {
	Bustype uint16
	Vendor  uint16
	Product uint16
	Version uint16
}

type uinputSetup struct {
	ID           inputID
	Name         [80]byte
	FfEffectsMax uint32
}

type inputEvent struct {
	Time  unix.Timeval
	Type  uint16
	Code  uint16
	Value int32
}

type linuxBackend struct {
	fd *os.File
}

func NewBackend() (Backend, error) {
	f, err := os.OpenFile("/dev/uinput", os.O_WRONLY|syscall.O_NONBLOCK, 0)
	if err != nil {
		if errors.Is(err, os.ErrPermission) {
			return nil, fmt.Errorf("cannot open /dev/uinput (%w). Add user to 'input' group or install udev rule: KERNEL==\"uinput\", MODE=\"0660\", GROUP=\"input\"", err)
		}
		return nil, fmt.Errorf("open /dev/uinput: %w", err)
	}

	b := &linuxBackend{fd: f}
	if err := b.setupDevice(); err != nil {
		_ = f.Close()
		return nil, err
	}
	return b, nil
}

func (b *linuxBackend) ioctl(req uintptr, arg uintptr) error {
	_, _, errno := unix.Syscall(unix.SYS_IOCTL, b.fd.Fd(), req, arg)
	if errno != 0 {
		return errno
	}
	return nil
}

func (b *linuxBackend) setupDevice() error {
	for _, ev := range []uintptr{evSyn, evKey, evRel} {
		if err := b.ioctl(uiSetEvBit, ev); err != nil {
			return fmt.Errorf("UI_SET_EVBIT(0x%x): %w", ev, err)
		}
	}

	// Register all mapped keyboard keys
	seen := make(map[uint16]bool)
	for _, m := range HIDToOS {
		if m.LinuxEvdev != 0 && !seen[m.LinuxEvdev] {
			seen[m.LinuxEvdev] = true
			if err := b.ioctl(uiSetKeyBit, uintptr(m.LinuxEvdev)); err != nil {
				return fmt.Errorf("UI_SET_KEYBIT(%d): %w", m.LinuxEvdev, err)
			}
		}
	}
	for _, m := range ConsumerToOS {
		if m.LinuxEvdev != 0 && !seen[m.LinuxEvdev] {
			seen[m.LinuxEvdev] = true
			if err := b.ioctl(uiSetKeyBit, uintptr(m.LinuxEvdev)); err != nil {
				return fmt.Errorf("UI_SET_KEYBIT(%d): %w", m.LinuxEvdev, err)
			}
		}
	}
	// Mouse buttons
	for _, btn := range []uintptr{btnLeft, btnRight, btnMiddle, btnSide, btnExtra} {
		if err := b.ioctl(uiSetKeyBit, btn); err != nil {
			return fmt.Errorf("UI_SET_KEYBIT(0x%x): %w", btn, err)
		}
	}

	// Relative mouse axes & wheels
	for _, rel := range []uintptr{relX, relY, relWheel, relHWheel} {
		if err := b.ioctl(uiSetRelBit, rel); err != nil {
			return fmt.Errorf("UI_SET_RELBIT(%d): %w", rel, err)
		}
	}

	var setup uinputSetup
	setup.ID = inputID{
		Bustype: busUSB,
		Vendor:  0x1209,
		Product: 0x4F48,
		Version: 1,
	}
	copy(setup.Name[:], "OpenHID Virtual Keyboard & Mouse")
	if err := b.ioctl(uiDevSetup, uintptr(unsafe.Pointer(&setup))); err != nil {
		return fmt.Errorf("UI_DEV_SETUP: %w", err)
	}
	if err := b.ioctl(uiDevCreate, 0); err != nil {
		return fmt.Errorf("UI_DEV_CREATE: %w", err)
	}
	return nil
}

func (b *linuxBackend) emit(typ, code uint16, val int32) error {
	ev := inputEvent{Type: typ, Code: code, Value: val}
	var buf [unsafe.Sizeof(ev)]byte
	// Write fields respecting host endianness
	binary.NativeEndian.PutUint64(buf[0:8], uint64(ev.Time.Sec))
	binary.NativeEndian.PutUint64(buf[8:16], uint64(ev.Time.Usec))
	binary.NativeEndian.PutUint16(buf[16:18], ev.Type)
	binary.NativeEndian.PutUint16(buf[18:20], ev.Code)
	binary.NativeEndian.PutUint32(buf[20:24], uint32(ev.Value))
	_, err := b.fd.Write(buf[:])
	return err
}

func (b *linuxBackend) sync() error {
	return b.emit(evSyn, synReport, 0)
}

func (b *linuxBackend) KeyEvent(usage byte, down bool) error {
	m, ok := HIDToOS[usage]
	if !ok || m.LinuxEvdev == 0 {
		return nil
	}
	val := int32(0)
	if down {
		val = 1
	}
	if err := b.emit(evKey, m.LinuxEvdev, val); err != nil {
		return err
	}
	return b.sync()
}

func (b *linuxBackend) MouseButton(buttonBit byte, down bool) error {
	var code uint16
	switch buttonBit {
	case 0x01:
		code = btnLeft
	case 0x02:
		code = btnRight
	case 0x04:
		code = btnMiddle
	case 0x08:
		code = btnSide
	case 0x10:
		code = btnExtra
	default:
		return nil
	}
	val := int32(0)
	if down {
		val = 1
	}
	if err := b.emit(evKey, code, val); err != nil {
		return err
	}
	return b.sync()
}

func (b *linuxBackend) MouseMove(dx, dy int8) error {
	if dx != 0 {
		if err := b.emit(evRel, relX, int32(dx)); err != nil {
			return err
		}
	}
	if dy != 0 {
		if err := b.emit(evRel, relY, int32(dy)); err != nil {
			return err
		}
	}
	return b.sync()
}

func (b *linuxBackend) MouseScroll(vWheel, hWheel int8) error {
	if vWheel != 0 {
		if err := b.emit(evRel, relWheel, int32(vWheel)); err != nil {
			return err
		}
	}
	if hWheel != 0 {
		if err := b.emit(evRel, relHWheel, int32(hWheel)); err != nil {
			return err
		}
	}
	return b.sync()
}

func (b *linuxBackend) ConsumerEvent(usage uint16, down bool) error {
	m, ok := ConsumerToOS[usage]
	if !ok || m.LinuxEvdev == 0 {
		return nil
	}
	val := int32(0)
	if down {
		val = 1
	}
	if err := b.emit(evKey, m.LinuxEvdev, val); err != nil {
		return err
	}
	return b.sync()
}

func (b *linuxBackend) Close() error {
	if b.fd == nil {
		return nil
	}
	_ = b.ioctl(uiDevDestroy, 0)
	err := b.fd.Close()
	b.fd = nil
	return err
}
