// Package main translates a single controller into held keys and relative motion.
package main

import "math"

type state struct {
	packet         uint32
	buttons        uint16
	left, right    byte
	lx, ly, rx, ry int16
}

// One byte per setting. Bindings are PC scan codes or the two mouse buttons.
type config struct {
	speed byte
	dead  byte
	keys  [12]byte // A B X Y LB RB LT RT Up Down Left Right
	stick byte     // Left stick mapping only. The controller stays visible to the game.
}

const (
	mouseLeft  = 0x80
	mouseRight = 0x81
	menu       = 0x0010
	stickWASD  = 0
	stickGame  = 1
)

func (c config) valid() bool {
	if c.speed < 4 || c.speed > 32 || c.dead < 10 || c.dead > 40 || c.stick > stickGame {
		return false
	}
	for _, k := range c.keys {
		switch k {
		case 0, 2, 3, 4, 5, 16, 17, 18, 19, 20, 23, 25, 29, 30, 31, 32,
			33, 34, 42, 44, 45, 46, 47, 48, 49, 50, 57, mouseLeft, mouseRight:
		default:
			return false
		}
	}
	return true
}

type frame struct {
	keys   [256]bool
	dx, dy int32
}

type mapper struct {
	ready, paused, menuHeld bool
	x, y                    float64
}

func (m *mapper) reset() {
	m.ready = false
	m.x, m.y = 0, 0
}

// No input after reconnect, reconfiguration or refocus until controls rest.
func (m *mapper) step(s state, c config, seconds float64) frame {
	var f frame
	dead := float64(c.dead) / 100
	lx, ly := float64(s.lx)/32768, float64(s.ly)/32768
	rx, ry := float64(s.rx)/32768, -float64(s.ry)/32768
	r := math.Hypot(rx, ry)
	pressed := s.buttons&menu != 0
	if pressed && !m.menuHeld && (m.ready || m.paused) {
		m.paused = !m.paused
		m.reset()
	}
	m.menuHeld = pressed
	if m.paused || !m.ready {
		m.ready = !m.paused && s.buttons == 0 && s.left < 40 && s.right < 40 &&
			math.Hypot(lx, ly) <= dead && r <= dead
		return f
	}

	// Eight directions with 22.5 degree sector boundaries.
	if c.stick == stickWASD && math.Hypot(lx, ly) > dead {
		if math.Abs(lx) > math.Abs(ly)*0.41421356 {
			f.keys[30], f.keys[32] = lx < 0, lx > 0 // A, D
		}
		if math.Abs(ly) > math.Abs(lx)*0.41421356 {
			f.keys[17], f.keys[31] = ly > 0, ly < 0 // W, S
		}
	}
	for i, mask := range [...]uint16{0x1000, 0x2000, 0x4000, 0x8000, 0x100, 0x200, 0, 0, 1, 2, 4, 8} {
		if s.buttons&mask != 0 || i == 6 && s.left >= 40 || i == 7 && s.right >= 40 {
			if key := c.keys[i]; key != 0 {
				f.keys[key] = true
			}
		}
	}
	if r <= dead {
		m.x, m.y = 0, 0
		return f
	}
	// Radial dead zone, finer control near center and no jump after a stall.
	t := (math.Min(r, 1) - dead) / (1 - dead)
	scale := t * (0.35 + 0.65*t) * float64(c.speed) * 100 * math.Min(seconds, 0.025) / r
	m.x += rx * scale
	m.y += ry * scale
	f.dx, f.dy = int32(m.x), int32(m.y)
	m.x -= float64(f.dx)
	m.y -= float64(f.dy)
	return f
}
