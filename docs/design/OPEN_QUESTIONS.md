# BROTHER CHAOS — OPEN QUESTIONS

These questions are intentionally unresolved.

Do not let implementation agents answer them silently through code.

## Movement

- How much slower can Butters be before traversal becomes annoying?
- How much stronger should Void's air control be?
- Is variable jump height needed?
- Is coyote time useful for this game?
- How much input buffering feels right on mobile?
- Should dash conserve momentum or overwrite it?

## Defence

- Shared dodge?
- Butters guard + Void deflect?
- Same defensive input but different outcome?
- Does dash eventually receive i-frames?
- Is a separate defence button viable on mobile?

## Revive

- Bleedout timer or indefinite downed state?
- Can the downed cat crawl?
- How fast?
- Is revive interrupted by any damage or only knockback?
- Does partial progress persist?
- Is there post-revive invulnerability?
- How long should licking take?

Only 10% restored HP is fixed.

## Combat

- Is boss poise/stagger required?
- Does Butters need hyper-armour or simply interruption resistance?
- How many aerial hits can Void land before anti-juggle protection?
- What degree of animation cancellation produces deliberate but responsive combat?
- Do we need any combat resource at all?

## Mobile

- Direction+Attack for Upperclaw/Slam versus dedicated buttons?
- How many buttons remain usable without occluding the screen?
- Where should revive/interact live?
- Controller support expectations?

## Networking

- What Internet session infrastructure will eventually be used?
- Relay versus direct NAT traversal?
- Is host migration required?
- How should reconnect behave?
- What simulation/reconciliation complexity becomes necessary after LAN tests?

## Art

- Exact base generation model for canonical cat references?
- Exact identity-conditioning system?
- How many reference photos per character?
- Godot rig versus external rigging tool?
- Target sprite resolution?
- How much manual cleanup is necessary?

## Level generation

- Minimum chunk vocabulary before generator work begins?
- How should traversal validation work?
- Should any runtime generation survive into the shipped game?
