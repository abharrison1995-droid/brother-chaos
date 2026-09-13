# Video-generation master sprites

This is the canonical attachment folder for character image-to-video jobs.
Every PNG is a single static subject on a 1672×941 landscape canvas with a flat
`#FF00FF` background and generous motion padding. Attach one PNG per video and
request only one animation in each generation job.

Do not attach a runtime atlas or sprite sheet to the video generator. Reuse the
same approved master across every clip for a character. Source and generated
videos stay local and are ignored by Git; extracted PNG atlases, Godot
`SpriteFrames`, clip specifications, hashes and review notes remain tracked.

## Status

| Character | File | Status |
| --- | --- | --- |
| Jabba | `jabba-approved-master.png` | Approved production master used by the accepted Jabba workflow. Preserve it exactly for future Jabba clips. |
| Scrapper Noir | `scrapper-noir-current-placeholder-master.png` | Current identity reference only; redesign and approve before production animation. |
| Siam Bruiser | `siam-bruiser-current-placeholder-master.png` | Current identity reference only; redesign and approve before production animation. |
| Biscuit Spitter | `biscuit-spitter-current-placeholder-master.png` | Current identity reference only; redesign and approve before production animation. |
| Butters | `butters-current-placeholder-master.png` | Current runtime identity reference; not approved under the new dark-art workflow. |
| Void | `void-current-placeholder-master.png` | Current runtime identity reference; not approved under the new dark-art workflow. |
| Mama Kuo | `mama-kuo-current-master.png` | Current authoritative appearance, reformatted as a video-ready reference. |
| Cat Catcher | `cat-catcher-current-master.png` | Current authoritative appearance, reformatted as a video-ready reference. |
| Biscuit projectile | `biscuit-projectile-current-placeholder-master.png` | Current projectile reference; not a character or final dark-art redesign. |

Only Jabba currently has a newly approved production master. Filenames include
`current-placeholder` deliberately so provisional art cannot be mistaken for
final visual approval. When a replacement is approved, add a new version rather
than deleting the prior reference, update this table, and retain the source hash.

All derived masters preserve their source facing. Facing normalization belongs
to Godot integration, not camera rotation during generation.
