"""Summarize a LoadoutAnalyzer recording.

usage: analyze_rec.py [path.jsonl]     (default: newest la_rec_*.jsonl in the mod folder)

For the report as the game shows it, use la_stats.py in the mod folder. This one digs deeper.

Prints: build snapshot, crit rate actual vs expected (overall, per weapon, per chance bucket),
damage per shot/hit, kills and ammo per kill by breed,
and buff proc counts / uptime. Everything is computed from the log; nothing is inferred.
"""
import json, math, sys
from collections import defaultdict
from pathlib import Path

MOD = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(MOD))  # python -I leaves the script's folder off the path
from la_stats import load


def pct(a, b):
    return f"{100 * a / b:.1f}%" if b else "n/a"


def crit_section(rolls):
    out = ["== CRIT RATE (actual vs the chance the engine used) =="]
    groups = defaultdict(list)
    for r in rolls:
        groups[(r.get("weapon"), r.get("atk"))].append(r)
    groups[("ALL", "all")] = rolls
    for (w, a), rs in sorted(groups.items(), key=lambda kv: -len(kv[1])):
        n = len(rs)
        c = sum(1 for r in rs if r["crit"])
        e = sum(r["chance"] for r in rs)
        var = sum(r["chance"] * (1 - r["chance"]) for r in rs)
        z = (c - e) / math.sqrt(var) if var > 0 else 0
        gar = sum(1 for r in rs if r.get("guaranteed"))
        out.append(f"{w} [{a}]: {c}/{n} = {pct(c, n)} actual vs {pct(e, n)} expected "
                   f"(z={z:+.1f}; guaranteed rolls: {gar})")
    out.append("-- by chance bucket (all weapons) --")
    buckets = defaultdict(lambda: [0, 0, 0.0])
    for r in rolls:
        b = min(int(r["chance"] * 10), 10) * 10
        buckets[b][0] += 1
        buckets[b][1] += 1 if r["crit"] else 0
        buckets[b][2] += r["chance"]
    for b in sorted(buckets):
        n, c, e = buckets[b]
        out.append(f"  chance {b:3d}-{b + 9}%: {n:4d} rolls, {pct(c, n)} actual vs {pct(e, n)} expected")
    return out


def damage_section(hits, shots):
    out = ["== DAMAGE =="]

    def avg(xs):
        return sum(x["dmg"] for x in xs) / len(xs) if xs else 0

    for atk in ("ranged", "melee"):
        hs = [h for h in hits if h.get("atk") == atk and h.get("dmg", 0) > 0]
        if not hs:
            continue
        crit = [h for h in hs if h["crit"]]
        norm = [h for h in hs if not h["crit"]]
        ws = [h for h in hs if h["ws"]]
        body = [h for h in hs if not h["ws"]]
        out.append(f"{atk}: {len(hs)} damaging hits, total {sum(h['dmg'] for h in hs):.0f}, avg {avg(hs):.1f} | "
                   f"crit {len(crit)} avg {avg(crit):.1f} | non-crit {len(norm)} avg {avg(norm):.1f} | "
                   f"weakspot {pct(len(ws), len(hs))} (avg {avg(ws):.1f}) vs body (avg {avg(body):.1f})")
    per_shot = defaultdict(float)
    for h in hits:
        if h.get("atk") == "ranged" and h.get("dmg", 0) > 0:
            per_shot[h["shot"]] += h["dmg"]
    if per_shot:
        vals = list(per_shot.values())
        out.append(f"ranged damage per shot: avg {sum(vals) / len(vals):.1f} over {len(vals)} shots that hit "
                   f"({len(shots)} shots fired -> {pct(len(per_shot), len(shots))} landed damage)")
    return out


