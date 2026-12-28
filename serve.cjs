const fs = require('node:fs')
const path = require('node:path')
const http = require('node:http')
const zlib = require('node:zlib')
const { pipeline } = require('node:stream')

const dir = path.resolve(__dirname, 'web')
const port = Number(process.env.GUILDFALL_PORT || 8429)
const types = {
  '.ico': 'image/x-icon', '.html': 'text/html; charset=utf-8',
  '.png': 'image/png', '.pck': 'application/octet-stream',
  '.wasm': 'application/wasm', '.js': 'application/javascript'
}

const server = http.createServer((req, res) => {
  const file = req.url.split('?')[0].slice(1) || 'index.html'
  if (!/^index[.a-z0-9_-]+$/.test(file) || !['GET', 'HEAD'].includes(req.method)) {
    res.writeHead(404)
    return res.end()
  }
  const target = path.join(dir, file)
  fs.stat(target, (err, info) => {
    if (err || !info.isFile()) {
      res.writeHead(404)
      return res.end()
    }
    const ext = path.extname(file)
    const headers = {
      'Content-Type': types[ext] || 'application/octet-stream',
      'Cache-Control': 'no-store',
      'Cross-Origin-Opener-Policy': 'same-origin',
      'Cross-Origin-Embedder-Policy': 'require-corp',
      'Vary': 'Accept-Encoding'
    }
    // Graphics and music in the pack are already compressed.
    const supportsBr = (req.headers['accept-encoding'] || '').split(',').some(v => v.trim() === 'br')
    const compress = supportsBr && ['.wasm', '.js', '.html'].includes(ext)
    if (compress) headers['Content-Encoding'] = 'br'
    else headers['Content-Length'] = info.size
    res.writeHead(200, headers)
    if (req.method === 'HEAD') return res.end()
    const source = fs.createReadStream(target)
    const streams = [source]
    if (compress) streams.push(zlib.createBrotliCompress({
      params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 4 }
    }))
    pipeline(...streams, res, err => { if (err) res.destroy() })
  })
})
server.on('error', err => {
  if (err.code === 'EADDRINUSE') process.exit(0)
  throw err
})
server.listen(port, '127.0.0.1', () => console.log('Guildfall at http://127.0.0.1:' + port + '/'))
