# mod-retail-collection

Fork of [wow-mod-retail-collection](https://github.com/buildthehomelab/wow-mod-retail-collection) by buildthehomelab, which adds 1,372 later-expansion mounts (1,382 here, with Goldrinn Shrine Defender, Black Malice, Markeet of the Infinite, and the seven that retail turns you into) and 1,975 companion pets (2,034 here, with 59 older ones, 25 of them never released) as items players can learn. This fork makes each mount ride like a stock 3.3.5a mount.

<!-- screenshot: A retail mount beside a classic mount (docs/mod-retail-collection.png) -->

- Ground mounts run at +60%, +100%, or +130%, mostly by quality, with a few slow ones for fun. Flying mounts fly at +150%, +280%, or +310%, and can be summoned only where flying is allowed. The fastest ground speed is +130%.
- `data/grounded.tsv` lists retail flyers that only run here: no wings, no ghost or machine, and no flying motion of their own.
- `data/traits.tsv` gives single mounts their own ground, flight, and swim speeds, water walking, slow fall, a parachute, or passengers of their own, or make them ride only while swimming. On six of them you turn into the mount, as on retail, and three of those carry other players.
- Mounts with no summon sound in retail borrow one (`data/summon-sounds.tsv`).
- `tools/retier_sql.py` reapplies the riding rules to the SQL without rebuilding the client patch.

## Install

Clone into your AzerothCore source: `git clone https://github.com/Tofu-Worldview-AzerothCore/mod-tofu-retail-collection modules/mod-retail-collection`, re-run CMake, and rebuild.

Requires [wow-mod-retail-library](https://github.com/buildthehomelab/wow-mod-retail-library) and a client spell patch built with `tools/build_items.py`. Black Malice, Markeet of the Infinite, and the added pets wear looks that library lacks (the five pets in clothes through `looks/outfit_build.py`): `looks/` is a pack for [wow-mod-retail-creatures](https://github.com/buildthehomelab/wow-mod-retail-creatures). `looks/own_build.py --converter <that repo> --pack looks` runs its `build_patch.py`, with what a few of these models need besides, and makes the models and, with `--sql`, `mod_retail_collection_looks.sql`.

License: MIT. Maintained for [Tofu Worldview](https://github.com/Tofu-Worldview-AzerothCore).
