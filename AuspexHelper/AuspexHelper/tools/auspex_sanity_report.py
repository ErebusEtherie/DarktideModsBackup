#!/usr/bin/env python3
"""Analyze the latest AuspexHelper sanity report and Darktide console log."""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

try:
    from PIL import Image, ImageStat  # type: ignore
except Exception:  # pragma: no cover
    Image = None
    ImageStat = None


KNOWN_LOG_PATTERNS = {
    "script_error": re.compile(r"script error", re.IGNORECASE),
    "engine_error": re.compile(r"engine error", re.IGNORECASE),
    "crash": re.compile(r"\bcrash\b|\bexception\b|\bfatal\b", re.IGNORECASE),
    "auspex_draw_error": re.compile(r"\[AuspexHelper\].*draw_error", re.IGNORECASE),
    "auspex_live_nil": re.compile(r"\[AuspexHelper\].*live_update minigame=nil", re.IGNORECASE),
    "auspex_rehook": re.compile(r"\[AuspexHelper\].*Attempting to rehook", re.IGNORECASE),
    "traceback": re.compile(r"stack traceback", re.IGNORECASE),
}
SANITY_EVENT_PATTERN = re.compile(r"\[sanity\]\[(start|result|summary)\]\s+(\{.*\})")


def default_logs_dir() -> Path:
    appdata = os.getenv("APPDATA")
    if not appdata:
        return Path("C:/Users/<user>/AppData/Roaming/Fatshark/Darktide/console_logs")
    return Path(appdata) / "Fatshark" / "Darktide" / "console_logs"


def default_report_dir(repo_root: Path) -> Path:
    return repo_root / "sanity_reports"


def find_latest_file(directory: Path, pattern: str) -> Path | None:
    files = sorted(directory.glob(pattern), key=lambda path: path.stat().st_mtime, reverse=True)
    return files[0] if files else None


def load_report(report_path: Path) -> dict:
    with report_path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


def summarize_report(report: dict) -> list[str]:
    summary = report.get("summary", {})
    lines = [
        f"report: {report.get('metadata', {}).get('json_report_path', '<unknown>')}",
        "summary: "
        f"pass={summary.get('pass', 0)} "
        f"warn={summary.get('warn', 0)} "
        f"skip={summary.get('skip', 0)} "
        f"fail={summary.get('fail', 0)}",
    ]
    failures = [
        result
        for result in report.get("results", [])
        if result.get("status") in {"fail", "warn"}
    ]
    for result in failures[:20]:
        lines.append(f"{result.get('status')}: {result.get('id')} - {result.get('message')}")
    return lines


def parse_sanity_log_events(log_path: Path) -> dict | None:
    runs: dict[str, dict] = {}
    latest_run_id: str | None = None

    with log_path.open("r", encoding="utf-8", errors="ignore") as handle:
        for raw_line in handle:
            line = raw_line.rstrip()
            match = SANITY_EVENT_PATTERN.search(line)
            if not match:
                continue

            event_kind = match.group(1)
            payload_text = match.group(2)

            try:
                payload = json.loads(payload_text)
            except json.JSONDecodeError:
                continue

            run_id = str(payload.get("run_id") or "unknown")
            run = runs.setdefault(run_id, {"results": [], "summary": None, "start": None})
            latest_run_id = run_id

            if event_kind == "start":
                run["start"] = payload
            elif event_kind == "summary":
                run["summary"] = payload
            elif event_kind == "result":
                run["results"].append(payload)

    if latest_run_id is None:
        return None

    return runs.get(latest_run_id)


def summarize_log_run(log_path: Path, run: dict) -> list[str]:
    results = run.get("results") or []
    summary = run.get("summary") or {
        status: sum(result.get("status") == status for result in results)
        for status in ("pass", "warn", "skip", "fail")
    }
    run_id = summary.get("run_id") or (run.get("start") or {}).get("run_id", "<unknown>")
    lines = [
        f"log: {log_path}",
        "sanity summary: "
        f"pass={summary.get('pass', 0)} "
        f"warn={summary.get('warn', 0)} "
        f"skip={summary.get('skip', 0)} "
        f"fail={summary.get('fail', 0)} "
        f"run_id={run_id}",
    ]
    if not run.get("summary"):
        lines.append("INCOMPLETE: no final summary was recorded; this run cannot be marked passed.")
    failures = [result for result in results if result.get("status") in {"warn", "fail"}]
    for result in failures[:20]:
        lines.append(f"{result.get('status')}: {result.get('id')} - {result.get('message')}")
    return lines


