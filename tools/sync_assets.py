from pathlib import Path
import shutil
SRC = Path(r"D:\Galgame\星塔旅人\03_era\eraStellaSora\resources")
DST = Path(__file__).resolve().parents[1] / "assets" / "portraits"
DST.mkdir(parents=True, exist_ok=True)
for name, out in [("laru_stand.png", "laru.png"), ("laru_stand_560.png", "laru.png")]:
    p = SRC / name
    if p.exists():
        shutil.copy2(p, DST / out)
print("PORTRAITS_SYNCED", len(list(DST.glob("*"))))
