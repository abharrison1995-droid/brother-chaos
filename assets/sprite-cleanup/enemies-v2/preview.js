'use strict';
const actors = ["scrapper_noir","siam_bruiser","biscuit_spitter","jabba"];
const clips = {idle:{row:0,fps:8,loop:true},walk:{row:1,fps:12,loop:true},attack:{row:2,fps:16,loop:false},hurt:{row:3,fps:18,loop:false},dead:{row:4,fps:14,loop:false}};
const $=id=>document.getElementById(id), images={};
let animation='idle',playing=true,elapsed=0,last=0,startFrame=0;
for(const name of Object.keys(clips)) $(name).onclick=()=>{animation=name;playing=true;elapsed=0;startFrame=0;$('pause').textContent='Pause';for(const k of Object.keys(clips)) $(k).setAttribute('aria-pressed',String(k===name));};
$('pause').onclick=()=>{playing=!playing;$('pause').textContent=playing?'Pause':'Play';};
$('scrub').oninput=()=>{playing=false;elapsed=0;startFrame=Number($('scrub').value);$('pause').textContent='Play';};
for(const actor of actors){const img=new Image();img.onload=()=>images[actor]=img;img.onerror=()=>$('error').textContent='Could not load '+actor+' atlas. Keep the preview beside the PNG files.';img.src=actor+'-animations.png';}
function frameAt(raw,clip,repeat){return clip.loop?Math.floor(raw)%12:Math.min(11,Math.floor(repeat?raw%20:raw));}
function draw(time){const dt=last?Math.min((time-last)/1000,.1):0;last=time;if(playing)elapsed+=dt*Number($('speed').value);const clip=clips[animation],frame=frameAt(startFrame+elapsed*clip.fps,clip,$('repeat').checked);$('scrub').value=frame;$('frame').textContent=(frame+1)+' / 12';
for(const actor of actors){for(const native of [false,true]){const canvas=$(actor+(native?'-native':'')),ctx=canvas.getContext('2d');ctx.imageSmoothingEnabled=false;ctx.fillStyle=$('backdrop').value;ctx.fillRect(0,0,canvas.width,canvas.height);if(!native){ctx.fillStyle='#4c6070';ctx.fillRect(0,298,512,1);}if(images[actor])ctx.drawImage(images[actor],frame*128,clip.row*128,128,128,native?0:64,native?0:-26,native?128:384,native?128:384);}}
requestAnimationFrame(draw);}requestAnimationFrame(draw);

