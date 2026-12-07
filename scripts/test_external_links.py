import pathlib
import tempfile
import unittest
from unittest.mock import patch

import external_links as audit


class ExternalLinksTest(unittest.TestCase):
    def test_inventory_and_dedup(self):
        with tempfile.TemporaryDirectory() as temp:
            root = pathlib.Path(temp)
            (root / "index.html").write_text(
                '<a href="https://docs.example.org/a#one">A</a>'
                '<a href="//docs.example.org/a#two">B</a>'
                '<a href="https://docs.example.org/?a=1&amp;b=2">C</a>'
                '<a href="/book/part-1/">Internal</a>'
                '<a href="https://racket.jrtx.site/book/">Internal</a>'
                '<a href="mailto:test@example.org">Mail</a>'
                '<pre>&lt;a href="https://fake.example.org/"&gt;</pre>'
                '<img src="https://images.example.org/a.png">'
                '<a href="https://docs.example.org:bad/">Bad</a>',
                encoding="utf-8")
            (root / "chapter.html").write_text(
                '<a href="https://docs.example.org/a#one">Again</a>',
                encoding="utf-8")
            with patch.object(audit, "probe") as probe:
                report = audit.audit(root)
                probe.assert_not_called()
            self.assertEqual(report["html_pages"], 2)
            self.assertEqual(report["summary"], {"not-checked": 3})
            self.assertEqual(len(report["malformed"]), 1)
            links = {link["url"]: link for link in report["links"]}
            self.assertEqual(links["https://docs.example.org/a#one"]["pages"],
                             ["chapter.html", "index.html"])
            self.assertFalse(links["https://docs.example.org/a#two"]["fragment_verified"])
            self.assertIn("https://docs.example.org/?a=1&b=2", links)
            with patch.object(audit, "probe", return_value={"status": "reachable"}) as probe:
                report = audit.audit(root, ["docs.example.org"])
                probe.assert_called_once_with(
                    "https://docs.example.org/a", {"docs.example.org"})
            self.assertEqual(report["summary"], {"not-checked": 1, "reachable": 2})

    def test_scope(self):
        allowed = {"docs.example.org"}
        self.assertEqual(audit.network_target(
            "https://docs.example.org/a#anchor", allowed), "https://docs.example.org/a")
        for url in ("http://docs.example.org/a",
                    "https://other.example.org/a",
                    "https://docs.example.org.evil.test/a",
                    "https://user@docs.example.org/a",
                    "https://docs.example.org:8443/a",
                    "https://docs.example.org/a?token=example"):
            self.assertIsNone(audit.network_target(url, allowed))

    def test_status(self):
        for code in (200, 204, 206):
            self.assertEqual(audit.classify(code), "reachable")
        for code in (404, 410):
            self.assertEqual(audit.classify(code), "review-missing")
        for code in (301, 401, 403, 429, 500, 503):
            self.assertEqual(audit.classify(code), "inconclusive")

    def test_missing_output(self):
        with tempfile.TemporaryDirectory() as temp:
            with self.assertRaisesRegex(ValueError, "no rendered HTML"):
                audit.inventory(pathlib.Path(temp))


if __name__ == "__main__":
    unittest.main()
