package main

import (
	"io"
	"os"
	"runtime"
	"syscall"
	"time"
	"unsafe"
)

func main() {
	runtime.LockOSThread()
	os.Exit(run())
}

func run() int {
	name, _ := syscall.UTF16PtrFromString("Local\\IdentityV.Gamepad")
	lock, _, err := kernel.NewProc("CreateMutexW").Call(0, 0, uintptr(unsafe.Pointer(name)))
	if lock == 0 || err == syscall.Errno(183) {
		return 2
	}
	defer syscall.CloseHandle(syscall.Handle(lock))
	if unsafe.Sizeof(input{}) != 40 || unsafe.Sizeof(state{}) != 16 || getState.Find() != nil {
		return 3
	}
	updates := make(chan config)
	go readSettings(updates)
	var c config
	var pad mapper
	var game target
	var out output
	defer out.apply(frame{})
	last := byte(0)
	report := func(status byte) bool {
		if last != status {
			last = status
			_, err := os.Stdout.Write([]byte{status})
			return err == nil
		}
		return true
	}

	var slot uintptr
	prev := time.Now()
	ticks := time.NewTicker(8 * time.Millisecond)
	defer ticks.Stop()
	for {
		select {
		case settings, ok := <-updates:
			if !ok {
				return 0
			}
			if !settings.valid() {
				return 4
			}
			c = settings
			pad.reset()
			if !out.apply(frame{}) {
				return 5
			}
		case now := <-ticks.C:
			dt := now.Sub(prev).Seconds()
			prev = now
			if c.speed == 0 {
				continue
			}
			var s state
			res, _, _ := getState.Call(slot, uintptr(unsafe.Pointer(&s)))
			status := byte('C') // Connect a controller
			var f frame
			if res != 0 {
				pad.reset()
				slot = (slot + 1) % 4
			} else if !game.focused() {
				pad.reset()
				status = 'F'
			} else {
				f = pad.step(s, c, dt)
				switch {
				case pad.paused:
					status = 'P'
				case !pad.ready:
					status = 'N'
				case c.stick == stickGame:
					status = 'G'
				default:
					status = 'A'
				}
			}
			if !out.apply(f) {
				return 5
			}
			if !report(status) {
				return 6
			}
			switch status {
			case 'F', 'C':
				ticks.Reset(100 * time.Millisecond)
			default:
				ticks.Reset(8 * time.Millisecond)
			}
		}
	}
}

// The launcher's private pipe is the lifetime of the mapping session.
// No keyboard events, controller history or account data are recorded.
func readSettings(updates chan<- config) {
	defer close(updates)
	var packet [15]byte
	for {
		if _, err := io.ReadFull(os.Stdin, packet[:]); err != nil {
			return
		}
		c := config{speed: packet[0], dead: packet[1], stick: packet[14]}
		copy(c.keys[:], packet[2:14])
		updates <- c
	}
}
