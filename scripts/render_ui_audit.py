#!/usr/bin/env python3
"""Render Vercel x Her iOS design audit PNGs using Playwright (or system Chromium fallback)."""

from __future__ import annotations

import shutil
import subprocess
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
PREVIEW_HTML = ROOT / "design-preview" / "index.html"
ARTIFACTS = ROOT / "artifacts"
TMP_DIR = ARTIFACTS / ".tmp"


def _system_chromium() -> str | None:
    for candidate in ("chromium", "chromium-browser", "google-chrome"):
        found = shutil.which(candidate)
        if found:
            return found
    return None


def _render_batch_playwright(jobs: list[tuple[str, int, int, int, Path]]) -> bool:
    try:
        from playwright.sync_api import sync_playwright  # type: ignore

        with sync_playwright() as p:
            exe = _system_chromium()
            launch_kwargs = {
                "headless": True,
                "args": ["--no-sandbox", "--disable-dev-shm-usage"],
            }
            if exe:
                launch_kwargs["executable_path"] = exe
            browser = p.chromium.launch(**launch_kwargs)
            try:
                ctx_cache: dict[tuple[int, int, int], Any] = {}
                for url, width, height, scale, out_path in jobs:
                    key = (width, height, scale)
                    if key not in ctx_cache:
                        ctx_cache[key] = browser.new_context(
                            viewport={"width": width, "height": height},
                            device_scale_factor=scale,
                        )
                    page = ctx_cache[key].new_page()
                    page.goto(url, wait_until="load")
                    page.screenshot(path=str(out_path))
                    page.close()
                for ctx in ctx_cache.values():
                    ctx.close()
            finally:
                browser.close()
        return True
    except Exception:
        return False


def _render_via_chromium_cli(url: str, width: int, height: int, scale: int, out_path: Path) -> None:
    exe = _system_chromium()
    if not exe:
        raise RuntimeError("Neither Playwright browser nor system chromium is available.")
    subprocess.run(
        [
            exe,
            "--headless",
            "--no-sandbox",
            "--disable-dev-shm-usage",
            "--disable-gpu",
            f"--window-size={width},{height}",
            f"--force-device-scale-factor={scale}",
            f"--screenshot={out_path}",
            url,
        ],
        check=True,
        capture_output=True,
    )


def render_pages(jobs: list[tuple[str, int, int, int, Path]]) -> None:
    if not _render_batch_playwright(jobs):
        for url, width, height, scale, out_path in jobs:
            _render_via_chromium_cli(url, width, height, scale, out_path)


def render_page(url: str, width: int, height: int, scale: int, out_path: Path) -> None:
    render_pages([(url, width, height, scale, out_path)])


