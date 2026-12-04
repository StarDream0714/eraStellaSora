#!/usr/bin/env python3
"""Sync official Stella Sora UI icons & 5-star chip arts + generate crystalline UI/battle SFX."""
import math
import os
import shutil
import struct
import wave

SRC_ROOT = r"D:\Galgame\星塔旅人\10_游戏素材"
DST_ROOT = r"d:\Galgame\Github\eraStellaSora"

ICON_MAP = {
    "assets/icons/shop_item_1.png": r"图片资源\道具\item_81002.png",
    "assets/icons/shop_item_2.png": r"图片资源\道具\item_86001.png",
    "assets/icons/shop_item_3.png": r"图片资源\道具\item_32001.png",
    "assets/icons/shop_item_4.png": r"图片资源\道具\item_33902.png",
    "assets/icons/skill_0.png": r"解包\菈露\图标\15001_Normal__icon-6__0e49db3c.png",
    "assets/icons/skill_1.png": r"解包\菈露\图标\15001_Skill_Main__icon-d__0979936d.png",
    "assets/icons/skill_2.png": r"解包\菈露\图标\15001_Potential_41_A__icon-9__238c20f0.png",
    "assets/icons/skill_3.png": r"解包\菈露\图标\15001_Ultra__icon-6__e7330a68.png",
    "assets/icons/pot_core.png": r"解包\菈露\图标\15001_Potential_01_A__icon-f__0f09b9a9.png",
    "assets/icons/pot_general.png": r"解包\菈露\图标\15001_Potential_21_A__icon-3__1b5b9b25.png",
}

CHIP_MAP = {
    "assets/chips/chip_1.png": r"图片资源\秘纹\原图\5星_刀与斧的铮鸣_原图.png",
    "assets/chips/chip_2.png": r"图片资源\秘纹\原图\5星_星光的印记_原图.png",
    "assets/chips/chip_3.png": r"图片资源\秘纹\原图\5星_空与花与诗_原图.png",
    "assets/chips/chip_4.png": r"图片资源\秘纹\原图\5星_午后间隙_原图.png",
    "assets/chips/chip_5.png": r"图片资源\秘纹\原图\5星_真相☆梦工厂_原图.png",
    "assets/chips/chip_6.png": r"图片资源\秘纹\原图\5星_猫神降歌_原图.png",
    "assets/chips/chip_7.png": r"图片资源\秘纹\原图\5星_与骨共舞_原图.png",
}


def copy_icons() -> None:
    for rel_dst, rel_src in ICON_MAP.items():
        src = os.path.join(SRC_ROOT, rel_src)
        dst = os.path.join(DST_ROOT, rel_dst)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        if not os.path.exists(src):
            raise FileNotFoundError(src)
        shutil.copy2(src, dst)
    print(f"Copied {len(ICON_MAP)} official icons.")


def copy_chips() -> None:
    try:
        from PIL import Image
    except ImportError:
        Image = None

    for rel_dst, rel_src in CHIP_MAP.items():
        src = os.path.join(SRC_ROOT, rel_src)
        dst = os.path.join(DST_ROOT, rel_dst)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        if not os.path.exists(src):
            raise FileNotFoundError(src)
        if Image is not None:
            im = Image.open(src).convert("RGBA")
            im.thumbnail((420, 300), Image.Resampling.LANCZOS)
            im.save(dst, optimize=True)
        else:
            shutil.copy2(src, dst)
    print(f"Synced {len(CHIP_MAP)} official 5-star chip illustrations.")


def write_wav(path: str, samples: list[float], sr: int = 22050) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        frames = bytearray()
        for s in samples:
            v = max(-0.98, min(0.98, s))
            frames.extend(struct.pack("<h", int(v * 32767)))
        wf.writeframes(bytes(frames))


def tone_sequence(notes: list[tuple[float, float, float, float]], total_dur: float, sr: int = 22050, overtone: float = 0.25) -> list[float]:
    """notes: list of (start_s, dur_s, freq_hz, amp)."""
    n = int(total_dur * sr)
    buf = [0.0] * n
    for start, dur, freq, amp in notes:
        i0 = int(start * sr)
        length = int(dur * sr)
        for k in range(length):
            idx = i0 + k
            if idx >= n:
                break
            t = k / sr
            u = k / max(1, length)
            atk = min(1.0, t / 0.006)
            dec = math.exp(-5.0 * u)
            env = atk * dec * amp
            sig = math.sin(2.0 * math.pi * freq * t)
            sig += overtone * math.sin(2.0 * math.pi * freq * 2.0 * t) * math.exp(-8.0 * u)
            sig += (overtone * 0.4) * math.sin(2.0 * math.pi * freq * 3.0 * t) * math.exp(-10.0 * u)
            buf[idx] += sig * env
    return buf


