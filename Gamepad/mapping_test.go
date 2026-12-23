package main

import (
	"math"
	"testing"
)

var defaults = config{14, 23, [12]byte{57, 29, 16, 18, 42, 33, 129, 128, 2, 3, 4, 5}, stickWASD}

func TestGameStick(t *testing.T) {
	c := defaults
	c.stick = stickGame
	if !c.valid() {
		t.Fatal("game stick rejected")
	}
	for angle := 0; angle < 360; angle++ {
		radians := float64(angle) * math.Pi / 180
		s := state{lx: int16(32000 * math.Sin(radians)), ly: int16(32000 * math.Cos(radians))}
		m := mapper{ready: true}
		if m.step(s, c, .008) != (frame{}) {
			t.Fatalf("unexpected left stick output at %d degrees", angle)
		}
		s.rx, s.buttons, s.right = 32000, 0x1000, 80
		f := m.step(s, c, .008)
		if f.dx <= 0 || !f.keys[57] || !f.keys[mouseLeft] {
			t.Fatal("lost camera or button mapping")
		}
	}
	c.stick = 255
	if c.valid() {
		t.Fatal("invalid stick mode accepted")
	}
}

func TestStickSwitch(t *testing.T) {
	m := mapper{ready: true}
	c := defaults
	held := state{ly: 30000}
	if !m.step(held, c, .008).keys[17] {
		t.Fatal("expected W")
	}
	for _, mode := range []byte{stickGame, stickWASD} {
		c.stick = mode
		m.reset()
		if m.step(held, c, .008) != (frame{}) || m.ready {
			t.Fatal("mode change must wait for neutral")
		}
		m.step(state{}, c, .008)
		if m.step(held, c, .008).keys[17] != (mode == stickWASD) {
			t.Fatal("wrong movement after rearming")
		}
	}
}

func TestSettings(t *testing.T) {
	if !defaults.valid() {
		t.Fatal("default settings rejected")
	}
	for _, bad := range []config{{}, {speed: 33, dead: 15}, {speed: 8, dead: 9},
		{speed: 14, dead: 20, keys: [12]byte{255}}} {
		if bad.valid() {
			t.Fatal("accepted bad packet")
		}
	}
}

func TestMovement(t *testing.T) {
	for _, test := range []struct {
		x, y int16
		keys []int
	}{
		{0, 0, nil}, {6144, 0, nil}, {0, 32767, []int{17}},
		{32767, 2000, []int{32}}, {-32768, -2000, []int{30}},
		{0, -32768, []int{31}}, {28000, 28000, []int{17, 32}},
		{-18000, -22000, []int{30, 31}}, {-18000, 22000, []int{30, 17}},
		{18000, -22000, []int{32, 31}},
	} {
		var want frame
		for _, key := range test.keys {
			want.keys[key] = true
		}
		m := mapper{ready: true}
		if m.step(state{lx: test.x, ly: test.y}, defaults, .008) != want {
			t.Errorf("wrong direction %v", test)
		}
	}
}

func TestCamera(t *testing.T) {
	m := mapper{ready: true}
	if m.step(state{rx: 1000}, defaults, .008) != (frame{}) {
		t.Fatal("center drift")
	}
	distance := 0
	for i := 0; i < 125; i++ {
		f := m.step(state{ry: 32767}, defaults, .008)
		distance -= int(f.dy)
	}
	if distance < 1398 || distance > 1400 {
		t.Fatal("speed or fractional movement", distance)
	}
	if f := m.step(state{rx: -32768}, defaults, 5); f.dx != -35 {
		t.Fatal("uncapped jump", f.dx)
	}
}

func TestPauseAndFocus(t *testing.T) {
	var m mapper
	held := state{lx: 32000, rx: 32000, right: 120, buttons: 0x1000}
	step := func(s state) frame { return m.step(s, defaults, .008) }
	if step(held) != (frame{}) {
		t.Fatal("must start neutral")
	}
	step(state{})
	f := step(held)
	if !f.keys[32] || !f.keys[57] || !f.keys[mouseLeft] || f.dx <= 0 {
		t.Fatal("simultaneous controls")
	}
	m.reset()
	if step(held) != (frame{}) {
		t.Fatal("held controls leaked across focus, settings or disconnect")
	}
	step(state{})
	for i := 0; i < 10; i++ {
		if step(state{buttons: menu}) != (frame{}) || !m.paused {
			t.Fatal("menu must pause once until released")
		}
	}
	if step(held) != (frame{}) {
		t.Fatal("pause ignored")
	}
	step(state{buttons: menu})
	if m.paused || step(held) != (frame{}) {
		t.Fatal("must resume only at rest")
	}
	step(state{})
	if step(held) != f {
		t.Fatal("did not resume")
	}
}

func TestBindings(t *testing.T) {
	c := defaults
	c.keys[1] = c.keys[0]
	c.keys[3] = 0
	m := mapper{ready: true}
	for _, mask := range []uint16{0x1000, 0x3000, 0x2000} {
		if !m.step(state{buttons: mask}, c, .008).keys[57] {
			t.Fatal("shared key released early")
		}
	}
	if m.step(state{buttons: 0x8000}, c, .008) != (frame{}) {
		t.Fatal("disabled binding")
	}
	if !m.step(state{left: 40}, c, .008).keys[mouseRight] {
		t.Fatal("left trigger")
	}
}
