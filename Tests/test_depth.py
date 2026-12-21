import unittest

from Tools.Render.depth import frames, inspect, summary


HEADER = dict(bb="8", input="128x72", output="128x72", spatial="0", lists="0",
              groups="2", dropped="0", draws="2", clears="1")
CLEAR = dict(i="0", z="3", view="5", clear="1")
DRAW = dict(i="1", z="3", view="5", n="2", rt="8", targets="1", cmp="2", write="1",
            omitted="0", size="128x72", samples="1", layers="0", vp="1", rect="0,0,128,72",
            range="0,1", srv="1", fmt="40")


def trace(frame, device, *rows):
    for i, row in enumerate(rows):
        fields = " ".join(f"{k}={v}" for k, v in row.items())
        yield f'info:  IDV Depth d={device} f={frame} {"present " if not i else ""}{fields}\n'


class DepthTests(unittest.TestCase):
    def test_known_order_never_approves_sampling(self):
        for clear, cmp, label in (("1", "2", "forward"), ("0", "5", "reverse")):
            rows = [dict(CLEAR, clear=clear), dict(DRAW, cmp=cmp)]
            reason, counts = inspect(HEADER, rows)
            self.assertEqual(reason, "metadata-only")
            self.assertEqual(counts[label], 2)
            self.assertIn("Color only", list(summary(trace(1, 1, HEADER, *rows)))[-1])

    def test_mismatched_draws(self):
        for update in (dict(cmp="5"), dict(view="6"), dict(z="4"), dict(samples="4"),
                       dict(size="64x64"), dict(rect="1,0,128,72"), dict(vp="2"),
                       dict(range="0,0.5"), dict(srv="0"), dict(layers="2"), dict(fmt="0")):
            with self.subTest(update=update):
                reason, _ = inspect(HEADER, [CLEAR, dict(DRAW, **update)])
                self.assertEqual(reason, "unverified-layout-or-order")

    def test_shadow_secondary_and_menu_do_not_supply_depth(self):
        for change, counter in ((dict(rt="0"), "no-rt0"), (dict(rt="9"), "offscreen"),
                                (dict(write="0", omitted="1"), "omitted")):
            reason, counts = inspect(HEADER, [CLEAR, dict(DRAW, **change)])
            self.assertEqual(reason, "no-current-direct-depth")
            self.assertEqual(counts[counter], 2)
            if counter == "offscreen":
                self.assertEqual(counts["rt9/z3/128x72/forward"], 2)

    def test_no_previous_frame_clear_or_cross_device_pairing(self):
        a = list(trace(1, 1, HEADER, CLEAR, DRAW))
        b = list(trace(1, 2, HEADER, dict(CLEAR, clear="0"), DRAW))
        c = list(trace(2, 1, dict(HEADER, groups="1", clears="0"), dict(DRAW, i="0")))
        merged = [a[0], b[0], b[1], a[1], a[2], b[2], *c]
        results = {(h["d"], h["f"]): inspect(h, rows)[0] for h, rows in frames(merged)}
        self.assertEqual(results[("1", "1")], "metadata-only")
        self.assertEqual(results[("2", "1")], "unverified-layout-or-order")
        self.assertEqual(results[("1", "2")], "unverified-layout-or-order")

    def test_reclear_or_late_overlay(self):
        header = dict(HEADER, groups="3", clears="2")
        reason, counts = inspect(header, [CLEAR, DRAW, dict(CLEAR, i="2")])
        self.assertEqual(reason, "no-current-direct-depth")
        self.assertEqual(counts["recleared"], 1)
        header = dict(HEADER, groups="3", draws="4")
        overlay = dict(DRAW, i="2", z="0", write="0")
        self.assertEqual(inspect(header, [CLEAR, DRAW, overlay])[0], "later-color")

    def test_incomplete_and_scaled(self):
        for change in (dict(groups="3"), dict(lists="1"), dict(dropped="1"), dict(draws="4")):
            self.assertEqual(inspect(dict(HEADER, **change), [CLEAR, DRAW])[0], "incomplete")
        scaled = dict(HEADER, output="256x144", spatial="1")
        self.assertEqual(inspect(scaled, [CLEAR, DRAW])[0], "scaled")
