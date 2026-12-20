"""Read-only policy inventory. Never log repository contents or credentials."""
import json
import os
from pathlib import Path
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
FILES = ("CLAUDE.md", "README.md", "PORTING.md", "POLICY.md")
OWNER = os.getenv("GITHUB_REPOSITORY_OWNER", "aon-co-jp")


def graphql(query, **variables):
    for attempt in range(3):
        result = subprocess.run(
            ["gh", "api", "graphql", "--input", "-"], capture_output=True,
            input=json.dumps(dict(query=query, variables=variables)).encode(),
            timeout=60)
        if not result.returncode:
            payload = json.loads(result.stdout)
            if payload.get("errors") or not payload.get("data"):
                raise SystemExit("Incomplete GraphQL response")
            return payload["data"]
        if not any(code in result.stderr for code in (b"502", b"503", b"504")):
            raise SystemExit("GitHub query failed. Check App credentials and installation access.")
        time.sleep(2 ** attempt)
    raise SystemExit("GitHub unavailable after three attempts")


def inventory():
    cursor = None
    fields = " ".join(
        f'f{i}: object(expression:"HEAD:{name}") {{ ... on Blob {{ text isTruncated }} }}'
        for i, name in enumerate(FILES))
    while True:
        page = graphql("""
          query($owner:String!, $cursor:String) {
            repositoryOwner(login:$owner) {
              repositories(first:10, after:$cursor, ownerAffiliations:[OWNER]) {
                nodes { name owner { login } isArchived isDisabled isEmpty
                  """ + fields + """
                }
                pageInfo { hasNextPage endCursor }
              }
            }
          }""", owner=OWNER, cursor=cursor)["repositoryOwner"]["repositories"]
        for repo in page["nodes"]:
            if repo["owner"]["login"].lower() != OWNER.lower():
                raise SystemExit("Unexpected repository owner")
            if repo["isArchived"] or repo["isDisabled"] or repo["isEmpty"]:
                continue
            docs = {}
            for i, name in enumerate(FILES):
                blob = repo[f"f{i}"]
                if blob is None:
                    continue
                if blob.get("isTruncated") or blob.get("text") is None:
                    docs[name] = None
                    continue
                docs[name] = blob["text"]
            yield docs
        if not page["pageInfo"]["hasNextPage"]:
            return
        cursor = page["pageInfo"]["endCursor"]


def main():
    markers = [p.read_text(encoding="utf8").strip().splitlines()[0]
               for p in sorted((ROOT / "tools/sections").glob("*.md"))]
    if len(set(markers)) < 3 or len(set(markers)) != len(markers):
        raise SystemExit("Missing or duplicate policy markers")
    remote = os.getenv("VERIFY_APP") == "true"
    sources = inventory() if remote else [
        {n: (ROOT / n).read_text(encoding="utf8") for n in FILES if (ROOT / n).is_file()}]
    count = missing = unreadable = 0
    for docs in sources:
        count += 1
        docs.setdefault("CLAUDE.md", "")
        unreadable += sum(text is None for text in docs.values())
        missing += sum(any(m not in text for m in markers)
                       for text in docs.values() if text is not None)
    if not count:
        raise SystemExit("No repositories verified")
    # Aggregate only. Installation access can include private repositories.
    message = f"Scope: {'App-visible' if remote else 'local only'}. Repositories: {count}. Documents missing policy markers: {missing}."
    message += f" Unverified (truncated or unreadable): {unreadable}."
    print(message)
    if unreadable:
        print("::warning::Incomplete coverage. Review unreadable documents separately.")
    if missing:
        print("::warning::Policy gaps require manual review")
    if os.getenv("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf8") as out:
            print(message, file=out)


if __name__ == "__main__":
    main()