def kill_section(hits):
    out = ["== KILLS / AMMO =="]
    by = defaultdict(lambda: [0, 0, 0])
    dmg = defaultdict(float)
    for h in hits:
        if h.get("breed"):
            dmg[h["breed"]] += h.get("dmg", 0)
        if h.get("kill") and h.get("breed"):
            b = by[h["breed"]]
            b[0] += 1
            b[1] += h.get("shots_since_kill", 0)
            b[2] += h.get("ammo_since_kill", 0)
    out.append("breed: kills | avg shots since previous kill | avg ammo since previous kill | total damage")
    out.append("(shots/ammo are counted since the previous kill of ANY breed, so they blur in mixed fights)")
    for breed, (k, s, a) in sorted(by.items(), key=lambda kv: -kv[1][0]):
        out.append(f"  {breed:34s} {k:4d} | {s / k:5.1f} | {a / k:5.1f} | {dmg[breed]:.0f}")
    return out


TRASH = {"chaos_poxwalker", "chaos_newly_infected", "chaos_lesser_mutated_poxwalker", "chaos_mutated_poxwalker",
         "cultist_melee", "renegade_melee", "cultist_assault", "renegade_assault"}
BOSSES = {"chaos_spawn", "chaos_beast_of_nurgle", "chaos_daemonhost", "chaos_plague_ogryn",
          "chaos_daemonhost_mutator", "renegade_captain", "cultist_captain", "chaos_mutator_daemonhost"}


def ammo_section(shots, hits, duration):
    out = ["== AMMO =="]
    if not shots:
        return out + ["no shots recorded"]
    total = [(s["t"], s["clip"] + s["reserve"]) for s in shots]
    gain = loss = 0
    pickups = []
    for (_, a), (t1, b) in zip(total, total[1:]):
        if b > a:
            gain += b - a
            pickups.append((round(t1), b - a))
        else:
            loss += a - b
    n = len(shots)
    out.append(f"{n} shots in {duration:.0f}s; ammo units consumed {loss} (~{loss / n:.1f}/shot, {loss / max(duration, 1):.1f}/s); "
               f"picked up {gain} in {len(pickups)} pickups; pool {total[0][1]} -> {total[-1][1]}")
    out.append(f"shots fired with an empty clip: {sum(1 for s in shots if s['clip'] == 0)}; "
               f"with zero reserve: {sum(1 for s in shots if s['reserve'] == 0)}")
    ranged = [h for h in hits if h.get("atk") == "ranged"]
    landed = {h["shot"] for h in ranged if h.get("dmg", 0) > 0}
    out.append(f"shots that dealt no damage (missed or blocked): {n - len(landed)} of {n} = {pct(n - len(landed), n)} "
               f"= ~{(n - len(landed)) * loss / n:.0f} ammo units")
    ff = {h["shot"] for h in ranged if h.get("res") == "friendly_fire"}
    out.append(f"shots that passed through a teammate: {len(ff)} (damage-free; ammo is wasted only if nothing else was hit)")
    by_breed = defaultdict(set)
    kills = defaultdict(int)
    for h in ranged:
        if h.get("breed") and h.get("dmg", 0) > 0:
            by_breed[h["breed"]].add(h["shot"])
        if h.get("kill") and h.get("breed"):
            kills[h["breed"]] += 1
    for label, names in (("trash", TRASH), ("bosses/monsters", BOSSES)):
        sh = set().union(*[by_breed[b] for b in names if b in by_breed]) if any(b in by_breed for b in names) else set()
        k = sum(kills[b] for b in names)
        out.append(f"  {label}: {len(sh)} shots ({pct(len(sh), n)} of all) -> {k} ranged kills "
                   f"= ~{len(sh) * loss / n:.0f} ammo units")
    out.append("  shots that hit / ranged kills / shots per kill, top targets:")
    for b, sh in sorted(by_breed.items(), key=lambda kv: -len(kv[1]))[:12]:
        k = kills[b]
        out.append(f"    {b:32s} {len(sh):4d} / {k:3d} / {len(sh) / k:.2f}" if k else f"    {b:32s} {len(sh):4d} /   0 / no kills")
    out.append("(a piercing shot that hits two breeds is counted for each; per-shot ammo cost is ~3 for this lasgun)")
    return out


