//go:build darwin && !cgo

package injector

import "errors"

func NewBackend() (Backend, error) {
	return nil, errors.New("macOS builds require CGO_ENABLED=1 for CoreGraphics input injection")
}
