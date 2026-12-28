const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')
const { godot, importGame } = require('./godot-cli.cjs')

importGame()
const suites = fs.readdirSync(path.join(__dirname, 'qa')).filter(file => /-bots?\.gd$/.test(file))
if (!suites.length) throw new Error('No Guildfall suites found')
const fixtures = fs.mkdtempSync(path.join(os.tmpdir(), 'guildfall-tests-'))
process.env.GUILDFALL_QA_DIR = fixtures
const failed = []
for (const suite of suites) {
  console.log('\nRunning ' + suite)
  try {
    godot('--script', path.join(__dirname, 'qa', suite))
  } catch (err) {
    console.error(err.message)
    failed.push(suite)
  }
}
if (failed.length) {
  console.error('Failed suites: ' + failed.join(', ') + '\nFixtures: ' + fixtures)
  process.exitCode = 1
} else {
  console.log('All ' + suites.length + ' Guildfall suites passed.')
  fs.rmSync(fixtures, {recursive:true, force:true})
}
