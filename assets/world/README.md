# LA COMUNA — Isometric World Art (prototype batch)

Generated locally with the same ComfyUI pipeline as `assets/ui/` (Flux 2 Klein 4B GGUF + Qwen3-4B text encoder + Flux2 VAE, 4 Euler steps). Prompts describe a 2D isometric mobile settlement game asset in a warm painterly storybook style (sage green, terracotta, cream, gold), isolated on a flat pure magenta `#FF00FF` chroma-key background. Magenta background pixels are keyed out and the sprites are trimmed with padding before being imported by Godot.

| File | Seed | Prompt summary |
|------|------|----------------|
| `buildings/housing.png` | 9701 | Shared timber terraced houses with terracotta roofs, solar panels and flower boxes |
| `buildings/garden.png` | 9702 | Community vegetable garden with raised beds, cabbages, tomatoes, carrots, fence and watering can |
| `buildings/forestry.png` | 9703 | Community woodland with pines/birches, stacked logs and a tiny wooden toolshed |
| `buildings/quarry.png` | 9704 | Stone quarry with cut blocks, wooden crane, pickaxe and gravel piles |
| `buildings/energy.png` | 9705 | Community wind turbine beside a compact wooden shed and battery bank |
| `buildings/workshop.png` | 9706 | Shared timber craft workshop with open front, workbench, hanging tools and small chimney |
| `buildings/storehouse.png` | 9707 | Wooden community storehouse barn with crates, grain sacks and barrels |
| `buildings/assembly_hall.png` | 9708 | Round community assembly hall with timber pillars, terracotta roof, meeting circle and woven banners |
| `buildings/learning_centre.png` | 9709 | Cozy community learning centre schoolhouse with small bell tower, books and outdoor chalkboard |
| `buildings/library.png` | 9710 | Small shared library pavilion with bookshelves, reading benches and wooden archway |
| `buildings/greenhouse.png` | 9711 | Glass greenhouse with wooden frame and lush tomato and herb plants inside |
| `buildings/clinic.png` | 9712 | Small community health clinic cottage with herb garden, bench and green awning |
| `buildings/community_centre.png` | 9713 | Lively community culture centre with small stage, colorful mural wall, lanterns and instruments |
| `buildings/community_transport.png` | 9714 | Shared bicycle station and tiny electric bus stop shelter with solar roof |
| `buildings/automated_workshop.png` | 9715 | Compact semi-automated workshop with small robot arm, conveyor belt and solar roof |
| `buildings/recycling_centre.png` | 9716 | Community recycling/repair centre with sorting bins, compost heaps and repair bench |
| `buildings/solar_array.png` | 9717 | Compact community solar array with three panels and small battery shed |

Housing/garden/forestry/quarry were generated at 512×512; the remaining 13 were generated at 320×320 so the CPU-only local ComfyUI batch finished in practical time, which is still larger than their on-screen size at the default mobile zoom.

All 17 building types now have illustrated ComfyUI sprites. The stylized procedural isometric fallback in `scripts/ui/settlement_world.gd` remains as a safety net if a sprite file is missing.

All prompts/derivations are project-original; no third-party copyrighted characters or game-specific art are referenced.
