const { spawnSync } = require('node:child_process')
const path = require('node:path')

const project = path.join(__dirname, 'game')
function godot(...args) {
  const binary = process.env.GODOT_BIN || 'godot'
  const result = spawnSync(binary, ['--headless', '--path', project, ...args], {
    cwd: __dirname, stdio: 'inherit', windowsHide: true
  })
  if (result.error) {
    throw new Error('Install Godot 4.7.2 and set GODOT_BIN to the executable. ' + result.error.message)
  }
  if (result.status !== 0) throw new Error('Godot failed on ' + args.join(' '))
}
function importGame() { godot('--import') }
module.exports = { godot, importGame }
