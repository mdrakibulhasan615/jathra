# Research: liquid glass in Flutter over the map (2026-12-03)
Source: general-purpose research agent. Not device-tested. Goes into the decision ticket when the map is charted.

- WARNING: `mapbox_maps_flutter` defaults to Hybrid Composition (HC) on Android since 3.0.0-alpha.27. A Flutter BackdropFilter probably cannot see the map under HC (inference, test on S24+). Fallback modes TLHC_VD / TLHC_HC with `textureView: true`.
- `maplibre` 0.4.x draws into a Flutter `Texture` (no platform view), so BackdropFilter (blur or shader) can sample it. https://github.com/josxha/flutter-maplibre
- Liquid-Glass-Android (https://github.com/QWEA0/Liquid-Glass-Android): Kotlin View library (`LiquidGlassView` = FrameLayout), MIT, min API 24, AGSL lens path API 33+. Rounded-rect SDF refraction ring, per-channel bend (colour fringe), tilt-driven highlight, blur + saturation. Native Views only: use it for shader ideas, not as a dependency.
- Flutter path: `BackdropFilter(ImageFilter.shader(FragmentProgram…))`, Impeller only (3.50.1 uses Impeller); check `ImageFilter.isShaderFilterSupported`; sampler 0 = backdrop, floats 0-1 = size; flip y on GLES; clip with ClipRRect. Docs: https://docs.flutter.dev/ui/design/graphics/fragment-shaders
- Package `liquid_glass_renderer` 1.0.0-dev.3 (Apache-2.0, needs Flutter 3.47+): full glass needs the Flutter GPU preview flag, else `FakeGlass`; experimental; 16 shapes per layer.
- Performance: each separate glass layer copies the backdrop once. Group siblings (`BackdropGroup`/`backdropKey`). Expect 2-4 small shapes in one group to hold 120 fps on S24+ (not measured). Do not change group shapes every frame. HC also merges raster and platform threads (lower FPS).
- Recommendation: own small fragment shader (SDF edge refraction, light blur, slight RGB split, rim highlight) in `BackdropFilter` + `BackdropGroup` + ClipRRect + dark tint. No new package, no preview flag. Mapbox: try `androidHostingMode: TLHC_VD` + `textureView: true`, test on device.
- Fallback 1: frosted `ImageFilter.blur` + dark tint + hairline gradient rim. Fallback 2: 70-80% dark translucent panel + rim (no sampling).
