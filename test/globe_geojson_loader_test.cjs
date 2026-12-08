const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const html = fs.readFileSync('assets/globe/index.html', 'utf8');

async function verify(method, setter, asset, relativeUrl) {
  const start = html.indexOf(`${method}: async function (url) {`);
  assert.ok(start >= 0);
  const end = html.indexOf('\n      },', start);
  const source = html.slice(start, end + 8).replace(`${method}: `, '');
  const payload = JSON.parse(fs.readFileSync(asset, 'utf8'));
  let status = 0;
  let baseURI = 'file:///bundle/assets/globe/index.html';
  let invalidJson = false;
  let readFailure = false;
  let applied;
  const loader = vm.runInNewContext(`(${source})`, {
    URL,
    document: { get baseURI() { return baseURI; } },
    fetch: async () => {
      if (readFailure) throw new Error('unreadable');
      return {
        status,
        ok: status >= 200 && status < 300,
        json: async () => {
          if (invalidJson) throw new SyntaxError('invalid JSON');
          return payload;
        },
      };
    },
  });
  const receiver = { [setter]: value => { applied = value; } };
  assert.equal(await loader.call(receiver, relativeUrl), payload.features.length);
  assert.equal(applied, payload);
  // A status-0 HTTP response must never become a successful local read.
  baseURI = 'https://appassets.androidplatform.net/assets/globe/index.html';
  await assert.rejects(loader.call(receiver, relativeUrl), /http_0/);
  status = 200;
  assert.equal(await loader.call(receiver, relativeUrl), payload.features.length);
  status = 404;
  await assert.rejects(loader.call(receiver, relativeUrl), /http_404/);
  baseURI = 'file:///bundle/assets/globe/index.html';
  await assert.rejects(loader.call(receiver, relativeUrl), /http_404/);
  status = 0;
  invalidJson = true;
  await assert.rejects(loader.call(receiver, relativeUrl), /invalid JSON/);
  invalidJson = false;
  readFailure = true;
  await assert.rejects(loader.call(receiver, relativeUrl), /unreadable/);
}

(async () => {
  await verify('loadGeoJsonFromUrl', 'setGeoJson', 'assets/countries.geo.json', '../countries.geo.json');
  await verify('loadBoundaryGeoJsonFromUrl', 'setBoundaryGeoJson', 'assets/globe/world_borders.geojson', './world_borders.geojson');
  console.log('PASS: bundled GeoJSON status 0, HTTP success/failure, invalid JSON and unreadable files');
})().catch(error => { console.error(error); process.exitCode = 1; });
