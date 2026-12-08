const { chromium } = require('playwright-core');
const { mkdir } = require('node:fs/promises');
const path = require('node:path');

const framesDirectory = process.argv[2];
if (!framesDirectory) {
  console.error('Usage: node tool/onboarding/capture_atlas_preview.cjs <frames-directory>');
  process.exit(2);
}

const captureUrl = process.env.ATLAS_CAPTURE_URL ??
  'http://127.0.0.1:8765/assets/globe/index.html';
const executablePath = process.env.CHROME_BIN ?? '/usr/bin/google-chrome';

async function capture() {
  const browser = await chromium.launch({
    executablePath,
    headless: true,
    args: ['--no-sandbox', '--enable-unsafe-swiftshader', '--use-angle=swiftshader'],
  });
  try {
    const page = await browser.newPage({
      viewport: { width: 512, height: 512 },
      deviceScaleFactor: 1,
    });
    await page.goto(captureUrl);
    await page.waitForFunction(() => window.MM && typeof Globe === 'function');
    await page.evaluate(async () => {
      MM.setMotionPreferences({ reduceMotion: true, autoRotate: false });
      await MM.loadGeoJsonFromUrl('../countries.geo.json');
      await MM.loadBoundaryGeoJsonFromUrl('./world_borders.geojson');
    });
    await page.addStyleTag({
      content: '#stats-bar,#country-card{display:none!important}',
    });

    for (const theme of ['day', 'night']) {
      await page.evaluate((theme) => {
        MM.setTheme(theme);
        MM._globe.controls().autoRotate = false;
        MM._globe.pointOfView({ lat: 23, lng: 25, altitude: 2.1 }, 0);
      }, theme);
      await page.waitForTimeout(1500);
      const directory = path.join(framesDirectory, theme);
      await mkdir(directory, { recursive: true });

      // The loop covers one full turn without repeating its first frame.
      for (let frame = 0; frame < 240; frame += 1) {
        await page.evaluate((lng) => {
          const globe = MM._globe;
          globe.pointOfView({ lat: 23, lng, altitude: 2.1 }, 0);
          globe.renderer().render(globe.scene(), globe.camera());
        }, 25 + frame * 1.5);
        const name = String(frame).padStart(4, '0') + '.png';
        await page.screenshot({ path: path.join(directory, name) });
      }
      console.log(`Captured 240 ${theme} frames.`);
    }
  } finally {
    await browser.close();
  }
}

capture().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
