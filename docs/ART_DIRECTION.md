# Art Direction

## 1. Visual identity
A warm, original indie-game world. The settlement should feel lived-in, diverse and evolving.

Preferred direction:
- Stylized 2D or pixel art.
- Isometric or top-down settlement.
- Readable silhouettes.
- Warm natural palette with clear status colours.
- Small animated inhabitants and environmental details.

Final choice between pixel art and stylized illustration can be made after a small visual prototype.

## 2. Avoid
- Direct imitation of existing commercial game art.
- A purely Soviet propaganda aesthetic.
- Overly sterile utopian architecture.
- Tiny details that become unreadable on mobile.
- Using political symbols as a substitute for coherent art direction.

Historical references may appear as optional visual easter eggs, not as the entire identity.

## 3. Visual progression
Buildings should visibly change as they are upgraded:
- Basic structures.
- Improved infrastructure.
- Efficient and accessible facilities.
- Renewable and low-impact systems.
- Advanced but human-scale technology.

## 4. Characters
Inhabitants should be varied in age, appearance, clothing and roles. Avoid assigning social value based on productivity. Care, education, maintenance, culture and leisure should be visibly represented.

## 5. Animation
Prioritize lightweight loops:
- Walking.
- Working.
- Transporting goods.
- Gathering in assembly.
- Community celebrations.
- Environmental cycles.

Animation must not be required to understand system state.

## 6. Asset pipeline
Use placeholder shapes during early simulation development. Replace them only after core mechanics are validated.

Keep source assets organized and document licences and attribution. Do not use generated assets that imitate identifiable copyrighted characters or game-specific art.

**M13 art pass (ComfyUI):** original art generated locally with ComfyUI (Flux 2 Klein 4B GGUF, Qwen3 text encoder, Flux2 VAE) into `assets/ui/`: `icon.png` (512x512 app icon), `splash.png` (576x1024 boot splash), `settlement_banner.png` (1024x576 in-game banner), plus launcher derivatives (`icon_192.png`, `icon_foreground_432.png`, `icon_background_432.png`). Style: warm painterly 2D cooperative eco-village, sage green/terracotta/cream/gold palette, no text/watermarks or copyrighted characters. All prompts/derivations are project-original.

**World art prototype (incremental visual shift):** chosen direction is 2D isometric illustrated/painterly (consistent with the existing warm storybook art) rather than 3D. All 17 building types now have ComfyUI sprites in `assets/world/buildings/` (first batch housing/garden/forestry/quarry at 512×512, second batch at 320×320 for CPU practical generation); see `assets/world/README.md` for prompts/seeds. The procedural isometric fallback remains only as a safety net for missing assets.
