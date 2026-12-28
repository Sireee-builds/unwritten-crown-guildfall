const fs = require('node:fs')
const path = require('node:path')

// Keep Godot's own canvas, startup, feature detection, and failure handling.
// This runs after every export so a regenerated index.html gets the same loader.
const splash = `<div id="status">
  <div id="guildfall-loader">
    <img id="status-splash" width="960" height="640" fetchpriority="high" src="index.logo.png" alt="Guildfall">
    <div id="download">
      <progress id="status-progress" aria-label="Guildfall download"></progress>
      <div><span id="download-step" role="status">Preparing Guildfall…</span><span id="download-size"></span></div>
      <div id="download-hint">The title screen will open automatically.</div>
    </div>
    <div id="status-notice" role="alert"></div>
  </div>
</div>`

const styles = `<style>
  body, #status { background: #18191e; }
  #status {
    visibility: visible;
    position: fixed;
    overflow: auto;
    justify-content: flex-start;
    color: #dbc7a9;
    font: 1rem/1.4 Georgia, "Times New Roman", serif;
    text-align: center;
  }
  #guildfall-loader { margin: auto; padding: 12px 0; width: 94%; }
  #status-splash {
    position: static;
    display: block;
    width: min(36rem, 88vw, 64vh);
    height: auto;
    margin: 0 auto;
  }
  #status-progress {
    position: static;
    display: block;
    appearance: none;
    -webkit-appearance: none;
    margin: 0.85rem auto 0.75rem;
    width: min(24rem, 76vw, 54vh);
    height: 0.625rem;
    border: none;
    border-radius: 1rem;
    overflow: hidden;
    background: #24242c;
    color: #c6a369;
    accent-color: #c6a369;
  }
  #status-progress::-webkit-progress-bar { background: #24242c; }
  #status-progress::-webkit-progress-value { background: #c6a369; border-radius: 1rem; }
  #status-progress::-moz-progress-bar { background: #c6a369; border-radius: 1rem; }
  #download-size { white-space: nowrap; font-variant-numeric: tabular-nums; }
  #download-hint { margin-top: 0.2rem; font-size: 0.9rem; color: #b2aa9e; }
  #status-notice { margin: 1rem auto 0; max-width: 36rem; overflow-wrap: anywhere; }
  @media (max-height: 310px) {
    #status-splash { width: 48vh; }
    #download-hint { display: none; }
  }
</style>
<noscript><style>#status { display: none; }</style></noscript>`

// Godot reports the combined bytes for the engine and game pack. Keep the
// native progress element accessible and announce only changes of stage.
function displayDownload(current, total) {
  const step = document.getElementById('download-step')
  const size = document.getElementById('download-size')
  if (!step) return
  const finished = total > 0 && current >= total
  const label = finished ? 'Starting Guildfall…' : 'Downloading Guildfall'
  if (step.textContent !== label) step.textContent = label
  const mb = bytes => (bytes / 1000000).toFixed(1)
  size.textContent = total > 0 && !finished
    ? ' · ' + mb(current) + ' of ' + mb(total) + ' MB'
    : ''
}

module.exports = function prepareLoader(web) {
  const file = path.join(web, 'index.html')
  let html = fs.readFileSync(file, 'utf8')
  fs.copyFileSync(path.join(__dirname, 'game/art/brand/logo.png'), path.join(web, 'index.logo.png'))
  if (html.includes('id="guildfall-loader"')) return
  function replace(pattern, replacement) {
    if (!pattern.test(html)) throw new Error('Unrecognized Godot Web template at ' + pattern)
    html = html.replace(pattern, replacement)
  }
  replace(/<\/head>/, styles + '\n</head>')
  replace(/<div id="status">[\s\S]*?<div id="status-notice"><\/div>\s*<\/div>/, splash)
  replace(/function setStatusMode\(mode\) \{/, displayDownload.toString() + '\n\t$&')
  replace(/statusOverlay\.style\.visibility = 'visible';/,
    "$&\n\t\tdocument.getElementById('download').hidden = mode === 'notice';")
  replace(/'onProgress': function \(current, total\) \{/, '$&\n\t\t\t\tdisplayDownload(current, total);')
  fs.writeFileSync(file, html)
}
