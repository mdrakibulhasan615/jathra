# 3D peak models (T-041)

Made by `tool/geo/bake_peak3d.py` (raw downloads: `tool/geo/raw/peaks3d/`, git-ignored). Files per QID:
`.bin` n x n uint16 LE metres, row 0 = north; `.webp` texture; `.json` meta (Everest: also markers and route).

| QID | Peak | Box, grid, texture | Sentinel-2 L2A scene | Command (`python -I tool/geo/bake_peak3d.py ...`) |
|---|---|---|---|---|
| Q60967 | Kinabalu | 7 km, 128, 512 px TCI | S2A_50NMM_20200808_0_L2A | `Q60967 --half-km 3.5 --scene S2A_50NMM_20200808_0_L2A` |
| Q513 | Everest | 12 km, 192, 1024 px B04/B03/B02 | S2A_45RVM_20201218_1_L2A | `Q513 --half-km 6 --center 27.992 86.892 --grid 192 --tex 1024 --bands --scene S2A_45RVM_20201218_1_L2A` |

Everest scene is picked by eye: no cloud. Raw bands, because TCI clips bright snow to flat white. The box is moved
west so that Base Camp fits, and stays inside one scene tile.

**Camp and route positions are approximate** (hand-entered in `ROUTES` in the baker, south col route). The bake
checks each altitude against the DEM (within 200 m). Not for navigation.

## Licences (shown in app: Settings > Credits, and the "Terrain data" link under the model)
- Height: Copernicus DEM GLO-30, https://copernicus-dem-30m.s3.amazonaws.com/ . "Produced using Copernicus
  WorldDEM-30 (c) DLR e.V. 2010-2014 and (c) Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by
  the European Union and ESA; all rights reserved."
- Texture: "Contains modified Copernicus Sentinel data 2020." Via https://earth-search.aws.element84.com/v1 .
