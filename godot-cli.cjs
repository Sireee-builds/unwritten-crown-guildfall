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
  if (result.status !== 0) {
    const error = new Error('Godot exited with ' + result.status + ' on ' + args.join(' '))
    error.status = result.status
    throw error
  }
}
function importGame() {
  // On Windows the 4.7.2 editor can exit with an access violation during
  // a cold import. Reopen to finish the cache and require a clean exit.
  for (let attempt = 1; attempt <= 3; attempt++) {
    try {
      return godot('--import')
    } catch (err) {
      if (process.platform !== 'win32' || (err.status >>> 0) !== 0xc0000005 || attempt === 3) throw err
      console.warn('Godot import exited with 0xc0000005. Retrying import (' + (attempt + 1) + '/3).')
    }
  }
}
module.exports = { godot, importGame }
