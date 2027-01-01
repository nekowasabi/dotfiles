#!/usr/bin/env python3
"""Fixtures for tmux open-url."""

import unittest
from importlib.machinery import SourceFileLoader
from pathlib import Path

url_at = SourceFileLoader("open_url", str(Path(__file__).with_name("open-url"))).load_module().url_at


class OpenUrlTest(unittest.TestCase):
    def test_click_on_and_off_url(self) -> None:
        line = ["see https://example.com/a?b=1&c=2. end"]
        self.assertEqual(url_at(line, 4, 0, 80), "https://example.com/a?b=1&c=2")
        self.assertIsNone(url_at(line, 1, 0, 80))
        self.assertIsNone(url_at(line, 36, 0, 80))
        self.assertIsNone(url_at(line, 70, 0, 80))

    def test_wide_chars_shift_columns(self) -> None:
        line = ["詳細はhttps://example.com/x。次"]
        self.assertEqual(url_at(line, 6, 0, 80), "https://example.com/x")
        self.assertIsNone(url_at(line, 5, 0, 80))

    def test_wrapped_at_pane_width(self) -> None:
        lines = ["https://example.com/", "path/to", "next"]
        for y in (0, 1):
            self.assertEqual(url_at(lines, 2, y, 20), "https://example.com/path/to")
        self.assertIsNone(url_at(lines, 2, 2, 20))

    def test_wrapped_inside_tui_margin(self) -> None:
        lines = ["  ⎿  https://github.com/nekowasabi/local-llm-hub/pull/", "     68", "  done"]
        for x, y in ((10, 0), (5, 1)):
            self.assertEqual(url_at(lines, x, y, 59), "https://github.com/nekowasabi/local-llm-hub/pull/68")
        self.assertIsNone(url_at(lines, 2, 1, 59))
        self.assertIsNone(url_at(lines, 3, 2, 59))
        # deliberate line break: the next word would have fitted
        self.assertEqual(url_at(["https://e.com/", "  next"], 3, 0, 59), "https://e.com/")

    def test_brackets(self) -> None:
        self.assertEqual(url_at(["[a](https://e.com/b)"], 8, 0, 80), "https://e.com/b")
        self.assertEqual(url_at(["https://e.com/b_(c)"], 8, 0, 80), "https://e.com/b_(c)")


if __name__ == "__main__":
    unittest.main()
