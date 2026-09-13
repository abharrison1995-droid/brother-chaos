# Jabba swat — take 01 assessment

Received 10 September 2026. Source: 1280×720, 24 fps, approximately 10 seconds with audio. Preserved unchanged in `source/jabba-swat-take01.mp4`.

**Disposition: retain as a motion reference; reject for whole-creature sprite extraction.** The head/ears extend beyond the top edge and legs/feet beyond the bottom edge throughout the sampled sequence. No stable foot anchor or complete attack silhouette can be recovered from the missing pixels. Padding the returned video would add empty space, not restore anatomy.

The source contains a paw movement and long held poses. The magenta background is useful; full-body weight transfer cannot be assessed because support feet are missing. The contact sheet samples at 0.5-second intervals, left to right and then top to bottom; `framing-example.png` is a full-resolution frame around 1.5 seconds.

The source is landscape whereas the reference master is square. The video appears to have reframed the square composition to fill the landscape output; that is an inference from the framing, not a verified generator setting. Use the landscape retry reference at its small character scale and the exact first-frame composition. If an input-image crop control is presented, keep the complete image visible rather than filling the frame with the creature.

No atlas was produced or integrated from this take. No runtime or damage changes were made. The existing pilot crop is 1254 square and would also need updating for any accepted landscape video; cropping cannot repair the missing body here.

Attach the landscape retry reference and paste `RETRY_PROMPT.txt`. The regenerated reference is a candidate: inspect it for identity consistency before spending another video generation. Return the full original video including still handles; exact phase retiming can happen after a usable take arrives.
