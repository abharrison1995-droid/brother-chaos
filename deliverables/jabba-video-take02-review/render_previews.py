"""Render inspection videos from the delivered atlases, never the source take."""
import json
import subprocess
import tempfile
from fractions import Fraction
from pathlib import Path

from PIL import Image, ImageDraw

PACKAGE = Path(__file__).resolve().parent


def render(size):
    folder = PACKAGE / str(size)
    stem = f"jabba-heavy-swat-take02-{size}"
    metadata = json.loads((folder / f"{stem}-sheet.json").read_text())
    atlas = Image.open(folder / f"{stem}-sheet.png").convert("RGBA")
    count = metadata["frame_count"]
    duration = Fraction(str(metadata["trim_duration"]))
    rate = Fraction(count, 1) / duration
    canvas_size = (900, 700) if size == 512 else (640, 360)
    floor = (canvas_size[0] // 2, 530 if size == 512 else 240)
    origin = tuple(round(floor[i] - metadata["output_ground"][i]) for i in range(2))
    pause_frames = round(float(rate) * 0.5)
    frames = []
    for index in range(count):
        x = index % metadata["columns"] * size
        y = index // metadata["columns"] * size
        cell = atlas.crop((x, y, x + size, y + size))
        canvas = Image.new("RGBA", canvas_size, (20, 18, 24, 255))
        canvas.alpha_composite(cell, origin)
        draw = ImageDraw.Draw(canvas)
        draw.line((20, floor[1], canvas_size[0] - 20, floor[1]), fill=(176, 127, 67), width=2)
        draw.text((20, 20), f"Jabba swat | {size}px cells | review candidate", fill=(230, 221, 201))
        frames.append(canvas.convert("RGB"))
    sequence = frames + [frames[-1]] * pause_frames
    output_name = "jabba-heavy-swat-take02-atlas512-darkbg-paused.mp4" if size == 512 else "jabba-heavy-swat-take02-atlas-darkbg-paused.mp4"
    output = PACKAGE / "preview" / output_name
    output.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="jabba-atlas-preview-") as temp:
        for index in range(len(sequence) * 3):
            sequence[index % len(sequence)].save(Path(temp) / f"{index:04d}.png")
        subprocess.run([
            "ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
            "-framerate", str(rate), "-i", str(Path(temp) / "%04d.png"),
            "-an", "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p",
            "-movflags", "+faststart", str(output),
        ], check=True)
    print(f"Rendered {output.name}: three {float(duration):.3f}s attacks, with pauses")


if __name__ == "__main__":
    for size in (128, 512):
        render(size)
