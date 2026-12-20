Use the already transcribed literal right template with A→Cc (write zero).
Interpret its first counter as the physical right stack and second counter
as the physical left stack. Run L,R=0..15 against a separate binary-tape
implementation including both popped parities and zero. Require the first
exit to encode the successor tape and newly read bit, with no short
intermediate word. Run as negative control with canonical (left, right)
entry and exit order unchanged; specifically L=1,R=0 must not match.
This is an isolated left instruction under an explicit orientation contract;
state-linkage across orientation is an additional obligation.
