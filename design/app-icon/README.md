# App icon

Amber background (the app's brand colour) with a dark service van over a route line
(start ring to end dot, like the in-app route diagram).

Regenerate every icon (Android adaptive + monochrome + legacy, iOS, Flutter web, React PWA):

```sh
npm i --no-save @resvg/resvg-js   # needs ffmpeg on PATH (iOS icons must have no alpha channel)
node design/app-icon/generate.mjs .
```

Edit the artwork in `art.mjs`. `icon.svg` and `icon-foreground.svg` are the rendered masters.
Android adaptive icons keep the artwork inside the 66 dp safe zone of the 108 dp canvas.
