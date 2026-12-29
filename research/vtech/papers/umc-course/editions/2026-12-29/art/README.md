# One-Bit Loop plate

Run `npm ci` at the repository root. Then, in this directory, with Node 24 and Blender 4.3, run

```sh
geometry=$(mktemp)
node export.mjs "$geometry"
blender --background --factory-startup --python-exit-code 1 --python render.py -- "$geometry" "$PWD/loop-hero.png"
rm "$geometry"
```

[The compact assembly](../../../../../lab/booklet/compact/assembly.mjs) supplies every part and body transform at A = 0. [The interactive display](../../../../../lab/booklet/part-view.mjs) supplies the exterior meshes. The red sphere has the model radius and sits at the drop port. In this view the far arm of the orange Y receives the first exit (right), the near arm the second (left).

The plate uses studio lighting and a white ground for contact shadows. The rim and Y gain visible thickness for print. Node omits browser-only decals. These display details leave the mechanism unchanged. See [the physical trial](../../../../../lab/booklet/compact/protocol.md) for assumptions about custom parts, supports and the powered lift.
