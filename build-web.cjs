const { mkdirSync, statSync } = require('node:fs')
const path = require('node:path')
const { godot, importGame } = require('./godot-cli.cjs')
const prepareLoader = require('./web-loader.cjs')

const web = path.join(__dirname, 'web')
mkdirSync(web, { recursive: true })
importGame()
godot('--export-release', 'Web', path.join(web, 'index.html'))
for (const name of ['index.html', 'index.js', 'index.wasm', 'index.pck']) {
  if (statSync(path.join(web, name)).size === 0) throw new Error('Empty export file: ' + name)
}
prepareLoader(web)
console.log('Guildfall web export ready. Start it with node serve.cjs.')
