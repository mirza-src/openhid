package server

import (
	"fmt"
	"runtime"

	"github.com/grandcat/zeroconf"
)

func StartMDNS(instanceName string, port int) (*zeroconf.Server, error) {
	if instanceName == "" {
		instanceName = "openhid-host"
	}
	txt := []string{
		fmt.Sprintf("os=%s", runtime.GOOS),
		"proto=openhid-v1",
	}
	return zeroconf.Register(instanceName, "_openhid._tcp", "local.", port, txt, nil)
}
