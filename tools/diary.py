#!/usr/bin/env python3
"""Reads the diaries of runs: what people were offered, what they took, how long they thought about it, what killed them.

  python3 tools/diary.py <file> [<file> ...]

A file is what game/tools/try.gd writes, or any save of a world (they carry the diary as well). Nothing is sent anywhere.
"""
import collections
import json
import statistics
import sys


def find(o):
    """The diaries somewhere inside a save."""
    if isinstance(o, str) and '"diary"' in o:
        try:
            o = json.loads(o)
        except ValueError:
            return
    if isinstance(o, dict):
        if isinstance(o.get("diary"), list):
            yield o["diary"]
        for k, v in o.items():
            if k != "diary":
                yield from find(v)
    elif isinstance(o, list):
        for v in o:
            yield from find(v)


def kind(k):
    if k.startswith("core:"):
        return "potential: " + (k.split(":")[2] if k.count(":") > 1 else "mana")
    return "merger" if k.startswith("merge:") else ("own idea" if k == "idea" else "perk")


def main(files):
    days = [d for f in files for d in find(json.load(open(f, encoding="utf-8"))) if d]
    if not days:
        sys.exit("no diary in there")
    offered, taken, think, first = collections.Counter(), collections.Counter(), [], 0
    deaths, killers, played, bosses, lifts, ups, ideas = collections.Counter(), collections.Counter(), collections.Counter(), collections.defaultdict(list), [], 0, []
    for d in days:
        last = None
        for t, floor, what, *a in d:
            if last and last[1] == floor:
                played[floor] += max(t - last[0], 0)
            last = (t, floor)
            if what == "choice":
                took, asked, secs = a
                think.append(secs)
                first += bool(asked) and asked[0] == took
                offered.update({kind(k) for k in asked})
                taken[kind(took)] += 1
            elif what == "death":
                deaths[floor] += 1
                killers[(a[1] and "with " + a[1]) or a[0] or "the world"] += 1
            elif what == "boss":
                bosses[floor].append(a[1])
            elif what == "lift":
                lifts.append((floor, a[0], a[1]))
            elif what == "upgrade":
                ups += 1
            elif what == "idea":
                ideas.append(a)
    print(f"{len(days)} runs, {sum(played.values()) / 60:.0f} minutes")
    if think:
        n = len(think)
        print(f"\nChoices: {n}. Thought about for {statistics.median(think)} s in the middle, {sum(s < 3 for s in think) / n:.0%} in under 3 s. The leftmost was taken {first / n:.0%} of the time.")
        for k, m in offered.most_common():
            print(f"  {k:20} on offer {m:4}, taken {taken[k] / m:5.0%}")
    print(f"\nUpgrades bought: {ups}. Own ideas: {len(ideas)} {[' into '.join(reversed(i)) for i in ideas[:8]]}")
    print("\nfloor  minutes  deaths  per hour  bosses  seconds a boss")
    for f in sorted(set(played) | set(deaths) | set(bosses)):
        m = played[f] / 60
        b = bosses[f]
        print(f"{f:5}  {m:7.0f}  {deaths[f]:6}  {deaths[f] / m * 60 if m else 0:8.1f}  {len(b):6}  {statistics.median(b) if b else '-':>8}")
    if killers:
        print("\nKilled by: " + ", ".join(f"{k} {n}" for k, n in killers.most_common(8)))
    for f, d, doors in lifts:
        print(f"\nLift from {f} to {d['f']}: took {d['rules']} for {d['gift']}, left " + " and ".join(f"{q['f']} {q['rules']} for {q['gift']}" for q in doors if q != d))


main(sys.argv[1:])
