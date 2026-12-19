/* Copies the game next to main.js, then wraps it up.  node build.mjs darwin arm64  ->  desktop/out/ */
import { cpSync, rmSync, mkdirSync, writeFileSync, existsSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import path from 'node:path';
const here = import.meta.dirname, root = path.dirname(here), stage = path.join(here, 'stage');
rmSync(stage, { recursive: true, force: true });
mkdirSync(path.join(stage, 'game'), { recursive: true });
for (const f of ['index.html', 'js', 'assets']) cpSync(path.join(root, f), path.join(stage, 'game', f), { recursive: true });
for (const f of ['main.js', 'icon.png']) cpSync(path.join(here, f), path.join(stage, f));
writeFileSync(path.join(stage, 'package.json'), JSON.stringify({ name: 'zima93', productName: 'Nor’easter 93', version: '0.1.0', main: 'main.js' }));
const [platform, arch] = process.argv.slice(2);
if (platform !== '--stage') {
  const { packager } = await import('@electron/packager');
  const icon = path.join(here, platform === 'win32' ? 'icon.ico' : 'icon.icns');
  const out = await packager({ dir: stage, name: 'Nor’easter 93', platform, arch, out: path.join(here, 'out'), overwrite: true, electronVersion: '45.8.0', appBundleId: 'com.zima93.game', ...(existsSync(icon) ? { icon } : {}) });
  /* a Mac refuses to open a changed app without a signature; this is the free, local kind */
  if (platform === 'darwin' && process.platform === 'darwin') execFileSync('codesign', ['--force', '--deep', '-s', '-', path.join(out[0], 'Nor’easter 93.app')]);
  console.log('Ready:', out[0]);
}
