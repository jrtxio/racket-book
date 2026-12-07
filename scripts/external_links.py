"""Inventory rendered external anchors; optionally probe explicitly selected hosts.

Network checks are advisory, for trusted published content only. No external
network access is needed for the inventory or its unit tests.
"""
import argparse
import collections
import html.parser
import json
import pathlib
import sys
import urllib.error
import urllib.parse
import urllib.request

SITE = "https://racket.jrtx.site/"
REDIRECTS = 5
TIMEOUT = 8


class Anchors(html.parser.HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.links = []

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            for name, value in attrs:
                if name == "href" and value:
                    self.links.append(value.strip())
                    break


def inventory(root):
    pages = sorted(root.rglob("*.html"))
    if not pages:
        raise ValueError("no rendered HTML pages in " + str(root))
    refs = collections.defaultdict(set)
    malformed = []
    for page in pages:
        name = page.relative_to(root).as_posix()
        parser = Anchors()
        parser.feed(page.read_text(encoding="utf-8"))
        parser.close()
        for href in parser.links:
            if not href.lower().startswith(("https:", "http:", "//")):
                continue
            try:
                url = urllib.parse.urlsplit(urllib.parse.urljoin(SITE, href))
                if url.scheme not in ("http", "https") or not url.hostname:
                    raise ValueError("missing HTTP host")
                # Accessing port also detects malformed port numbers.
                _ = url.port
                if url.hostname == urllib.parse.urlsplit(SITE).hostname:
                    continue
                refs[url.geturl()].add(name)
            except ValueError:
                malformed.append({"href": href, "page": name})
    links = [{"url": url, "pages": sorted(refs[url])} for url in sorted(refs)]
    return {"html_pages": len(pages), "links": links, "malformed": malformed}


def network_target(url, allowed):
    """Return a fragment-free HTTPS target, or None if outside explicit scope."""
    try:
        parts = urllib.parse.urlsplit(url)
        if (parts.scheme != "https" or parts.hostname not in allowed
                or parts.username is not None or parts.password is not None
                or parts.port not in (None, 443) or parts.query):
            return None
        return parts._replace(fragment="").geturl()
    except ValueError:
        return None


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def classify(status):
    if 200 <= status < 300:
        return "reachable"
    if status in (404, 410):
        return "review-missing"
    return "inconclusive"


def probe(target, allowed):
    # No cookies, authorization headers, or inherited proxy configuration.
    opener = urllib.request.build_opener(
        urllib.request.ProxyHandler({}), NoRedirect())
    current = target
    seen = set()
    for _ in range(REDIRECTS + 1):
        if current in seen:
            return {"status": "inconclusive", "reason": "redirect-loop"}
        seen.add(current)
        try:
            request = urllib.request.Request(
                current, headers={"User-Agent": "RacketBookLinkAudit/1.0"},
                method="GET")
            with opener.open(request, timeout=TIMEOUT) as response:
                # Only status and headers: do not download the response body.
                return {"status": classify(response.status),
                        "http": response.status, "final_url": current}
        except urllib.error.HTTPError as error:
            code = error.code
            location = error.headers.get("Location")
            error.close()
            if code in (301, 302, 303, 307, 308) and location:
                next_url = network_target(
                    urllib.parse.urljoin(current, location), allowed)
                if next_url is None:
                    return {"status": "inconclusive",
                            "reason": "redirect-outside-scope", "http": code}
                current = next_url
                continue
            return {"status": classify(code), "http": code, "final_url": current}
        except (OSError, ValueError, urllib.error.URLError) as error:
            return {"status": "inconclusive", "reason": type(error).__name__}
    return {"status": "inconclusive", "reason": "redirect-limit"}


def audit(root, allowed=()):
    report = inventory(root)
    allowed = set(allowed)
    cache = {}
    for link in report["links"]:
        target = network_target(link["url"], allowed)
        if target is None:
            link["result"] = {"status": "not-checked"}
        else:
            if target not in cache:
                cache[target] = probe(target, allowed)
            link["result"] = cache[target]
        if urllib.parse.urlsplit(link["url"]).fragment:
            link["fragment_verified"] = False
    report["network_hosts"] = sorted(allowed)
    report["unique_http_requests_targets"] = len(cache)
    report["summary"] = dict(sorted(collections.Counter(
        link["result"]["status"] for link in report["links"]).items()))
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=pathlib.Path, help="built book directory")
    parser.add_argument("--check-host", action="append", default=[],
                        help="explicit trusted HTTPS host (repeatable)")
    args = parser.parse_args()
    try:
        report = audit(args.root, args.check_host)
    except (ValueError, OSError) as error:
        parser.exit(1, str(error) + "\n")
    json.dump(report, sys.stdout, ensure_ascii=False, indent=2)
    print()
    print(f"[external-links] {report['html_pages']} HTML pages; "
          f"{len(report['links'])} distinct links; "
          f"{len(report['malformed'])} malformed; {report['summary']}",
          file=sys.stderr)


if __name__ == "__main__":
    main()
