# warrior_ head (E1 v3) -- structure spec

Moving / structural parts of the head stage. Each row: the plane it occupies, its angle against the body, and what limits it.
Sources: preflight 0b (hair controller `warrior_hair_ctl`, eyebrows, beard from the mesh, R8 face targets), refs
`hair_undercut_viking` 01/02 (shaved sides above the ear, strip combed back, tail tied at the nape),
`head_anatomy_metahuman` 01 (brow dense inside, lid over the upper iris), `_modeling_knowledge_base.md` Hair three-layer.

## STRUCTURE

| Parte | Plano | Angulo | Limite |
|---|---|---|---|
| pelo_cap | the hair region of the v4 preset: skull above a shave line 30 mm over the ear top, up to 64 mm each side of the midline, inflated along the vertex normal from 1.2 mm at the edge up to 34 mm over the forehead and top and 10 mm at the back crown | 0 deg to the skull, hugging it | <= 15 mm off the skull on sides and nape; shave line 20-40 mm above the ear top; 0 % scalp visible inside the region in 6 views at 0.7 m |
| pelo_cards_guias | cards along guides rooted in the strip, hugging the cap (cap height + lift 2.0 / 4.5 / 7.0 mm), combed back from the hairline to the tie | 0 deg to the skull while it has skull under it, converging toward the midline 17 deg (converge 0.30), comb yaw 0 deg | never below the shave line, never over the forehead below the hairline; end at the tie point; three lifts so overlapping cards never share a plane |
| pelo_cola | tail: 3 locks of 7 wide cards rooted at the tie point on the crown (ear top + 50 mm), falling under gravity over the back, the body as collider | vertical +-15 deg from the tie down, fanning out 4 mm per card side | tail length 0.27 m (+-15 %), visible from behind and from 3/4 (>= 60 % of its cards unoccluded); rests on the back, never through the body |
| pelo_amarre | leather ring (18 segments, 14 mm tall) around the bundle 28 mm below the tie, axis tilted 9 deg from vertical | axis (0, 0.15, -1) | radius = bundle radius + 4 mm, clamped 10-20 mm |
| mechones_sueltos | 5 short free locks at the crown of the strip | 5-22 deg off the comb direction, asymmetric | 4.5-7.5 cm long, lift 8.5 mm over the cap; must start on the cap (no floating island) |
| cejas | the supraorbital ridge: two strips (2 rows inside, 1 sparse row below) of short cards, glued to the skin with bvh_glue proud 1.5 mm | hair grows up-and-out at the head of the brow (62 deg to the horizontal) and flattens toward the temple (-14 deg at 58 mm) | <= 2 mm from the skin surface in every vertex; <= 200 tris for both; x from 12 to 58 mm of the midline |
| barba_cards | the jaw contour, the chin and the moustache band, only where the beard mask > 0.55; cards of 12-14.5 mm growing along gravity projected on the surface | tilted 22-28 deg out of the surface | tips <= 8 mm off the skin in 95 % of the vertices; profile contour within 10 mm of the jaw's; NO offset shell |
| cara_elegida | the face of the human Joan picked from the MPFB random batch (warrior_v4_elegido.blend), untouched; v1 eyeballs transplanted onto its eye bones | eyeball scaled by the eye-bone distance ratio (clamped 0.9-1.1), facing -Y like the head | no face target added or moved; skull and scalp unchanged; upper lid hides what the front camera sees (reported, not gated) |