def impact_sound(dur: float, f_start: float, f_end: float, amp: float, noise_mix: float = 0.25, sr: int = 22050) -> list[float]:
    n = int(dur * sr)
    buf = []
    phase = 0.0
    seed = 1337
    for k in range(n):
        u = k / max(1, n)
        freq = f_start * ((f_end / f_start) ** (u ** 0.6))
        phase += 2.0 * math.pi * freq / sr
        env = min(1.0, k / max(1, int(0.004 * sr))) * math.exp(-6.5 * u)
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        nz = ((seed / 0x7FFFFFFF) * 2.0 - 1.0) * math.exp(-12.0 * u)
        val = (math.sin(phase) * (1.0 - noise_mix) + nz * noise_mix) * env * amp
        buf.append(val)
    return buf


def generate_sfx() -> None:
    sfx_dir = os.path.join(DST_ROOT, "assets", "audio", "sfx")
    bank = {
        "ui_click.wav": tone_sequence([(0.0, 0.065, 1174.66, 0.28), (0.01, 0.055, 1760.0, 0.14)], 0.08, overtone=0.18),
        "ui_confirm.wav": tone_sequence([(0.0, 0.11, 880.0, 0.28), (0.065, 0.17, 1318.51, 0.30)], 0.25, overtone=0.25),
        "ui_cancel.wav": tone_sequence([(0.0, 0.09, 659.25, 0.24), (0.055, 0.12, 493.88, 0.22)], 0.19, overtone=0.15),
        "ui_open.wav": tone_sequence([(0.0, 0.09, 783.99, 0.20), (0.04, 0.10, 1046.50, 0.22), (0.08, 0.14, 1567.98, 0.20)], 0.24, overtone=0.22),
        "ui_coin.wav": tone_sequence([(0.0, 0.10, 1567.98, 0.28), (0.055, 0.22, 2093.0, 0.30)], 0.29, overtone=0.32),
        "ui_save.wav": tone_sequence([(0.0, 0.14, 523.25, 0.24), (0.07, 0.16, 659.25, 0.26), (0.14, 0.26, 1046.50, 0.28)], 0.42, overtone=0.25),
        "battle_hit.wav": impact_sound(0.18, 420.0, 75.0, 0.42, noise_mix=0.35),
        "battle_enemy_hit.wav": impact_sound(0.20, 210.0, 52.0, 0.40, noise_mix=0.30),
        "battle_cmd.wav": tone_sequence([(0.0, 0.12, 659.25, 0.28), (0.05, 0.14, 987.77, 0.28), (0.10, 0.24, 1318.51, 0.32)], 0.36, overtone=0.30),
        "battle_dodge.wav": tone_sequence([(0.0, 0.08, 987.77, 0.22), (0.04, 0.12, 1479.98, 0.24), (0.08, 0.14, 1975.53, 0.20)], 0.24, overtone=0.18),
        "battle_stagger.wav": tone_sequence([(0.0, 0.18, 587.33, 0.32), (0.02, 0.22, 880.0, 0.26), (0.06, 0.26, 1174.66, 0.28), (0.11, 0.30, 1760.0, 0.22)], 0.42, overtone=0.40),
        "battle_victory.wav": tone_sequence([(0.0, 0.14, 523.25, 0.28), (0.09, 0.14, 659.25, 0.28), (0.18, 0.16, 783.99, 0.30), (0.28, 0.36, 1046.50, 0.34)], 0.66, overtone=0.28),
        "battle_defeat.wav": tone_sequence([(0.0, 0.20, 440.0, 0.26), (0.16, 0.22, 392.0, 0.24), (0.34, 0.36, 329.63, 0.24)], 0.72, overtone=0.14),
    }
    for name, samples in bank.items():
        write_wav(os.path.join(sfx_dir, name), samples)
    print(f"Generated {len(bank)} crystalline SFX files in assets/audio/sfx/.")


if __name__ == "__main__":
    copy_icons()
    copy_chips()
    generate_sfx()
