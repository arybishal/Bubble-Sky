# Asset credits

Every final art, audio, and font asset used in the game must be listed here
with its source and licence before release.

| Asset | Source | Licence | Notes |
| --- | --- | --- | --- |
| assets/art/bubbles/bubble_*.png (6 plain glossy bubbles, 192px) | Original procedural art (task 2.1; R5 replaced symbol bubbles with plain glossy, no icons) | Original | Red/blue/green/yellow/purple/orange glossy spheres (world-tinted in-game) |
| assets/art/backgrounds/sky_festival.png (1080x1920) | Original procedural art, `tools/generate_art.py` (task 2.1) | Original | Sky gradient, clouds, bunting, distant balloons |
| assets/art/ui/launcher_base.png | Original procedural art, `tools/generate_art.py` (task 2.1) | Original | Cloud + coral ring nest |
| assets/art/ui/bubble_sky_theme.tres | Built by `tools/generate_theme.gd` (task 2.1) | Original | Cream panels, rounded toy buttons |
| icon.png (512px) | Original procedural art, `tools/generate_art.py` (task 2.1) | Original | Replaces task 1.1 placeholder icon.svg |
| assets/fonts/Fredoka.ttf | Google Fonts (github.com/google/fonts, ofl/fredoka) | SIL OFL 1.1, see assets/fonts/Fredoka-OFL.txt | Variable font, titles/buttons/numbers |
| assets/fonts/Nunito.ttf | Google Fonts (github.com/google/fonts, ofl/nunito) | SIL OFL 1.1, see assets/fonts/Nunito-OFL.txt | Variable font, body text |
| assets/audio/sfx/*.ogg (aim_stretch, click, drop_chime, fanfare, land, game_lose, pop, pop_2, pop_3, shoot, game_win) | Owner's realistic v2 SFX pack (generated for Bishal, 2026-12-29), renamed to docs names | Original for this project | Bow-draw aim, crisp click, light land, balloon-burst pops x3, real shot, celebration win |
| assets/audio/music/sky_festival_loop.ogg | Original procedural composition, `tools/generate_music.py` (task 2.3) | Original | 19.2s seamless loop, 8 bars 100 BPM C major, world 1 / menu; per-world tracks later |
| Special-bubble overlays (stone/ice/chain/hidden/bomb/changer/portal, ceiling bar) | Original procedural drawing in `scripts/game/game_board.gd` (task 3.2) | Original | No new art files; drawn over existing bubble textures |
| icon.png, assets/store/* (icon, adaptive layers, feature graphic) | Owner-selected logo 1 "Bubble Cluster", original generated art for Bishal (2026-12-29), resized/composed in task 5.4 | Original for this project | Final app icon/logo; feature graphic adds Fredoka text |
| assets/art/home/*.png (3D home bg/title/button skins/icons/cloud) | Original procedural art, `tools/generate_home_3d.py` + `tools/generate_home_v103.py` (Design 1; v1.0.3 home fix) | Original | Glossy chunky 3D home + popup style; Fredoka title lettering |
| assets/art/splash_logo.png | Original procedural art, tools/generate_splash.py (clean 3D title logo only) | Original | Boot splash + animated logo |
| assets/art/home/beach_bg.png, title_beach.png, icon_*_white.png | Original AI-generated beach art for Bishal (2026-12-30, Sample 4 approved), white icon silhouettes derived from project icons | Original for this project | v1.0.7 Beach home: palm/sea/sand, crab + starfish, no baked UI text |
| assets/art/ui/material/*.svg (menu, restart_alt, settings, music_note, help, exit_to_app, shopping_cart, add, star, lock, play_arrow, favorite, keyboard_arrow_down) | Google Material Symbols Rounded, filled (fonts.gstatic.com / github.com/google/material-design-icons) | Apache License 2.0 | Pause strip + direct-map icons (owner order 2026-12-30); white SVG recoloured by modulate tint, sized 192px |
| assets/art/home/sky_island_bg.png, title_sky_island.png, icon_cart_blue.png, icon_gear_grey.png, icon_help_purple.png | Original AI-generated sky-island art for Bishal (2026-12-30, Sample 1 approved), icon recolours derived from project icons | Original for this project | Sky Island home: floating island/cottage/waterfall/rainbow, 3D logo swoosh, no baked UI text |
| assets/art/home/btn_play_logo.png, btn_play_logo_pressed.png, pill_level_logo.png, icon_play_logo.png | Original procedural art, `tools/generate_play_level_logo.py` (owner order 2026-12-30) | Original | PLAY/LEVEL in logo pattern: Bubble-blue to Sky-orange, swoosh ribbons, white outline; text stays real labels |
| assets/art/home/word_play_3d.png, word_level_3d.png, word_digit_0-9.png | AI-generated original word art (logo-style reference), chroma-cut by `tools/cut_play_word_v2.py` (owner order 2026-12-30) | Original | Bare 3D PLAY/LEVEL words + digits, no button background, logo colours/swoosh |
| assets/art/map/map_bg.png, assets/art/home/level_swoosh.png | Original AI-generated map landscape for Bishal (2026-12-30, direct-map order), swoosh procedural | Original for this project | Winding purple path map background, no baked UI/text; LEVEL dynamic text swoosh |
| assets/art/ui/material/close.svg, visibility.svg, touch_app.svg, gps_fixed.svg, aim_dotted.svg | Original simple glyphs drawn for this project in Material style (v1.0.9) | Original | Settings/quit/pre-level icons: X, eye, touch, crosshair, dotted guide |
| assets/art/bubbles/bubble_*.png (glossy saturated, 256px) | Original procedural art, `tools/generate_glossy_bubbles.py` (v1.0.9) | Original | Deep saturated colours, strong highlight/shadow, same gloss all colours |
