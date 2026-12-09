# art/backgrounds: room backgrounds

- Canvas: **480x270 px** (rooms that scroll may be wider; the height stays 270).
- PNG, exact pixel grid, no blurry edges or anti-aliasing against transparency.
- Naming: `bg_<chapter>_<room>.png`, for example `bg_ch1_agora.png`. Foreground overlay: `bg_ch1_agora_fg.png`.
- Potter's Eye close-ups (Stage 4): `insp_<inspection_id>.png`, 256x192, for example `insp_inspect_forged_shard.png`.
- Flashback panels (Stage 5): `fb_<flashback_id>_<panel number>.png`, 320x180, for example `fb_ch1_origin_memory_1.png`.
  A panel's `"image"` in `data/chN/flashbacks.json` can name another file.
- Mini-game pictures (Stage 5): `mg_<minigame_id>.png`, for example `mg_ch1_vase_reconstruction.png`: the whole pot on a
  transparent background, up to 280x176. The Vase Reconstruction mini-game cuts it into shards by itself.
- Title screen (Stage 6): `bg_title.png`, 480x270. Until it exists, the title screen paints its own evening view of
  Athens in code. Optional title logo: `art/ui/ui_title_logo.png` (up to 300x64) replaces the "Itaios & Melo" text.
- Chapter 1 rooms (Stage 7): `bg_ch1_house.png`, `bg_ch1_olive_lane.png`, `bg_ch1_workshop.png` (640x270, it
  scrolls), `bg_ch1_courtyard.png`, `bg_ch1_dipylon_gate.png`, `bg_ch1_pavilion.png`, `bg_ch1_pigment_alley.png`.
  Until they exist, each room shows its blockout. Props that appear, vanish or wobble (the satchel, the apron, the
  clay on the wheel, the wobbly amphora, the chicken decoy, the goat, the incense burner) are separate y-sorted
  nodes, so they will need their own sprites (CLAUDE.md §13 Q8).
- Chapter 2 rooms (Stage 8): `bg_ch2_agora_square.png` (640x270, it scrolls), `bg_ch2_mint.png`,
  `bg_ch2_stoa_poikile.png`, `bg_ch2_fountain_house.png`, `bg_ch2_bouleuterion.png`, and the close-up
  `insp_inspect_herma_base.png` (256x192: the Herma's marble base with a fresh red clay seam near the bottom middle,
  where the hidden spot is; CLAUDE.md §13 Q46). The scroll-weight on the ledge, the grate's bars, the pipes in the pit,
  the Herma, Argos and the klepsydra are separate nodes, so they will need their own sprites (§13 Q8). The Agora Pipe
  mini-game is drawn in code and needs no picture.
- Chapter 3 rooms (Stage 9): `bg_ch3_sundial_courtyard.png` (640x270, it scrolls), `bg_ch3_scroll_library.png`,
  `bg_ch3_muses_garden.png`, `bg_ch3_astronomer_study.png` (dark and shuttered; its oil lamps flicker as separate nodes),
  `bg_ch3_observatory_dome.png`, `bg_ch3_starlight_overlook.png` (twilight), and the close-up
  `insp_inspect_sundial_base.png` (256x192: the marble sundial with its bronze gnomon, one true shadow and a second one
  pointing the wrong way, and a bright reflected sunbeam landing right of the gnomon, where the hidden spot is;
  CLAUDE.md §13 Q46). The mirror and its beam on the garden arch, the glowing pool, the starlight beam, Pegasus's
  Cloud-Bridge, the star table's rings and the lamps are separate nodes, so they will need their own sprites (§13 Q8).
  The Constellation Dome mini-game is drawn in code and needs no picture.
- Chapter 4 rooms (Stage 10): `bg_ch4_cloud_gates.png` (640x270, it scrolls; Pegasus's cloud stable, the overlook and
  the golden gates), `bg_ch4_apollo_terrace.png`, `bg_ch4_sky_forge.png` (its furnace fire flickers as separate nodes),
  `bg_ch4_athena_sanctuary.png` (twilight), `bg_ch4_banquet_balcony.png` (night), and the close-up
  `insp_inspect_chaos_trinkets.png` (256x192: the view through Hephaestus's crystal forge-lens, with the Echo-Pebble on
  the left, the Sun-Spark Prism on the right and a tiny golden apple crest just above the middle, where the hidden spot
  is; CLAUDE.md §13 Q46). The tuning key on the pillar, the floating golden notes, the rose-petal mirror, the
  clockwork owl, the sacred owl, the Crest Gate's crest and bars, and Eris's purple glow are separate nodes, so they
  will need their own sprites (§13 Q8). The Olympian Crest Lock mini-game is drawn in code and needs no picture.
- Chapter 5 rooms (Stage 11): `bg_ch5_propylaea.png` (640x270, it scrolls; pre-dawn twilight at the marble gateway,
  with the stairs up and the bronze torch), `bg_ch5_erechtheion.png` (640x270, it scrolls; the Sacred Olive Tree, the
  hollow paving slab, the Porch of the Caryatids with its high cornice, and Poseidon's three rock hollows),
  `bg_ch5_parthenon_vault.png` (480x270, underground, lit by torches), `bg_ch5_panathenaea_sunrise.png` (880x270, it
  scrolls; the festival at sunrise, with the overlook on the far right), the close-up `insp_inspect_zenon_note.png`
  (256x192: Zenon's chalk slate, with the three owls, the Caryatid porch and the circled owl-latch at about x 0.54,
  y 0.42, where the hidden spot is; CLAUDE.md §13 Q46), and the last screen `bg_the_end.png` (480x270: a sunrise over
  the Acropolis; "THE END" and the two portraits are drawn over it). The torch flame, the slate note, the slab, the
  vault's lock, relics and glowing seeds, the hidden stairs and the festival crowd are separate nodes, so they will
  need their own sprites (§13 Q8). The Three Owls Harmony Lock is drawn in code and needs no picture.
- A missing file shows up in game as a labeled checkerboard placeholder. The game never crashes.
- **Stage 12:** every room painting, the title picture, the five close-ups, the three flashback panels and the five
  mini-game pictures are here, made by `tools/import_raw_art.py` from the owner's generated pack (CLAUDE.md §27). The
  room paintings are all **480x270**, so no room scrolls now (§13 Q87). Still missing: `bg_the_end.png` (THE END paints
  its own sunrise).
- Painted props (Stage 12): `prop_<room_id>_<thing>.png`, small pictures an `ArtProp` node draws over a room painting
  while a story flag holds (the satchel gone, the decoy on the workbench, the open grate, the tuning key gone, the
  vault stairs). CLAUDE.md §27 lists them.
- Mini-game pictures that the puzzles drawn in code use for their parts have fixed layouts (CLAUDE.md §20 and §27):
  `mg_ch2_agora_pipes.png` is six 32x32 tiles in a row; `mg_ch4_olympian_symbols.png` and `mg_ch5_three_owls_lock.png`
  hold 32x32 pictures with 16x16 copies below them.

See `CLAUDE.md` at the project root for the full contract.
