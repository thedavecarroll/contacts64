.pragma library
// QR codes: byte mode, error correction level L, sizes 1 to 20 (up to 858 bytes).
// encode(text) returns rows of booleans, true for a dark module, or null if the text is too long.

// Per size, from the QR standard: check bytes in each block, and the number of blocks.
var CHECK = [7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28]
var BLOCKS = [1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8]

// Modules left for data and check bytes once the fixed patterns are taken out.
function capacity(v) {
    var n = (16 * v + 128) * v + 64
    if (v >= 2) {
        var a = Math.floor(v / 7) + 2
        n -= (25 * a - 10) * a - 55
        if (v >= 7) n -= 36
    }
    return Math.floor(n / 8)
}

function utf8(text) {
    var s = unescape(encodeURIComponent(String(text))), out = []
    for (var i = 0; i < s.length; i++) out.push(s.charCodeAt(i))
    return out
}

// Reed-Solomon arithmetic in GF(256).
function multiply(x, y) {
    var z = 0
    for (var i = 7; i >= 0; i--) {
        z = (z << 1) ^ ((z >>> 7) * 0x11D)
        z ^= ((y >>> i) & 1) * x
    }
    return z
}

function checkBytes(data, count) {
    var divisor = [], i, j, root = 1
    for (i = 0; i < count; i++) divisor.push(i === count - 1 ? 1 : 0)
    for (i = 0; i < count; i++) {
        for (j = 0; j < count; j++) {
            divisor[j] = multiply(divisor[j], root)
            if (j + 1 < count) divisor[j] ^= divisor[j + 1]
        }
        root = multiply(root, 2)
    }
    var rest = divisor.map(function() { return 0 })
    data.forEach(function(b) {
        var factor = b ^ rest.shift()
        rest.push(0)
        for (var k = 0; k < count; k++) rest[k] ^= multiply(divisor[k], factor)
    })
    return rest
}

// The data with its check bytes, interleaved across the blocks.
function codewords(bytes, v) {
    var blocks = BLOCKS[v - 1], check = CHECK[v - 1], total = capacity(v)
    var room = total - check * blocks
    var bits = []
    function put(value, length) { for (var i = length - 1; i >= 0; i--) bits.push((value >>> i) & 1) }
    put(4, 4)
    put(bytes.length, v < 10 ? 8 : 16)
    bytes.forEach(function(b) { put(b, 8) })
    put(0, Math.min(4, room * 8 - bits.length))
    while (bits.length % 8) bits.push(0)
    var data = [], i, j
    for (i = 0; i < bits.length; i += 8) data.push(parseInt(bits.slice(i, i + 8).join(""), 2))
    for (i = 0; data.length < room; i++) data.push(i % 2 ? 0x11 : 0xEC)

    var short = blocks - total % blocks, size = Math.floor(total / blocks) - check
    var parts = [], checks = [], at = 0
    for (i = 0; i < blocks; i++) {
        var part = data.slice(at, at + size + (i < short ? 0 : 1))
        at += part.length
        parts.push(part)
        checks.push(checkBytes(part, check))
    }
    var out = []
    for (j = 0; j <= size; j++)
        for (i = 0; i < blocks; i++) if (j < parts[i].length) out.push(parts[i][j])
    for (j = 0; j < check; j++)
        for (i = 0; i < blocks; i++) out.push(checks[i][j])
    return out
}

function encode(text) {
    var bytes = utf8(text), v = 1
    while (v <= 20 && 4 + (v < 10 ? 8 : 16) + bytes.length * 8 > (capacity(v) - CHECK[v - 1] * BLOCKS[v - 1]) * 8) v++
    if (v > 20) return null

    var size = v * 4 + 17, dark = [], fixed = [], x, y, i, j
    for (y = 0; y < size; y++) { dark.push([]); fixed.push([]); for (x = 0; x < size; x++) { dark[y].push(false); fixed[y].push(false) } }
    function set(px, py, on) { dark[py][px] = !!on; fixed[py][px] = true }

    // Timing lines, the three corner squares, the small alignment squares.
    for (i = 0; i < size; i++) { set(6, i, i % 2 === 0); set(i, 6, i % 2 === 0) }
    var corners = [[3, 3], [size - 4, 3], [3, size - 4]]
    corners.forEach(function(c) {
        for (var dy = -4; dy <= 4; dy++)
            for (var dx = -4; dx <= 4; dx++) {
                var px = c[0] + dx, py = c[1] + dy, d = Math.max(Math.abs(dx), Math.abs(dy))
                if (px >= 0 && px < size && py >= 0 && py < size) set(px, py, d !== 2 && d !== 4)
            }
    })
    var spots = []
    if (v >= 2) {
        var count = Math.floor(v / 7) + 2
        var step = v === 32 ? 26 : Math.ceil((v * 4 + 4) / (count * 2 - 2)) * 2
        spots = [6]
        for (var p = size - 7; spots.length < count; p -= step) spots.splice(1, 0, p)
    }
    for (i = 0; i < spots.length; i++)
        for (j = 0; j < spots.length; j++) {
            if ((i === 0 && j === 0) || (i === 0 && j === spots.length - 1) || (i === spots.length - 1 && j === 0)) continue
            for (var ay = -2; ay <= 2; ay++)
                for (var ax = -2; ax <= 2; ax++)
                    set(spots[i] + ax, spots[j] + ay, Math.max(Math.abs(ax), Math.abs(ay)) !== 1)
        }

    // Which level and mask: 15 bits, written twice.
    function format(mask) {
        var value = 8 | mask, r = value             // level L is 01
        for (var k = 0; k < 10; k++) r = (r << 1) ^ ((r >>> 9) * 0x537)
        var bits = ((value << 10) | r) ^ 0x5412
        function bit(n) { return (bits >>> n) & 1 }
        for (k = 0; k <= 5; k++) set(8, k, bit(k))
        set(8, 7, bit(6)); set(8, 8, bit(7)); set(7, 8, bit(8))
        for (k = 9; k < 15; k++) set(14 - k, 8, bit(k))
        for (k = 0; k < 8; k++) set(size - 1 - k, 8, bit(k))
        for (k = 8; k < 15; k++) set(8, size - 15 + k, bit(k))
        set(8, size - 8, true)
    }
    format(0)                                        // reserves the places
    if (v >= 7) {
        var r = v
        for (i = 0; i < 12; i++) r = (r << 1) ^ ((r >>> 11) * 0x1F25)
        var info = (v << 12) | r
        for (i = 0; i < 18; i++) {
            var a = size - 11 + i % 3, b = Math.floor(i / 3)
            set(a, b, (info >>> i) & 1); set(b, a, (info >>> i) & 1)
        }
    }

    // The data, in pairs of columns from the right, alternately up and down.
    var words = codewords(bytes, v), n = 0
    for (var right = size - 1; right >= 1; right -= 2) {
        if (right === 6) right = 5
        for (i = 0; i < size; i++)
            for (j = 0; j < 2; j++) {
                x = right - j
                y = ((right + 1) & 2) === 0 ? size - 1 - i : i
                if (!fixed[y][x] && n < words.length * 8) {
                    dark[y][x] = ((words[n >>> 3] >>> (7 - (n & 7))) & 1) === 1
                    n++
                }
            }
    }

    // Any of the eight masks can be read; 0 (a checkerboard) is used.
    for (y = 0; y < size; y++)
        for (x = 0; x < size; x++)
            if (!fixed[y][x] && (x + y) % 2 === 0) dark[y][x] = !dark[y][x]
    format(0)
    return dark
}
