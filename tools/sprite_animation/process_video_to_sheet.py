#!/usr/bin/env python3
"""Convert a timed owner video into a review-only transparent SpriteFrames atlas."""
from __future__ import annotations
import argparse, hashlib, json, math, subprocess, tempfile
from pathlib import Path
import numpy as np
from PIL import Image

def error(message: str) -> None:
    raise SystemExit("process_video_to_sheet: " + message)

def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1 << 20), b""): digest.update(block)
    return digest.hexdigest()

def finite_number(value, name: str, minimum: float = 0.0) -> float:
    try: result = float(value)
    except (TypeError, ValueError): error(f"{name} must be numeric")
    if not math.isfinite(result) or result < minimum: error(f"{name} must be finite and >= {minimum}")
    return result

def vector(spec, name: str, length: int):
    if not isinstance(spec, list) or len(spec) != length: error(f"{name} must contain {length} numbers")
    return tuple(finite_number(v, name) for v in spec)

def probe_duration(video: Path, ffprobe: str) -> float:
    try:
        result = subprocess.run([ffprobe, "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", str(video)], check=True, text=True, capture_output=True)
        return finite_number(result.stdout.strip(), "video duration")
    except (OSError, subprocess.CalledProcessError, ValueError) as exc: error(f"ffprobe could not read duration: {exc}")

def read_config(path: Path) -> dict:
    try: config = json.loads(path.read_text())
    except (OSError, json.JSONDecodeError) as exc: error(f"invalid clip spec: {exc}")
    if not isinstance(config, dict): error("clip spec root must be an object")
    config["fps"] = finite_number(config.get("fps"), "fps", 0.001)
    for field in ("cell_size", "columns", "rows"):
        value = finite_number(config.get(field), field, 1)
        if int(value) != value: error(field + " must be an integer")
        config[field] = int(value)
    if min(config["cell_size"], config["columns"], config["rows"]) <= 0: error("cell_size, columns and rows must be positive")
    config["key_color"] = vector(config.get("key_color"), "key_color", 3); config["key_tolerance"] = finite_number(config.get("key_tolerance"), "key_tolerance")
    if config["key_tolerance"] > 441 or any(channel > 255 for channel in config["key_color"]): error("key_color channels and key_tolerance out of range")
    config["crop"] = vector(config.get("crop"), "crop", 4); config["crop"] = tuple(int(v) for v in config["crop"])
    if config["crop"][2] <= 0 or config["crop"][3] <= 0: error("crop width and height must be positive")
    config["source_ground"] = vector(config.get("source_ground"), "source_ground", 2); config["output_ground"] = vector(config.get("output_ground"), "output_ground", 2)
    config["trim_start"] = finite_number(config.get("trim_start", 0), "trim_start"); config["trim_duration"] = finite_number(config.get("trim_duration"), "trim_duration", 0.001)
    config["loop"] = bool(config.get("loop", False))
    timing = config.get("timing_seconds")
    if timing is None:
        if not config["loop"]: error("non-looping clips require timing_seconds")
        config["timing_seconds"] = None
    else:
        config["timing_seconds"] = {k: finite_number(timing.get(k), k) for k in ("startup", "active", "recovery", "contact")}
        if not config["timing_seconds"]["startup"] <= config["timing_seconds"]["contact"] <= config["timing_seconds"]["startup"] + config["timing_seconds"]["active"]: error("contact must be inside startup + active")
        if abs(sum(config["timing_seconds"][k] for k in ("startup", "active", "recovery")) - config["trim_duration"]) > 0.02: error("startup + active + recovery must equal trim_duration")
    config.setdefault("clip_id", "clip"); config.setdefault("animation_name", config["clip_id"])
    for field in ("clip_id", "animation_name"):
        if not str(config[field]).replace("-", "").replace("_", "").isalnum(): error(field + " must be a safe identifier")
    if not (0 <= config["output_ground"][0] <= config["cell_size"] and 0 <= config["output_ground"][1] <= config["cell_size"]): error("output_ground must be inside cell")
    return config