def analyze_log(log_path: Path) -> list[str]:
    findings: list[str] = [f"log: {log_path}"]
    counts = {key: 0 for key in KNOWN_LOG_PATTERNS}
    matches: list[str] = []

    with log_path.open("r", encoding="utf-8", errors="ignore") as handle:
        for line in handle:
            lowered = line.rstrip()
            if "Crashify exception enabled from backend" in lowered:
                continue  # Backend diagnostics configuration, not an actual crash.
            for key, pattern in KNOWN_LOG_PATTERNS.items():
                if pattern.search(lowered):
                    counts[key] += 1
                    if len(matches) < 20:
                        matches.append(lowered)

    findings.append(
        "log patterns: "
        + " ".join(f"{key}={value}" for key, value in counts.items())
    )
    findings.extend(matches)
    return findings


def analyze_screenshots(directory: Path) -> list[str]:
    findings = [f"screenshots: {directory}"]
    if not directory.exists():
        findings.append("screenshots: none found")
        return findings

    pngs = sorted(directory.glob("*.png"))
    if not pngs:
        findings.append("screenshots: no PNG files found")
        return findings

    if Image is None or ImageStat is None:
        findings.append("screenshots: Pillow not installed, skipping image checks")
        return findings

    for image_path in pngs[:20]:
        try:
            image = Image.open(image_path)
            stat = ImageStat.Stat(image.convert("L"))
            mean = stat.mean[0]
            variance = stat.var[0]
            if mean < 5:
                findings.append(f"screenshot warn: {image_path.name} is almost black (mean={mean:.2f})")
            elif variance < 2:
                findings.append(f"screenshot warn: {image_path.name} is nearly uniform (var={variance:.2f})")
        except Exception as exc:  # pragma: no cover
            findings.append(f"screenshot fail: {image_path.name} could not be analyzed ({exc})")

    return findings


def main() -> int:
    repo_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path, help="Specific sanity JSON report to analyze.")
    parser.add_argument("--report-dir", type=Path, default=default_report_dir(repo_root))
    parser.add_argument("--logs-dir", type=Path, default=default_logs_dir())
    parser.add_argument("--screenshots-dir", type=Path, help="Optional screenshot directory to inspect.")
    args = parser.parse_args()
    exit_code = 0

    latest_log = find_latest_file(args.logs_dir, "console-*.log")
    report_path = args.report or find_latest_file(args.report_dir, "auspex_sanity_*.json")

    if report_path is not None:
        report = load_report(report_path)
        lines = summarize_report(report)
        exit_code = 1 if report.get("summary", {}).get("fail", 0) else 0
    elif latest_log is not None:
        parsed_run = parse_sanity_log_events(latest_log)
        if parsed_run is None:
            print(
                f"No sanity JSON report found in {args.report_dir} and no structured sanity block found in {latest_log}",
                file=sys.stderr,
            )
            return 1
        lines = summarize_log_run(latest_log, parsed_run)
        summary = parsed_run.get("summary")
        exit_code = 2 if not summary else (1 if summary.get("fail", 0) else 0)
    else:
        print(
            f"No sanity JSON report found in {args.report_dir} and no console log found in {args.logs_dir}",
            file=sys.stderr,
        )
        return 1

    if latest_log is not None:
        lines.extend(analyze_log(latest_log))
    else:
        lines.append(f"log: no console log found in {args.logs_dir}")

    if args.screenshots_dir is not None:
        lines.extend(analyze_screenshots(args.screenshots_dir))

    print("\n".join(lines))
    return exit_code


if __name__ == "__main__":
    raise SystemExit(main())
