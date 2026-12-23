// Run INSIDE the ABS container:
//   docker cp patch-allowlist.js <container>:/tmp/ && docker exec <container> node /tmp/patch-allowlist.js
// Adds a per-user download allowlist to ShelfmarkRouter.js (usernames in
// /config/shelfmark-users.json) and a GET /me route the app uses to hide the
// Request button. Falls back to admins-only if the file is missing.
const fs = require('fs')
const p = '/app/dist-server/server/routers/ShelfmarkRouter.js'
let s = fs.readFileSync(p, 'utf8')
if (s.includes('canDownload')) { console.log('already patched'); process.exit(0) }

const helper = `
const fs = require('fs')
function canDownload(user) {
  if (!user) return false
  try {
    const list = JSON.parse(fs.readFileSync('/config/shelfmark-users.json', 'utf8'))
    return list.map((n) => String(n).toLowerCase()).includes(String(user.username).toLowerCase())
  } catch (e) {
    return !!user.isAdminOrUp
  }
}
`
const a = 'const router = express.Router()'
const b = 'if (!req.user?.isAdminOrUp) return res.sendStatus(403)'
const c = 'module.exports = router'
for (const x of [a, b, c]) if (!s.includes(x)) throw new Error('not found: ' + x)

s = s.replace(a, helper + '\n' + a)
s = s.replace(b, 'if (!canDownload(req.user)) return res.sendStatus(403)')
s = s.replace(c, "router.get('/me', (req, res) => res.json({ canDownload: canDownload(req.user) }))\n\n" + c)
fs.writeFileSync(p, s)
console.log('patched')
