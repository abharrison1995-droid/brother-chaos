"""Render dark and light inspection videos from the final transparent idle atlases."""
import json
import subprocess
import tempfile
from fractions import Fraction
from pathlib import Path

from PIL import Image, ImageDraw

PACKAGE = Path(__file__).resolve().parent


def render(size: int, background: tuple[int, int, int, int], suffix: str) -> None:
    folder = PACKAGE / str(size)
    stem = f"jabba-walk-take01-{size}"
    metadata = json.loads((folder / f"{stem}-sheet.json").read_text())
    atlas = Image.open(folder / f"{stem}-sheet.png").convert("RGBA")
    count = metadata["frame_count"]
    duration = Fraction(str(metadata["trim_duration"]))
    rate = Fraction(count, 1) / duration
    canvas_size = (900, 700) if size == 512 else (640, 360)
    floor = (canvas_size[0] // 2, 530 if size == 512 else 240)
    origin = tuple(round(floor[i] - metadata["output_ground"][i]) for i in range(2))
    frames = []
    for index in range(count):
        x = index % metadata["columns"] * size
        y = index // metadata["columns"] * size
        cell = atlas.crop((x, y, x + size, y + size))
        canvas = Image.new("RGBA", canvas_size, background)
        canvas.alpha_composite(cell, origin)
        draw = ImageDraw.Draw(canvas)
        line = (176, 127, 67) if suffix == "dark" else (80, 72, 66)
        label = (230, 221, 201) if suffix == "dark" else (35, 31, 28)
        draw.line((20, floor[1], canvas_size[0] - 20, floor[1]), fill=line, width=2)
        draw.text((20, 20), f"Jabba walk | {size}px cells | review candidate", fill=label)
        frames.append(canvas.convert("RGB"))
    output = PACKAGE / "preview" / f"jabba-walk-take01-atlas-{size}-{suffix}.mp4"
    output.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="jabba-walk-preview-") as temp:
        for index in range(len(frames) * 3):
            frames[index % len(frames)].save(Path(temp) / f"{index:04d}.png")
        subprocess.run([
            "ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
            "-framerate", str(rate), "-i", str(Path(temp) / "%04d.png"),
            "-an", "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p",
            "-movflags", "+faststart", str(output),
        ], check=True)


if __name__ == "__main__":
    for cell_size in (128, 512):
        render(cell_size, (20, 18, 24, 255), "dark")
        render(cell_size, (232, 226, 214, 255), "light")
