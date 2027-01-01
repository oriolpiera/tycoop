# LA COMUNA — Isometric World Art (prototype batch)

Generated locally with the same ComfyUI pipeline as `assets/ui/` (Flux 2 Klein 4B GGUF + Qwen3-4B text encoder + Flux2 VAE, 4 Euler steps). Prompts describe a 2D isometric mobile settlement game asset in a warm painterly storybook style (sage green, terracotta, cream, gold), isolated on a flat pure magenta `#FF00FF` chroma-key background. Magenta background pixels are keyed out and the sprites are trimmed with padding before being imported by Godot.

| File | Seed | Prompt summary |
|------|------|----------------|
| `buildings/housing.png` | 9701 | Shared timber terraced houses with terracotta roofs, solar panels and flower boxes |
| `buildings/garden.png` | 9702 | Community vegetable garden with raised beds, cabbages, tomatoes, carrots, fence and watering can |
| `buildings/forestry.png` | 9703 | Community woodland with pines/birches, stacked logs and a tiny wooden toolshed |
| `buildings/quarry.png` | 9704 | Stone quarry with cut blocks, wooden crane, pickaxe and gravel piles |

The remaining buildings currently use the stylized procedural isometric fallback in `scripts/ui/settlement_world.gd` (consistent silhouette/colour roofs, scaled by level). A follow-up art pass can add `energy.png`, `workshop.png`, `storehouse.png`, `assembly_hall.png`, `learning_centre.png`, `library.png`, `greenhouse.png`, `clinic.png`, `community_centre.png`, `community_transport.png`, `automated_workshop.png`, `recycling_centre.png` and `solar_array.png` to `assets/world/buildings/`; the game loads any matching sprite automatically.

All prompts/derivations are project-original; no third-party copyrighted characters or game-specific art are referenced.
