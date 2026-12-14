"""Check every fact of the day against its sources and record the evidence.

Usage: python3 check_facts.py [path to facts.json]

Each fact in assets/data/facts.json lists its sources: a Wikipedia article
and words that must appear together in one passage of it. This fetches each
article's current text, finds the passage, and writes the passage, the
article's link and today's date back into the file. A fact whose source no
longer backs it is reported and the script exits 1: reword or drop it.
"""
import datetime, json, re, sys, time, urllib.parse, urllib.request

PATH = sys.argv[1] if len(sys.argv) > 1 else "../../assets/data/facts.json"
_cache = {}


def article(title):
    if title not in _cache:
        q = urllib.parse.urlencode({"action": "query", "prop": "extracts", "explaintext": 1,
                                    "redirects": 1, "format": "json", "titles": title})
        req = urllib.request.Request("https://en.wikipedia.org/w/api.php?" + q,
                                     headers={"User-Agent": "geo-quiz-factcheck/1.0"})
        data, err = None, None
        for attempt in range(6):
            try:
                data = json.load(urllib.request.urlopen(req, timeout=30))
                break
            except Exception as e:  # rate limits and timeouts: back off
                err = e
                time.sleep(5 * (attempt + 1))
        if data is None:
            raise SystemExit(f"could not fetch {title}: {err}")
        page = next(iter(data["query"]["pages"].values()))
        _cache[title] = (page.get("title", title), page.get("extract", "").replace("\n", " "))
        time.sleep(1)
    return _cache[title]


def sentence(text, start, end):
    """The sentence(s) around text[start:end]."""
    dot = text.rfind(". ", 0, start)
    a = 0 if dot < 0 else dot + 2
    b = text.find(". ", end)
    return text[a: len(text) if b < 0 else b + 1].strip()


def main():
    facts = json.load(open(PATH, encoding="utf-8"))
    today = datetime.date.today().isoformat()
    failed = 0
    for fact in facts:
        for src in fact["sources"]:
            title, text = article(src["article"])
            keys = src["find"]
            found = None
            for m in re.finditer(re.escape(keys[0]), text, re.I):
                window = text[max(0, m.start() - 300): m.end() + 300].lower()
                if all(k.lower() in window for k in keys):
                    found = sentence(text, m.start(), m.end())
                    break
            if found is None:
                failed += 1
                print(f"NOT BACKED: {fact['text']}\n  {title}: no passage with {keys}\n")
                continue
            src["url"] = "https://en.wikipedia.org/wiki/" + urllib.parse.quote(title.replace(" ", "_"))
            src["quote"] = found
            src["checked"] = today
    json.dump(facts, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    open(PATH, "a", encoding="utf-8").write("\n")
    print(f"{len(facts) - failed if failed else len(facts)} facts, {failed} sources not backing their fact")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
