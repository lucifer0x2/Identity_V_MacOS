import unittest

from Tools.Render.flow import route, summary
from Tests.test_depth import CLEAR, DRAW, HEADER, trace


SCENE = dict(DRAW, rt="6", reads="0", fmt="45")
COPY = dict(op="copy", rt="7", reads="0,6")
PRESENT = dict(DRAW, z="0", write="0", n="1", reads="0,7")
HUD = dict(PRESENT, reads="0,9", n="10")


def sample(*events):
    rows = [dict(event, i=str(i)) for i, event in enumerate(events)]
    return dict(HEADER, flow="1", groups=str(len(rows)),
                draws=str(sum(int(r.get("n", 0)) for r in rows)),
                clears=str(sum("clear" in r for r in rows))), rows


class FlowTests(unittest.TestCase):
    def test_current_clear_copy_srv_and_hud(self):
        for op in ("copy", "resolve"):
            header, rows = sample(CLEAR, SCENE, dict(COPY, op=op), PRESENT, HUD)
            self.assertEqual(route(header, rows),
                             f"metadata-only z=3 fmt=45 size=128x72 forward 6-{op}->7-sample->8 "
                             "group=3 depth-input=0 later=10")
            scaled = dict(header, output="256x144", spatial="1")
            report = list(summary(trace(1, 1, scaled, *rows)))
            self.assertIn("spatial=1 metadata-only", report[0])
            self.assertIn("Color only", report[-1])

    def test_color_and_depth_declared_in_same_pass(self):
        reads = ",".join(["0", "6"] + ["15"]*126 + ["3"])
        events = CLEAR, SCENE, dict(PRESENT, reads=reads), HUD
        result = route(*sample(*events))
        self.assertIn("6-sample->8 group=2 depth-input=1 later=10", result)
        header, rows = sample(*events)
        self.assertEqual(route(dict(header, dropped="8"), rows), "incomplete")
        for sources in ("0,6,7,3", "0,7,6,3"):
            mixed = dict(PRESENT, reads=sources)
            result = route(*sample(CLEAR, SCENE, COPY, mixed, HUD))
            self.assertIn("forward 6-sample->8 group=3 depth-input=1", result)

    def test_missing_stale_overwritten_or_out_of_order(self):
        for events in [(SCENE, COPY, PRESENT), (CLEAR, COPY, SCENE, PRESENT),
                       (CLEAR, SCENE, COPY, PRESENT, CLEAR),
                       (CLEAR, SCENE, COPY, dict(COPY, op="reset", reads="0"), PRESENT),
                       (CLEAR, SCENE, COPY, dict(COPY, reads="0,9"), PRESENT),
                       (CLEAR, SCENE, COPY, dict(PRESENT, reads="0,3"))]:
            with self.subTest(events=events):
                self.assertEqual(route(*sample(*events)), "no-route")

    def test_ambiguous_and_unsupported(self):
        other = dict(SCENE, rt="9", z="10")
        both = dict(PRESENT, reads="0,7,9")
        self.assertEqual(route(*sample(CLEAR, SCENE, COPY, dict(CLEAR, z="10"), other, both)), "ambiguous")
        for fields in (dict(srv="0"), dict(view="9"), dict(samples="4"), dict(cmp="5"),
                       dict(rect="0,0,32,32"), dict(write="0"), dict(omitted="1")):
            self.assertEqual(route(*sample(CLEAR, dict(SCENE, **fields), COPY, PRESENT)), "no-route")

    def test_bad_or_legacy_trace(self):
        header, rows = sample(CLEAR, SCENE, COPY, PRESENT)
        self.assertEqual(route(HEADER, rows), "missing-flow")
        for change in (dict(lists="1"), dict(dropped="1"), dict(groups="7")):
            self.assertEqual(route(dict(header, **change), rows), "incomplete")
        self.assertEqual(route(*sample(CLEAR, SCENE, COPY, dict(PRESENT, reads="0,x"))), "incomplete")
        del rows[-1]["reads"]
        self.assertIn("malformed", list(summary(trace(1, 1, header, *rows)))[-1])

    def test_do_not_reuse_previous_frame_or_other_device(self):
        first, a = sample(CLEAR, SCENE, COPY, PRESENT)
        second, b = sample(PRESENT)
        lines = [*trace(1, 1, first, *a), *trace(1, 2, second, *b), *trace(2, 1, second, *b)]
        results = list(summary(lines))
        self.assertIn("metadata-only", results[0])
        self.assertIn("'no-route': 2", results[-1])
