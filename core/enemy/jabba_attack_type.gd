class_name JabbaAttackType
extends RefCounted

## Jabba the Cat's small, authored (non-combo) attack vocabulary. NONE means
## "no attack chosen"; REPOSITION is deliberately non-damaging (a turn/step,
## not an AttackData) and never touches CombatComponent.
enum Value { NONE, SWAT, SLAM, CHARGE, FOURTH, REPOSITION }
