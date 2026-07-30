# CareWell desktop draft verification

Verified on 2026-07-29 against the local build at `http://127.0.0.1:3000/`.

## Generation receipt

- Approved cumulative CareWell draft ceiling: 81 Higgsfield credits
- Quoted cumulative generation cost: 80.5 credits
- Latest live Higgsfield balance: 581.21 credits on the Pro plan
- The live balance increased during this run, so it does not reconcile as a simple start-to-finish billing delta.
- Current output: five 5-second, 480p/fast, 16:9 desktop clips with audio disabled
- The earlier 9:16 draft remains archived under `assets/raw/`; it is no longer used by the website.
- A 1080p master was not generated.

## Film integrity

- Continuous film frames: 301 JPEGs at 864 x 496
- Total frame payload: 8.0 MiB
- Film handoff color: `#a79295`
- Junction SSIM scores:
  - Orchard to Mango: 0.767653 — defocused-orchard texture exception; the cherry, framing and grade were confirmed continuous in the comparison image
  - Mango to Fresh orbit: 0.923700
  - Fresh orbit to Blend: 0.926800
  - Blend to CareWell: 0.965700
- Every junction has a side-by-side comparison in `qa/shots/`; no dissolve or crossfade is used.

## Runtime performance

- Desktop, 1440 x 900: 569 samples; 4.3 ms average; 8.1 ms p95; 27.3 ms max; 0 frames over 50 ms
- Reverse-scroll regression, desktop: 12 rapid bottom-to-top cycles plus two full bidirectional sweeps; no browser errors or tab crash
- Active frame requests are capped at 6 and bitmap decodes at 4; after the stress run both queues returned to 0
- The settled top state retained 32 bitmaps and 46 source images instead of decoding all 301 frames at once
- Frame URLs carry a manifest version so a stale generated film cannot remain pinned in the browser cache
- Canvas resolution is matched to the 480p draft source instead of oversampling it.
- The landing is raster-warmed behind the loader and the film-to-page handoff remains continuous.
- ImageBitmap windowing, concurrency-capped loading, nearest-frame fallback, reduced motion and the `?jump` verification contract remain implemented.

## Functional checks

- The page now uses a true edge-to-edge 16:9 desktop film without portrait side extensions.
- Five chapter labels align with Orchard, Mango, Fresh orbit, Blend and CareWell.
- Bright-scene overlays switch to CareWell ink for contrast.
- The right-side smoothie meter fills with scroll progress.
- The approved lower-page colors, typography, product cards, launch form and footer are retained.
- The email form remains local and does not transmit data.
- Desktop hero, beat, seam, finale and handoff screenshots are stored in `qa/shots/`.
- Mobile optimization is intentionally deferred to a later pass.
