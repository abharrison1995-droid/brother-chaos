const fs = require('node:fs');
const dir = 'assets/sprite-cleanup/mama-kuo-v3/';
let html = fs.readFileSync(dir+'preview.html','utf8');
html = html.replace('Mama Kuo & the Cat Catcher · v2','Mama Kuo · v3').replace('character animation v2','Mama Kuo revision v3').replace('The guide and the Cat Catcher','Mama Kuo — revised design').replace('Mama Kuo’s familiar spirit form, and a theatrical villain with a net and possession magic. Ten clips each · 120 frames per character · originals preserved.','A younger Chinese Mama Kuo with long black hair and her familiar golden spirit form. Ten clips · 120 frames · previous versions preserved.').replace('<button id="cat_catcher" aria-pressed="false">The Cat Catcher</button>','').replace('The Cat Catcher’s moves are proposed visual actions; hit timings and encounter design are not wired into gameplay.','Her appearance is updated across all ten clips; the live game still uses its existing art.');
fs.writeFileSync(dir+'preview.html',html);
let js=fs.readFileSync(dir+'preview.js','utf8');
js=js.replace(/const definitions=.*;/,'const definitions='+JSON.stringify(JSON.parse(fs.readFileSync(dir+'clips.json','utf8')))+';');
fs.writeFileSync(dir+'preview.js',js);
