const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const output = path.join(root, 'dist');
const publicSource = path.join(root, 'public');
const indexSource = path.join(root, 'index.html');

if (!output.startsWith(root + path.sep)) {
  throw new Error('Refusing to build outside the project root.');
}
if (!fs.existsSync(indexSource) || !fs.existsSync(publicSource)) {
  throw new Error('Required site sources are missing.');
}

fs.rmSync(output, { recursive: true, force: true });
fs.mkdirSync(output, { recursive: true });
fs.copyFileSync(indexSource, path.join(output, 'index.html'));
fs.cpSync(publicSource, path.join(output, 'public'), { recursive: true });

console.log('CareWell static site built in dist/.');

