#!/usr/bin/env python3
import sys, os, subprocess, tempfile, numpy as np

DIR = os.path.dirname(os.path.abspath(__file__))
TEMPLATES = [
    os.path.join(DIR, "assets", "play_button.png"),
    os.path.join(DIR, "assets", "play_button_detail.png"),
]
CONFIDENCE = 0.75


def scale_factor(pixel_w):
    try:
        import Quartz
        lw = int(Quartz.CGDisplayBounds(Quartz.CGMainDisplayID()).size.width)
        return pixel_w / lw if pixel_w > lw else 1.0
    except Exception:
        return 1.0


def main():
    if not any(os.path.exists(t) for t in TEMPLATES):
        sys.exit(1)

    with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as f:
        path = f.name
    try:
        if subprocess.run(["screencapture", "-x", path], capture_output=True).returncode != 0:
            sys.exit(1)
        import cv2
        screen = cv2.imread(path)
        if screen is None:
            sys.exit(1)

        best_score = 0
        best_loc = None
        log_path = os.path.join(DIR, "logs", "find_button_debug.log")

        for tmpl_path in TEMPLATES:
            if not os.path.exists(tmpl_path):
                continue
            tmpl = cv2.imread(tmpl_path)
            if tmpl is None:
                continue
            res = cv2.matchTemplate(screen, tmpl, cv2.TM_CCOEFF_NORMED)
            _, max_val, _, max_loc_dbg = cv2.minMaxLoc(res)
            with open(log_path, "a") as dbg:
                dbg.write(f"{os.path.basename(tmpl_path)}: confidence={max_val:.3f} @ {max_loc_dbg}\n")
            locs = np.where(res >= CONFIDENCE)
            if len(locs[0]) == 0:
                continue
            top_idx = np.argmin(locs[0])
            score = float(res[locs[0][top_idx], locs[1][top_idx]])
            if score > best_score:
                best_score = score
                h, w = tmpl.shape[:2]
                best_loc = (int(locs[1][top_idx]) + w // 2, int(locs[0][top_idx]) + h // 2)

        if best_loc is None:
            with open(log_path, "a") as dbg:
                dbg.write("→ IKKE FUNDET\n")
            sys.exit(1)

        px, py = best_loc
        s = scale_factor(screen.shape[1])
        print(f"{int(px/s)} {int(py/s)}")
    finally:
        try:
            os.unlink(path)
        except Exception:
            pass


if __name__ == "__main__":
    main()
