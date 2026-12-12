package protocol

import (
	"encoding/binary"
	"errors"
	"fmt"
)

const (
	FrameKeyboard   byte = 0x01
	FrameMouse      byte = 0x02
	FrameConsumer   byte = 0x03
	FrameReleaseAll byte = 0xFF
	FrameLedState   byte = 0x81
)

var (
	ErrEmptyFrame   = errors.New("empty HID frame")
	ErrUnknownFrame = errors.New("unknown HID frame type")
	ErrInvalidLen   = errors.New("invalid HID frame length")
)

type KeyboardReport struct {
	Modifiers byte
	Keys      [6]byte
}

type MouseReport struct {
	Buttons byte
	DX      int8
	DY      int8
	VWheel  int8
	HWheel  int8
}

type ConsumerReport struct {
	Usage uint16
}

type Frame struct {
	Type     byte
	Keyboard *KeyboardReport
	Mouse    *MouseReport
	Consumer *ConsumerReport
}

func ParseFrame(data []byte) (Frame, error) {
	if len(data) == 0 {
		return Frame{}, ErrEmptyFrame
	}

	switch data[0] {
	case FrameKeyboard:
		if len(data) != 9 {
			return Frame{}, fmt.Errorf("%w: keyboard expected 9 bytes, got %d", ErrInvalidLen, len(data))
		}
		var rep KeyboardReport
		rep.Modifiers = data[1]
		copy(rep.Keys[:], data[3:9])
		return Frame{Type: FrameKeyboard, Keyboard: &rep}, nil

	case FrameMouse:
		if len(data) != 6 {
			return Frame{}, fmt.Errorf("%w: mouse expected 6 bytes, got %d", ErrInvalidLen, len(data))
		}
		rep := MouseReport{
			Buttons: data[1],
			DX:      int8(data[2]),
			DY:      int8(data[3]),
			VWheel:  int8(data[4]),
			HWheel:  int8(data[5]),
		}
		return Frame{Type: FrameMouse, Mouse: &rep}, nil

	case FrameConsumer:
		if len(data) != 3 {
			return Frame{}, fmt.Errorf("%w: consumer expected 3 bytes, got %d", ErrInvalidLen, len(data))
		}
		rep := ConsumerReport{
			Usage: binary.LittleEndian.Uint16(data[1:3]),
		}
		return Frame{Type: FrameConsumer, Consumer: &rep}, nil

	case FrameReleaseAll:
		if len(data) != 1 {
			return Frame{}, fmt.Errorf("%w: release_all expected 1 byte, got %d", ErrInvalidLen, len(data))
		}
		return Frame{Type: FrameReleaseAll}, nil

	default:
		return Frame{}, fmt.Errorf("%w: 0x%02x", ErrUnknownFrame, data[0])
	}
}

func EncodeLedFrame(mask byte) []byte {
	return []byte{FrameLedState, mask}
}
