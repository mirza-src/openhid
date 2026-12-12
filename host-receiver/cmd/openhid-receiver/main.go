package main

import (
	"context"
	"crypto/rand"
	"errors"
	"flag"
	"fmt"
	"log"
	"math/big"
	"net"
	"net/http"
	"os"
	"os/signal"
	"runtime"
	"syscall"
	"time"

	"github.com/openhid/host-receiver/internal/injector"
	"github.com/openhid/host-receiver/internal/server"
)

func randomPin() string {
	n, err := rand.Int(rand.Reader, big.NewInt(1000000))
	if err != nil {
		return "482910"
	}
	return fmt.Sprintf("%06d", n.Int64())
}

func localIPs() []string {
	var ips []string
	ifaces, err := net.Interfaces()
	if err != nil {
		return ips
	}
	for _, iface := range ifaces {
		if (iface.Flags&net.FlagUp) == 0 || (iface.Flags&net.FlagLoopback) != 0 {
			continue
		}
		addrs, err := iface.Addrs()
		if err != nil {
			continue
		}
		for _, a := range addrs {
			if ipnet, ok := a.(*net.IPNet); ok && ipnet.IP.To4() != nil {
				ips = append(ips, ipnet.IP.String())
			}
		}
	}
	return ips
}

func main() {
	defaultHost, _ := os.Hostname()
	port := flag.Int("port", 7878, "TCP port to listen on")
	bind := flag.String("bind", "0.0.0.0", "IP address to bind")
	pin := flag.String("pin", "", "6-digit pairing PIN (random if omitted)")
	name := flag.String("name", defaultHost, "Advertised host name")
	noMDNS := flag.Bool("no-mdns", false, "Disable mDNS (_openhid._tcp) advertisement")
	flag.Parse()

	if *pin == "" {
		*pin = randomPin()
	}

	backend, err := injector.NewBackend()
	if err != nil {
		log.Fatalf("failed to initialize input injector: %v", err)
	}
	defer backend.Close()

	if !*noMDNS {
		mdnsSrv, err := server.StartMDNS(*name, *port)
		if err != nil {
			log.Printf("warning: mDNS advertisement failed (%v); connect via manual IP", err)
		} else {
			defer mdnsSrv.Shutdown()
		}
	}

	srv := server.New(*pin, *name, backend)
	httpSrv := &http.Server{
		Addr:    fmt.Sprintf("%s:%d", *bind, *port),
		Handler: srv.Handler(),
	}

	fmt.Println("==========================================")
	fmt.Printf(" OpenHID Host Receiver (%s)\n", runtime.GOOS)
	fmt.Printf(" Host Name : %s\n", *name)
	fmt.Printf(" Port      : %d\n", *port)
	fmt.Printf(" PIN       : %s\n", *pin)
	for _, ip := range localIPs() {
		fmt.Printf(" Address   : ws://%s:%d/ws\n", ip, *port)
	}
	if runtime.GOOS == "darwin" {
		fmt.Println(" Note      : Grant Accessibility permission to your terminal/binary in System Settings.")
	}
	fmt.Println("==========================================")

	go func() {
		if err := httpSrv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			log.Fatalf("http server failed: %v", err)
		}
	}()

	sigCh := make(chan os.Signal, 1)
	signal.Notify(sigCh, syscall.SIGINT, syscall.SIGTERM)
	<-sigCh

	fmt.Println("\nShutting down OpenHID Host Receiver...")
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	_ = httpSrv.Shutdown(ctx)
}
