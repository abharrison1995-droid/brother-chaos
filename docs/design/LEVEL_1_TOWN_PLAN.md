# Level 1 — The Possessed Town

## Brief

Begin in a small town. Fight through cats possessed by the evil Cat Catcher and enter the RSPCA facility toward the end. The Cat Catcher causes the possession; the facility is a location, not the antagonist.

This implementation is an editable first playable layout. The owner retains final dialogue, specific level design and pacing. Existing Mama Kuo/Jabba dialogue remains explicitly provisional. Jabba is temporarily the interior encounter; the Cat Catcher is not implemented as a boss here.

## Playable route

| Position (world X) | Location | Purpose and implementation |
|---|---|---|
| 0–1700 | Old Town | Safe movement space, existing Mama Kuo sequence and first checkpoint. |
| 1700–2110 | Possessed side street | Introduce one Fast Cat; possession barrier opens on defeat. |
| 2110–2950 | Rooftop Lane | Existing three stepped platforms provide an optional aerial route. It is intentionally still traversable on the street. |
| 2950–3500 | High Street | Introduce Tank Cat, then open next street section. |
| 3500–4260 | Town centre | Fast + Tank mixed encounter. |
| 4260–4700 | Outer street | Ranged Cat introduction. |
| 4700–5160 | Facility approach | Fast + Ranged encounter; clear it to reach the facility. |
| 5160–5400 | RSPCA entrance | Quiet approach and existing pre-Jabba checkpoint at 5250. |
| 5400–6510 | Holding wing | Walk into a continuous cutaway interior; existing Jabba encounter. |
| 6510–6980 | Far end of facility | Barrier opens after Jabba; reach 6700 to complete the slice. |

## Implemented scope

- Normal launch opens a Host/Join LAN menu. Keyboard development controls remain; this is not a mobile export.
- Deterministic decorative town buildings, windows, rooflines, streetlights, paving, facility entrance and interior holding bays.
- Exported facility start on the scenery node; all existing gameplay placements remain editable scene nodes.
- Six encounter barriers use replicated encounter/boss state on each peer. Ordinary barriers remain open when cleared encounters persist through a wipe.
- Level borders keep players within the authored floor.
- Cosmetic possession rings/motes on ordinary enemies, hidden on existing death state and restored on reset. This does not establish whether defeated cats are killed or rescued in final fiction.
- Local location/objective text, brother health/downed status, revive progress, keyboard help and leave-level button.
- Downed and lick-revive animation selection now takes precedence over locomotion.
- Existing narrative sequences, damage, host authority, revive result and checkpoint reset policy are retained.

## Creative next pass

Replace provisional dialogue; refine street/platform composition; decide how possession ends; choose whether Jabba belongs inside the facility; establish what the ending reveals about the Cat Catcher. Suggested visual escalation: warm town windows fade into colder facility lighting while possession effects remain recognisable throughout.

Current scenery is code-native placeholder art, not a final textured environment. Existing generated background images are not required by this implementation. Touch controls, audio, save persistence, Internet matchmaking and the Cat Catcher moveset remain later milestones.

## Acceptance

1. Host and client spawn as their respective cats and can leave/re-enter a session.
2. Clear each encounter to open its corresponding gate; ordinary gates persist across wipes.
3. Both-down reset at each checkpoint restores unfinished encounters and closes their gates.
4. Enter the facility, defeat Jabba and reach the far endpoint on both peers.
5. Downed and revive sprites visibly match state, with the fixed 10% HP revive result unchanged.
6. Human playtest: check combat space around gates, sprite contrast, readable HUD and comfortable traversal for both cats.

The route is a first implementation for review, not a claim of final balance or finished art.
