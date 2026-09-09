# Butters and Void cleanup — sample v1

Generated with the built-in image generation tool on 6 September 2026, using both original sprite sheets as identity references. This is an approval sample with one idle pose per cat, not an animation atlas or runtime replacement.

Original files and game references are unchanged. `original-hashes.json` records source SHA-256 checksums for verification.

The sample explores clearer facial features, more consistent outlines, simpler shading, and more readable paws while retaining orange tabby Butters and black, yellow-eyed Void. Generated proportions and pixel placement require review before production; it is not a pixel-exact remaster.

Open `comparison.html` for original first-frame crops and the new sample together. The page uses CSS to display the originals; it does not modify their images. The enlarged sample should not be treated as a verified 128×128 sprite sheet.

Next step after visual approval: prepare aligned 128×128 production poses, validate them at gameplay size, then derive consistent animation frames using the project's reference/pose/bake/cleanup pipeline. Do not independently regenerate every animation frame.

The exact generation prompt is in `PROMPT.txt`.

Validation: output is 1774×887 RGB. The generator rendered a checkerboard into the image rather than providing the requested transparent alpha. Keep this file as a visual review image only; proper transparent extraction and a consistent native pixel grid are required before any game integration. Both original SHA-256 hashes were rechecked and match.