def key_frame(source: Image.Image, config: dict) -> Image.Image:
    x, y, width, height = config["crop"]
    if x < 0 or y < 0 or x + width > source.width or y + height > source.height: error(f"crop outside source frame {source.size}")
    if not (x <= config["source_ground"][0] <= x + width and y <= config["source_ground"][1] <= y + height): error("source_ground must be inside crop")
    crop = source.crop((x, y, x + width, y + height)).convert("RGBA")
    data = np.array(crop, dtype=np.float32)
    key = np.asarray(config["key_color"], dtype=np.float32)
    tolerance = config["key_tolerance"]
    distance = np.linalg.norm(data[:, :, :3] - key, axis=2)
    transparent = distance <= tolerance
    if config.get("key_magenta_highlights", False):
        r, g, b = data[:, :, 0], data[:, :, 1], data[:, :, 2]
        transparent |= (r > 150) & (b > 150) & (np.abs(r - b) < 70)
    if config.get("key_ground_effects", False):
        r, g, b = data[:, :, 0], data[:, :, 1], data[:, :, 2]
        source_ground_y = config["source_ground"][1] - y
        rows = np.arange(height, dtype=np.float32)[:, None]
        ground_band = rows >= source_ground_y - 100
        transparent |= ground_band & (r > 130) & (b > 110) & (r > g * 1.2) & (b > g * 1.15)
    feather = (~transparent) & (distance < tolerance + 12)
    data[transparent, 3] = 0
    if np.any(feather):
        rgb = data[:, :, :3]
        green = rgb[:, :, 1]
        rgb[:, :, 0][feather] = green[feather] + (rgb[:, :, 0][feather] - green[feather]) * 0.25
        rgb[:, :, 2][feather] = green[feather] + (rgb[:, :, 2][feather] - green[feather]) * 0.25
        data[:, :, 3][feather] *= (distance[feather] - tolerance) / 12
    crop = Image.fromarray(np.clip(np.rint(data), 0, 255).astype(np.uint8), "RGBA").copy()
    if config.get("keep_largest_component", False):
        keep_largest_component(crop)
    box = crop.getchannel("A").getbbox()
    if box is None: error("transparent frame after keying")
    if box[0] == 0 or box[1] == 0 or box[2] == width or box[3] == height: error("alpha touches crop edge; source framing is clipped")
    if config.get("despill_magenta", False):
        despill_magenta(crop, key)
    return crop

def keep_largest_component(image: Image.Image) -> None:
    """Discard disconnected chroma-key debris while retaining the connected subject."""
    alpha = image.getchannel("A")
    width, height = alpha.size
    pixels = alpha.load()
    seen = bytearray(width * height)
    components = []
    for y in range(height):
        for x in range(width):
            index = y * width + x
            if seen[index] or pixels[x, y] == 0: continue
            seen[index] = 1; stack = [(x, y)]; points = []
            while stack:
                px, py = stack.pop(); points.append((px, py))
                for nx, ny in ((px-1,py),(px+1,py),(px,py-1),(px,py+1)):
                    if nx < 0 or ny < 0 or nx >= width or ny >= height: continue
                    ni = ny * width + nx
                    if not seen[ni] and pixels[nx, ny] > 0:
                        seen[ni] = 1; stack.append((nx, ny))
            components.append(points)
    if not components: return
    keep = max(components, key=len)
    kept = bytearray(width * height)
    for x, y in keep: kept[y * width + x] = 1
    rgba = image.load()
    for y in range(height):
        for x in range(width):
            if not kept[y * width + x]:
                r, g, b, _ = rgba[x, y]; rgba[x, y] = (r, g, b, 0)

def despill_magenta(image: Image.Image, key: tuple) -> None:
    pixels = image.load(); safe = set()
    for y in range(image.height):
        for x in range(image.width):
            r,g,b,a = pixels[x,y]
            if a >= 250 and min(r,b) - g <= 30 and min(r,b) <= 80: safe.add((x,y))
    for y in range(image.height):
        for x in range(image.width):
            r,g,b,a = pixels[x,y]
            if a == 0 or min(r,b) - g <= 30 or min(r,b) <= 80 or not safe: continue
            nearest = None
            for radius in range(1, 9):
                candidates = [(x+dx,y+dy) for dx in range(-radius,radius+1) for dy in range(-radius,radius+1) if (x+dx,y+dy) in safe]
                if candidates:
                    nearest = min(candidates, key=lambda point: (point[0]-x)**2 + (point[1]-y)**2); break
            if nearest is not None:
                sr,sg,sb,_ = pixels[nearest[0],nearest[1]]; pixels[x,y] = (sr,sg,sb,a)

def transform_frame(crop: Image.Image, config: dict) -> Image.Image:
    cell=config["cell_size"]; scale=min(cell/crop.width, cell/crop.height); resized=crop.resize((round(crop.width*scale),round(crop.height*scale)), Image.Resampling.LANCZOS); output=Image.new("RGBA",(cell,cell)); source_ground=config["source_ground"]; ground=config["output_ground"]; translated=(round(ground[0]-(source_ground[0]-config["crop"][0])*scale),round(ground[1]-(source_ground[1]-config["crop"][1])*scale)); box=crop.getchannel("A").getbbox(); mapped=(box[0]*scale+translated[0],box[1]*scale+translated[1],box[2]*scale+translated[0],box[3]*scale+translated[1])
    if box is None or mapped[0] < 0 or mapped[1] < 0 or mapped[2] > cell or mapped[3] > cell: error("transformed frame is clipped")
    output.alpha_composite(resized,translated)
    return output

