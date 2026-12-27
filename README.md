# mod-retail-collection

Fork of [wow-mod-retail-collection](https://github.com/buildthehomelab/wow-mod-retail-collection) by buildthehomelab, which adds 1,372 later-expansion mounts and 1,975 companion pets as items players can learn. This fork makes each mount ride like a stock 3.3.5a mount.

<!-- screenshot: A retail mount beside a classic mount (docs/mod-retail-collection.png) -->

- Ground mounts need Journeyman Riding and run at +100%. Flying mounts need Artisan Riding, fly at +280%, and can be summoned only where flying is allowed.
- `data/traits.tsv` gives single mounts other speeds, swimming, water walking, slow fall, or a parachute.
- Mounts with no summon sound in retail borrow one (`data/summon-sounds.tsv`).
- `tools/retier_sql.py` reapplies the riding rules to the SQL without rebuilding the client patch.

## Install

Clone into your AzerothCore source: `git clone https://github.com/Tofu-Worldview-AzerothCore/mod-tofu-retail-collection modules/mod-retail-collection`, re-run CMake, and rebuild.

Requires [wow-mod-retail-library](https://github.com/buildthehomelab/wow-mod-retail-library) and a client spell patch built with `tools/build_items.py`.

License: MIT. Maintained for [Tofu Worldview](https://github.com/Tofu-Worldview-AzerothCore).