def defense_section(summary):
    out = ["== DODGES AND BLOCKS (useful = stopped at least one attack) =="]
    if not summary or "dodges" not in summary:
        return out + ["  not in this recording"]
    if "successful_dodges" in summary:
        useful = summary["dodges_useful"]
        out.append(f"  dodges: {summary['dodges']} ({useful} useful, {summary['dodges'] - useful} wasted)")
        out.append(f"  successful dodges (on_successful_dodge, stacks Reciprocity): {summary['successful_dodges']} "
                   f"({summary['successful_dodges_other']} by slide or buff)")
        out.append(f"  shots dodged (on_ranged_dodge, doesn't stack it): {summary['shots_dodged']} "
                   f"({summary['shots_dodged_other']} by sprint or slide)")
        if summary.get("hosted") is False:
            out.append("  (live mission: counted from the server's dodge sounds, and a roll within 1s of one gets the credit)")
    else:
        out.append(f"  dodges: {summary['dodges']} (the recording wasn't hosted, so what they avoided is unknown)")
    useful = summary["blocks_useful"]
    out.append(f"  blocks: {summary['blocks']} ({useful} useful, {summary['blocks'] - useful} wasted)")
    out.append(f"  attacks blocked: {summary['attacks_blocked']} ({summary['perfect_blocks']} perfect, {summary['blocks_broken']} broken)")
    return out


def buff_section(buffs, duration):
    out = ["== BUFFS (events: add = first stack created, stack = stack added, remove = buff ended) =="]
    stats = defaultdict(lambda: {"add": 0, "stack": 0, "remove": 0})
    for b in buffs:
        stats[b["name"]][b["op"]] += 1
    out.append("(stack counts include overflow past a buff's cap, and 'add' only fires when no stack existed, "
               "so read these as how often a buff fired, not as uptime)")
    for name, s in sorted(stats.items(), key=lambda kv: -(kv[1]["add"] + kv[1]["stack"]))[:40]:
        out.append(f"  {name:70s} add {s['add']:3d}  stack {s['stack']:4d}  remove {s['remove']:3d}")
    return out


def main():
    if len(sys.argv) > 1 and sys.argv[1] in ("-h", "--help"):
        print(__doc__)
        return
    path = sys.argv[1] if len(sys.argv) > 1 else None
    if not path:
        files = sorted(MOD.glob("la_rec_*.jsonl"), key=lambda p: p.stat().st_mtime)
        if not files:
            sys.exit(f"no la_rec_*.jsonl in {MOD}. In-game: Start Recording in the Loadout Analyzer window, or run a drill")
        path = files[-1]
    ev = load(path)
    start = next((e for e in ev if e["kind"] == "start"), {})
    summary = next((e for e in ev if e["kind"] == "summary"), None)
    duration = summary["duration"] if summary else (ev[-1]["t"] if ev else 0)
    print(f"file: {path}\nclass: {start.get('class')} ({start.get('character')})  "
          f"preset slot: {start.get('preset_slot')}  mission: {start.get('mission')}  date: {start.get('date')}")
    for k in ("primary", "secondary"):
        if start.get(k):
            print(f"  {k}: {start[k]}  blessings={start.get(k + '_blessings')}  perks={start.get(k + '_perks')}")
    print(f"  talents: {start.get('talents')}")
    print(f"duration {duration:.0f}s{'' if summary else '  (NO SUMMARY: recording was not stopped cleanly)'}\n")
    if start.get("hosted") is False:
        print("live mission: hits arrive from the server after the shot, so hits can land on the wrong shot number when\n"
              "firing fast, and damage is estimated from reports and synced health. Totals are reliable, per-shot figures less so.\n")
    rolls = [e for e in ev if e["kind"] == "crit_roll"]
    hits = [e for e in ev if e["kind"] == "hit"]
    shots = [e for e in ev if e["kind"] == "shot"]
    buffs = [e for e in ev if e["kind"] == "buff"]
    for section in (crit_section(rolls) if rolls else ["no crit rolls recorded"],
                    damage_section(hits, shots), ammo_section(shots, hits, duration), kill_section(hits),
                    defense_section(summary), buff_section(buffs, duration)):
        print("\n".join(section))
        print()


main()