def write_spriteframes(path: Path, texture_path: str, config: dict, count: int) -> None:
    cell, columns=config["cell_size"],config["columns"]; lines=[f'[gd_resource type="SpriteFrames" load_steps="{count+2}" format=3]','',f'[ext_resource type="Texture2D" path="{texture_path}" id="1"]','']
    for i in range(count): lines += [f'[sub_resource type="AtlasTexture" id="f{i}"]','atlas = ExtResource("1")',f'region = Rect2({i%columns*cell}, {i//columns*cell}, {cell}, {cell})','']
    frames=', '.join(f'{{"duration": 1.0, "texture": SubResource("f{i}")}}' for i in range(count)); loop=str(config["loop"]).lower(); lines += ['[resource]',f'animations = [{{"frames": [{frames}], "loop": {loop}, "name": &"{config["animation_name"]}", "speed": {count/config["trim_duration"]:.9f}}}]','']; path.write_text("\n".join(lines))

def process(video: Path, config: dict, output: Path, ffmpeg: str, ffprobe: str) -> dict:
    duration=probe_duration(video,ffprobe)
    if duration < config["trim_start"] + config["trim_duration"]: error(f"video duration {duration:.3f}s is shorter than requested interval")
    output.mkdir(parents=True,exist_ok=True); capacity=config["columns"]*config["rows"]
    with tempfile.TemporaryDirectory(prefix="brother-chaos-frames-") as temp:
        cmd=[ffmpeg,"-hide_banner","-loglevel","error","-ss",str(config["trim_start"]),"-t",str(config["trim_duration"]),"-i",str(video),"-vf",f"fps={config['fps']:g}","-vsync","0",str(Path(temp)/"frame-%06d.png")]
        try: subprocess.run(cmd,check=True)
        except (OSError,subprocess.CalledProcessError) as exc: error(f"ffmpeg extraction failed: {exc}")
        paths=sorted(Path(temp).glob("frame-*.png")); count=len(paths)
        if not count: error("ffmpeg produced no frames")
        if count>capacity: error(f"{count} frames exceed sheet capacity {capacity}")
        sheet=Image.new("RGBA",(config["cell_size"]*config["columns"],config["cell_size"]*config["rows"])); frames=[]
        for i,path in enumerate(paths):
            clip_time=i*config["trim_duration"]/count; frame=transform_frame(key_frame(Image.open(path).convert("RGBA"),config),config); sheet.alpha_composite(frame,(i%config["columns"]*config["cell_size"],i//config["columns"]*config["cell_size"])); frames.append({"frame":i,"timestamp":config["trim_start"]+clip_time,"clip_time":clip_time})
        stem=config["clip_id"]; png=output/f"{stem}-sheet.png"; sidecar=output/f"{stem}-sheet.json"; resource=output/f"{stem}.tres"; sheet.save(png)
        try: texture_path="res://"+png.resolve().relative_to(Path.cwd().resolve()).as_posix()
        except ValueError: texture_path=png.as_posix()
        write_spriteframes(resource,texture_path,config,count)
        contact_timestamp = None if config["timing_seconds"] is None else config["trim_start"]+config["timing_seconds"]["contact"]
        review_gates=["continuity","ground anchor","edge clipping","despill"]
        if config["loop"]: review_gates.append("loop seam")
        else: review_gates.append("contact timing")
        metadata={"status":"candidate_pending_review","clip_id":stem,"animation_name":config["animation_name"],"loop":config["loop"],"source_video":str(video),"source_sha256":sha256(video),"source_duration":duration,"trim_start":config["trim_start"],"trim_duration":config["trim_duration"],"fps":config["fps"],"cell_size":config["cell_size"],"columns":config["columns"],"rows":config["rows"],"frame_count":count,"crop":config["crop"],"source_ground":config["source_ground"],"output_ground":config["output_ground"],"key_color":config["key_color"],"key_tolerance":config["key_tolerance"],"despill_magenta":bool(config.get("despill_magenta",False)),"keep_largest_component":bool(config.get("keep_largest_component",False)),"timing_seconds":config["timing_seconds"],"contact_timestamp":contact_timestamp,"spriteframes_candidate":str(resource),"frames":frames,"review_gates":review_gates}; sidecar.write_text(json.dumps(metadata,indent=2)+"\n")
    return metadata

def main():
    parser=argparse.ArgumentParser(description=__doc__); parser.add_argument("video",type=Path); parser.add_argument("spec",type=Path); parser.add_argument("output",type=Path); parser.add_argument("--ffmpeg",default="ffmpeg"); parser.add_argument("--ffprobe",default="ffprobe"); args=parser.parse_args()
    if not args.video.is_file(): error(f"source video does not exist: {args.video}")
    print(json.dumps(process(args.video,read_config(args.spec),args.output,args.ffmpeg,args.ffprobe),indent=2))
if __name__ == "__main__": main()
