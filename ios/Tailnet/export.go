package main

/*
#include <stdlib.h>
*/
import "C"

import (
	"encoding/json"
	"fmt"
	"unsafe"
)

// The functions Swift calls. Every returned text belongs to the caller: TailnetFree.

var node Node

func text(err error) *C.char {
	if err == nil {
		return C.CString("")
	}
	return C.CString(err.Error())
}

// guard turns a crash inside the library into a message: the app must survive it.
func guard(out **C.char) {
	if r := recover(); r != nil {
		*out = C.CString(fmt.Sprint("crash: ", r))
	}
}

//export TailnetStart
func TailnetStart(dir, host, control *C.char) (out *C.char) {
	defer guard(&out)
	return text(node.Start(C.GoString(dir), C.GoString(host), C.GoString(control)))
}

//export TailnetStatus
func TailnetStatus() (out *C.char) {
	defer guard(&out)
	b, err := json.Marshal(node.Status())
	if err != nil {
		return text(err)
	}
	return C.CString(string(b))
}

//export TailnetWake
func TailnetWake() (out *C.char) {
	defer guard(&out)
	return text(node.Wake())
}

//export TailnetLogin
func TailnetLogin() (out *C.char) {
	defer guard(&out)
	return text(node.Login())
}

//export TailnetStop
func TailnetStop() { node.Stop() }

//export TailnetForget
func TailnetForget(dir *C.char) (out *C.char) {
	defer guard(&out)
	return text(node.Forget(C.GoString(dir)))
}

//export TailnetFree
func TailnetFree(p *C.char) { C.free(unsafe.Pointer(p)) }

func main() {}
