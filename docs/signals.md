# Item interaction steps recorded on GTA VI 1.0.2.1

Read with `TASK::GET_ITEM_INTERACTION_STATE(ped, false)` (`h,b->u64`, low 32 bits shown) and
`TASK::_GET_ITEM_INTERACTION_PROP_ENTITY(ped, i)` + `ENTITY::GET_ENTITY_MODEL`.
Recorded with larp-more-better 0.8.1 + VISE 1.0.1 and checked again on VISE 1.1.0, 2026-12-27.

VISE 1.1 returns `u64` results (the step and the model) as a boxed value whose text is
`0x0000000014E9486F`; VISE 1.0 returned a plain number. `vices_game.luau` reads both.

| Item | Steps (in order) | Drag / sip / dose step | Health per use | Prop model |
|---|---|---|---|---|
| Cigarette, on foot | 05E8DD9C or 268B2F28 → D4D97A6B → 53E02192 → DAB19AE6 (hold) → 2FEA41C9 … → F9D1E8D1 (flick away) | 2FEA41C9, 7676FC17 | −4 per drag | 0x53442208CADE38BC (lighter 0x8D0D515E6493C977) |
| Cigarette, in vehicle | DCF98940 → 4CD59202 / 63B3BFBE / 3FBC77D0 (drags), 239C3FEB, 3426D188, DAB19AE6 → F9D1E8D1 | 4CD59202, 63B3BFBE, 3FBC77D0 | −3…−4 | same |
| Cigar | 5C0FD34C → 14FA30D8 → 64243385 | 14FA30D8 | −3 | 0xC3FD797A0FA6A16C |
| Vape | AAAC0854 → C52A996F ⇄ DA31FED8 → 06B46536 → 1B4BF15C | DA31FED8 | −3 | 0x062C98419A15F437 |
| Medical vape (counted as weaker nicotine) | same steps as vape | DA31FED8 (~1.04 s per drag) | 0 | 0x6CE1C77FC589BB0A |
| Joint | 0EE3098C, 1AF21F22 → 79EEBF15 | 0EE3098C, 1AF21F22 | −1…−2 | 0x954972CC61470DE4 |
| Beer | 65D42F41 → 950ADFC2 → 65D42F41 … → 53A9649D; also AF7B8928, FD13717E, 2FA17BBC, 1B402DD7, B28E0759 | 65D42F41 | small heal | bottles 0xFB635F8B4968ED0C / 0x01E1A866BC63D7F4, 0x4024D3AD38AE6F91 / 0x1A20F2FB21FF93AF |
| Drug bag (opening) | 5B1EC812, 0A1CC3DE | — | 0 | 0xB1DBBDCB99195042, 0x610992765C5C3F44 |
| Cocaine / meth (one item) | 14E9486F | 14E9486F | −42…−47 | 0x13079B41246AD0F4 |

Notes
- Holding the drag button keeps the drag step active for several drags in a row (one drag every
  ~0.75 s for cigarettes, ~1.04 s for vapes); the step does not change between them.
- `PED::_HOW_DRUNK_IS_PED(ped, false)` returns a float that rises smoothly while alcohol is absorbed
  (about 0.18 after three beers) and falls back to 0. `PED::_GET_PED_DRUNK_LEVEL` stayed 0.
- Unknown step seen once and not yet placed: AFEE922E.
- `TASK::GET_ITEM_INTERACTION_ITEM_ID`, `_GET_ITEM_INTERACTION_ITEM_COUNT` and the inventory quantity
  natives returned nothing useful on this build.
