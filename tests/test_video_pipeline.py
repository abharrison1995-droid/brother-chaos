import json, subprocess, tempfile, unittest
import hashlib, importlib.util
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
TOOL = ROOT / "tools/sprite_animation/process_video_to_sheet.py"
loader = importlib.util.spec_from_file_location("pipeline", TOOL); pipeline = importlib.util.module_from_spec(loader); loader.loader.exec_module(pipeline)

class VideoPipelineTests(unittest.TestCase):
    def make_video(self, d):
        image=Image.new("RGB",(160,160),(255,0,255)); draw=ImageDraw.Draw(image); draw.rectangle((45,35,115,125),fill=(20,20,20)); draw.rectangle((100,65,145,90),fill=(180,50,30)); source=d/"fixture.png"; image.save(source); video=d/"fixture.mp4"
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-loop","1","-i",str(source),"-t","1.36","-vf","fps=24","-pix_fmt","yuv420p",str(video)],check=True); return video
    def make_spec(self,d,**changes):
        value={"clip_id":"fixture","animation_name":"swat","fps":24,"cell_size":32,"columns":20,"rows":2,"key_color":[255,0,255],"key_tolerance":42,"crop":[0,0,160,160],"source_ground":[80,130],"output_ground":[16,27],"trim_start":0,"trim_duration":1.36,"timing_seconds":{"startup":.55,"active":.16,"recovery":.65,"contact":.63}}; value.update(changes); path=d/"spec.json"; path.write_text(json.dumps(value)); return path
    def invoke(self,v,s,o): return subprocess.run(["python3",str(TOOL),str(v),str(s),str(o)],text=True,capture_output=True)
    def test_success_exact_duration_and_multrow(self):
        with tempfile.TemporaryDirectory() as raw:
            d=Path(raw); result=self.invoke(self.make_video(d),self.make_spec(d),d/"out"); self.assertEqual(result.returncode,0,result.stderr); meta=json.loads((d/"out/fixture-sheet.json").read_text()); self.assertEqual(meta["frame_count"],33); self.assertAlmostEqual(meta["frames"][-1]["clip_time"],32*1.36/33,delta=.01); atlas=(d/"out/fixture.tres").read_text(); self.assertIn("Rect2(0, 32, 32, 32)",atlas); self.assertIn('name": &"swat"',atlas)
    def test_rejects_short_capacity_crop_and_nonfinite(self):
        with tempfile.TemporaryDirectory() as raw:
            d=Path(raw); video=self.make_video(d); self.assertIn("trim_duration",self.invoke(video,self.make_spec(d,trim_duration=2),d/"short").stderr); self.assertIn("capacity",self.invoke(video,self.make_spec(d,columns=1,rows=1),d/"capacity").stderr); self.assertIn("outside",self.invoke(video,self.make_spec(d,crop=[0,0,999,160]),d/"crop").stderr); self.assertIn("finite",self.invoke(video,self.make_spec(d,fps="nan"),d/"nan").stderr)
    def test_missing_source_and_contact_validation(self):
        with tempfile.TemporaryDirectory() as raw:
            d=Path(raw); video=self.make_video(d); self.assertIn("does not exist",self.invoke(Path("/missing"),self.make_spec(d),d/"x").stderr); bad=self.make_spec(d); data=json.loads(bad.read_text()); data["timing_seconds"]["contact"]=.9; bad.write_text(json.dumps(data)); self.assertIn("contact must be inside",self.invoke(video,bad,d/"x").stderr)
    def test_direct_ground_transform_preserves_uniform_marker_motion(self):
        config=self.make_config(); first=Image.new("RGBA",(100,80)); first.putpixel((35,40),(200,30,20,255)); out=pipeline.transform_frame(first,config); self.assertGreater(out.getpixel((16,24))[3],0); moved=Image.new("RGBA",(100,80)); moved.putpixel((45,40),(200,30,20,255)); moved_out=pipeline.transform_frame(moved,config); self.assertGreater(moved_out.getpixel((19,24))[3],0)
    def make_config(self):
        return {"cell_size":32,"crop":[20,10,100,80],"source_ground":[55,50],"output_ground":[16,24]}
    def test_direct_key_rejects_empty_and_clipped(self):
        config={"crop":[0,0,8,8],"key_color":(255,0,255),"key_tolerance":4,"source_ground":[4,4]}
        with self.assertRaises(SystemExit): pipeline.key_frame(Image.new("RGBA",(8,8),(255,0,255,255)),config)
        clipped=Image.new("RGBA",(8,8),(255,0,255,255)); clipped.putpixel((0,4),(1,1,1,255))
        with self.assertRaises(SystemExit): pipeline.key_frame(clipped,config)
    def test_short_source_and_output_metadata_integrity(self):
        with tempfile.TemporaryDirectory() as raw:
            d=Path(raw); image=Image.new("RGB",(160,160),(255,0,255)); ImageDraw.Draw(image).rectangle((45,35,115,125),fill=(20,20,20)); source=d/"fixture.png"; image.save(source); video=d/"short.mp4"; subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-loop","1","-i",str(source),"-t","0.5","-vf","fps=24","-pix_fmt","yuv420p",str(video)],check=True); result=self.invoke(video,self.make_spec(d),d/"out"); self.assertIn("shorter",result.stderr)
