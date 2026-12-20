// These Windows-only executables test guest execution before the game starts.
package main

import (
	"os"
	"runtime"
	"syscall"
	"unsafe"
)

func main() {
	status := 37
	if runtime.GOARCH == "amd64" {
		status = 38
	}
	if len(os.Args) > 1 && os.Args[1] == "graphics" {
		var device, context uintptr
		var level uint32
		create := syscall.NewLazyDLL("d3d11.dll").NewProc("D3D11CreateDevice")
		// Hardware device, default feature levels, D3D11_SDK_VERSION.
		result, _, _ := create.Call(0, 1, 0, 0, 0, 0, 7,
			uintptr(unsafe.Pointer(&device)), uintptr(unsafe.Pointer(&level)),
			uintptr(unsafe.Pointer(&context)))
		if int32(result) < 0 || device == 0 || level < 0xb000 {
			os.Exit(40)
		}
	}
	os.Exit(status)
}