def build_composite(
    title: str,
    subtitle: str,
    panels: list[tuple[str, str, Path]],
    out_path: Path,
    columns: int | None = None,
) -> None:
    cols = columns or len(panels)
    rows_count = max(1, (len(panels) + cols - 1) // cols)
    cards_html = ""
    for label, caption, img_path in panels:
        cards_html += f"""
        <div class="panel">
          <div class="panel-head">
            <span>{label}</span>
            <span class="muted">{caption}</span>
          </div>
          <div class="phone-frame">
            <img src="{img_path.as_uri()}" />
          </div>
        </div>
        """

    width = 433 * cols + 80
    height = 900 * rows_count + 90
    html = f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  body {{
    background: #060608;
    color: #EDEDED;
    font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "Inter", sans-serif;
    width: {width}px;
    height: {height}px;
    padding: 28px 40px;
  }}
  .header {{
    display: flex;
    justify-content: space-between;
    align-items: baseline;
    margin-bottom: 22px;
  }}
  .title {{ font-size: 18px; font-weight: 500; letter-spacing: -0.02em; }}
  .sub {{ font-size: 12px; color: #8E8E93; }}
  .row {{ display: grid; grid-template-columns: repeat({cols}, 395px); gap: 28px; justify-content: center; }}
  .panel {{ display: flex; flex-direction: column; gap: 10px; }}
  .panel-head {{
    display: flex;
    justify-content: space-between;
    font-size: 12px;
    font-weight: 500;
    padding: 0 4px;
  }}
  .muted {{ color: #8E8E93; font-weight: 400; }}
  .phone-frame {{
    width: 395px;
    height: 854px;
    border-radius: 36px;
    overflow: hidden;
    border: 1px solid rgba(255,255,255,0.12);
    background: #0A0A0C;
  }}
  img {{ display: block; width: 393px; height: 852px; }}
</style></head>
<body>
  <div class="header">
    <div class="title">{title}</div>
    <div class="sub">{subtitle}</div>
  </div>
  <div class="row">{cards_html}</div>
</body></html>"""

    comp_html = TMP_DIR / f"{out_path.stem}.html"
    comp_html.write_text(html, encoding="utf-8")
    render_page(comp_html.as_uri(), width, height, 1, out_path)


def main() -> None:
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    TMP_DIR.mkdir(parents=True, exist_ok=True)

    base_uri = PREVIEW_HTML.as_uri()
    screens = {
        "feed": TMP_DIR / "feed.png",
        "persona": TMP_DIR / "persona.png",
        "system": TMP_DIR / "system.png",
        "orbs": TMP_DIR / "orbs.png",
    }

    light_screens = {
        "feed": TMP_DIR / "light_feed.png",
        "persona": TMP_DIR / "light_persona.png",
        "system": TMP_DIR / "light_system.png",
    }
    onb_dark = {
        "onb_arrival": TMP_DIR / "onb_arrival_dark.png",
        "onb_calibration": TMP_DIR / "onb_cal_dark.png",
        "onb_intelligence": TMP_DIR / "onb_intel_dark.png",
    }
    onb_bright = {
        "onb_arrival": TMP_DIR / "onb_arrival_light.png",
        "onb_calibration": TMP_DIR / "onb_cal_light.png",
        "onb_intelligence": TMP_DIR / "onb_intel_light.png",
    }
    jobs: list[tuple[str, int, int, int, Path]] = []
    for key, path in screens.items():
        jobs.append((f"{base_uri}?screen={key}&theme=dark", 393, 852, 2, path))
    for key, path in light_screens.items():
        jobs.append((f"{base_uri}?screen={key}&theme=light", 393, 852, 2, path))
    for key, path in onb_dark.items():
        jobs.append((f"{base_uri}?screen={key}&theme=dark", 393, 852, 2, path))
    for key, path in onb_bright.items():
        jobs.append((f"{base_uri}?screen={key}&theme=light", 393, 852, 2, path))
    render_pages(jobs)

    build_composite(
        "Parasocial — First-Run Onboarding (Dark & Bright)",
        "Warm Obsidian + Warm Alabaster · Anchored Orb · Liquid Glass · 393×852",
        [
            ("Arrival (Dark)", "Orb + Tagline", onb_dark["onb_arrival"]),
            ("Calibration 1/3 (Dark)", "Voice + Live Preview", onb_dark["onb_calibration"]),
            ("Intelligence Setup (Dark)", "Apple + BYO Keys", onb_dark["onb_intelligence"]),
            ("Arrival (Bright)", "Orb + Tagline", onb_bright["onb_arrival"]),
            ("Calibration 1/3 (Bright)", "Voice + Live Preview", onb_bright["onb_calibration"]),
            ("Intelligence Setup (Bright)", "Apple + BYO Keys", onb_bright["onb_intelligence"]),
        ],
        ARTIFACTS / "ui_onboarding.png",
        columns=3,
    )

    build_composite(
        "Parasocial — Core Screens (Dark & Bright)",
        "Warm Obsidian + Warm Alabaster · Pure iOS 26 Liquid Glass · 393×852",
        [
            ("Ambient Feed (Dark)", "Orb + Delayed Check-In", screens["feed"]),
            ("Persona (Dark)", "4 Sliders + Live Preview", screens["persona"]),
            ("System (Dark)", "Speech · Provider · Memory", screens["system"]),
            ("Ambient Feed (Bright)", "Orb + Delayed Check-In", light_screens["feed"]),
            ("Persona (Bright)", "4 Sliders + Live Preview", light_screens["persona"]),
            ("System (Bright)", "Speech · Provider · Memory", light_screens["system"]),
        ],
        ARTIFACTS / "ui_overview.png",
        columns=3,
    )

    build_composite(
        "Parasocial — Core Screens (Bright)",
        "Warm Alabaster · Liquid Glass · Zero-Backend · 393×852",
        [
            ("Ambient Feed", "Orb + Delayed Check-In", light_screens["feed"]),
            ("Persona", "4 Sliders + Live Preview", light_screens["persona"]),
            ("System", "Speech · Provider · Memory", light_screens["system"]),
        ],
        ARTIFACTS / "ui_overview_bright.png",
    )
    shutil.copy2(ARTIFACTS / "ui_overview_bright.png", ARTIFACTS / "ui_light.png")

    build_composite(
        "Parasocial — Ambient Orb States",
        "Idle · Listening · Thinking",
        [
            ("Ambient Orb States", "Idle · Listening · Thinking", screens["orbs"]),
        ],
        ARTIFACTS / "ui_states.png",
    )

    print(f"Rendered: {ARTIFACTS / 'ui_overview.png'}")
    print(f"Rendered: {ARTIFACTS / 'ui_light.png'}")
    print(f"Rendered: {ARTIFACTS / 'ui_states.png'}")
    print(f"Rendered: {ARTIFACTS / 'ui_onboarding.png'}")


if __name__ == "__main__":
    main()
