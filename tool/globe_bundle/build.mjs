import { createHash } from 'node:crypto';
import { readFile, readdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { build } from 'esbuild';

const workingDirectory = path.dirname(fileURLToPath(import.meta.url));
const globeDirectory = path.resolve(workingDirectory, '../../assets/globe/vendor');
const licensesDirectory = path.resolve(workingDirectory, '../../assets/licenses');
const bundleFile = 'globe.gl.min.js';

const buildResult = await build({
  absWorkingDir: workingDirectory,
  entryPoints: ['entry.mjs'],
  bundle: true,
  minify: true,
  format: 'iife',
  target: 'es2020',
  legalComments: 'inline',
  write: false,
  metafile: true,
  outfile: bundleFile,
});

const bundledDirectories = new Set();
for (const source of Object.keys(buildResult.metafile.inputs)) {
  const normalized = source.replaceAll(path.sep, '/');
  const marker = 'node_modules/';
  const start = normalized.lastIndexOf(marker);
  if (start < 0) continue;
  const segments = normalized.slice(start + marker.length).split('/');
  const segmentCount = segments[0].startsWith('@') ? 2 : 1;
  const directory = normalized.slice(0, start + marker.length) +
    segments.slice(0, segmentCount).join('/');
  bundledDirectories.add(directory);
}

const notices = [];
for (const directory of [...bundledDirectories].sort()) {
  const resolved = path.join(workingDirectory, directory);
  const info = JSON.parse(await readFile(path.join(resolved, 'package.json'), 'utf8'));
  const licenseFiles = (await readdir(resolved)).filter(
    (name) => /^(licen[sc]e|copying|notice)(\.|$)/i.test(name),
  ).sort();
  if (!info.license || licenseFiles.length === 0) {
    throw new Error(`Missing license metadata for ${info.name}`);
  }
  const entry = {
    name: info.name,
    version: info.version,
    license: info.license,
  };
  const text = await Promise.all(licenseFiles.map(async (name) =>
    `${name}\n${(await readFile(path.join(resolved, name), 'utf8')).trimEnd()}`,
  ));
  notices.push({ ...entry, text: text.join('\n\n') });
}

const globe = notices.find((notice) => notice.name === 'globe.gl');
const bundle = buildResult.outputFiles[0].contents;
const manifest = {
  schemaVersion: 1,
  libraries: [{
    name: 'globe.gl',
    version: globe.version,
    license: globe.license,
    file: bundleFile,
    sha256: createHash('sha256').update(bundle).digest('hex'),
  }],
};
const noticeText = notices.map(({ name, version, license, text }) =>
  `${'='.repeat(68)}\n${name}@${version} — ${license}\n\n${text}`,
).join('\n\n');

await writeFile(path.join(globeDirectory, bundleFile), bundle);
await writeFile(path.join(globeDirectory, 'manifest.json'), JSON.stringify(manifest, null, 2) + '\n');
await writeFile(path.join(licensesDirectory, 'globe-gl-dependencies.txt'),
  `Atlas JavaScript bundle licenses\n\n${noticeText}\n`);
console.log(`Bundled ${notices.length} packages, SHA-256 ${manifest.libraries[0].sha256}`);
