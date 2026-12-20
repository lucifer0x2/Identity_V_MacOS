package main

import (
	"strings"
	"syscall"
	"unsafe"
)

var (
	user32     = syscall.NewLazyDLL("user32.dll")
	kernel     = syscall.NewLazyDLL("kernel32.dll")
	foreground = user32.NewProc("GetForegroundWindow")
	windowPID  = user32.NewProc("GetWindowThreadProcessId")
	windowText = user32.NewProc("GetWindowTextW")
	minimized  = user32.NewProc("IsIconic")
	imageName  = kernel.NewProc("QueryFullProcessImageNameW")
	sendInput  = user32.NewProc("SendInput")
	getState   = syscall.NewLazyDLL("xinput1_4.dll").NewProc("XInputGetState")
)

type target struct {
	window uintptr
	pid    uint32
}

// Verify both the client path and its play window. Exclude login dialogs,
// other Wine applications and the preserved distribution.
func (t *target) focused() bool {
	h, _, _ := foreground.Call()
	if h == 0 {
		*t = target{}
		return false
	}
	var pid uint32
	windowPID.Call(h, uintptr(unsafe.Pointer(&pid)))
	var name [32]uint16
	windowText.Call(h, uintptr(unsafe.Pointer(&name[0])), uintptr(len(name)))
	icon, _, _ := minimized.Call(h)
	if pid == 0 || icon != 0 || syscall.UTF16ToString(name[:]) != "IdentityV" {
		*t = target{}
		return false
	}
	if t.window == h && t.pid == pid {
		return true
	}
	*t = target{}
	process, err := syscall.OpenProcess(0x1000, false, pid) // QUERY_LIMITED_INFORMATION
	if err != nil {
		return false
	}
	defer syscall.CloseHandle(process)
	var path [512]uint16
	n := uint32(len(path))
	ok, _, _ := imageName.Call(uintptr(process), 0, uintptr(unsafe.Pointer(&path[0])), uintptr(unsafe.Pointer(&n)))
	if ok == 0 || !strings.EqualFold(syscall.UTF16ToString(path[:]), `C:\IDV-Check\dwrg.exe`) {
		return false
	}
	*t = target{h, pid}
	return true
}

// Win64 INPUT is 40 bytes. KEYBDINPUT shares the first 24 bytes of MOUSEINPUT.
type input struct {
	kind, pad         uint32
	x, y              int32
	data, flags, time uint32
	extra             uintptr
}

func change(code byte, down bool) input {
	if code == mouseLeft || code == mouseRight {
		flag := uint32(2) // MOUSEEVENTF_LEFTDOWN
		if code == mouseRight {
			flag = 8
		}
		if !down {
			flag <<= 1
		}
		return input{flags: flag}
	}
	flag := int32(8) // KEYEVENTF_SCANCODE
	if !down {
		flag |= 2
	}
	return input{kind: 1, x: int32(code) << 16, y: flag}
}

type output struct {
	held [256]bool
}

// Track only successfully delivered transitions so cleanup can retry key-up.
func (o *output) apply(next frame) bool {
	for i, held := range o.held {
		if held == next.keys[i] {
			continue
		}
		event := change(byte(i), !held)
		if !deliver(&event) {
			return false
		}
		o.held[i] = !held
	}
	if next.dx != 0 || next.dy != 0 {
		return deliver(&input{x: next.dx, y: next.dy, flags: 1})
	}
	return true
}

func deliver(event *input) bool {
	n, _, _ := sendInput.Call(1, uintptr(unsafe.Pointer(event)), unsafe.Sizeof(*event))
	return n == 1
}
