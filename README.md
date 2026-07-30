# CareWell smoothie launch demo

A desktop cinematic scroll-film concept for CareWell. The page follows fruit from an orchard through mango, kiwi and blueberry chapters into a finished smoothie, with a scroll-linked blend meter and launch section.

## Run locally

```powershell
npm install
npm start
```

Open `http://127.0.0.1:3000/`.

## Vercel deployment

The repository includes `vercel.json`. Vercel runs `npm run build` and publishes `dist/`, which contains the root `index.html` and the complete `public/` asset tree.

## Project structure

- `index.html` contains the site, styles and scroll-film runtime.
- `public/frames/` contains the optimized runtime film frames.
- `public/vendor/` contains the vendored fonts and Lenis runtime.
- `assets/raw/` contains the generated source media and draft masters.
- `qa/` contains seam comparisons, review captures and the verification record.
- `scripts/` contains the local server, media processing and verification helpers.

This is the desktop concept build. A dedicated mobile optimization pass is intentionally deferred.
