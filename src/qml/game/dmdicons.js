.pragma library

var size = 7

var rows = {
    "matches": [
        ".....##",
        "....###",
        "....##.",
        "...#...",
        "..#....",
        ".#.....",
        "#......"
    ],
    "key": [
        ".......",
        ".###...",
        "#...###",
        "#...#.#",
        ".###...",
        ".......",
        "......."
    ],
    "kerosene": [
        "...##..",
        "..####.",
        ".#....#",
        ".#.##.#",
        ".#....#",
        ".#....#",
        "..####."
    ],
    "rope": [
        "..###..",
        ".#...#.",
        "#..#..#",
        "#.#.#.#",
        "#..#..#",
        ".#...#.",
        "..###.."
    ],
    "logbook": [
        "######.",
        "#+#++#.",
        "#+#++#.",
        "#+#++#.",
        "#+#++#.",
        "######.",
        "......."
    ],
    "oilcan": [
        ".....#.",
        "....#..",
        ".####..",
        "######.",
        "#.####.",
        ".####..",
        "......."
    ],
    "wick": [
        "...#...",
        "..###..",
        "..###..",
        "...#...",
        "...#...",
        ".#####.",
        "......."
    ]
}

var order = ["matches", "key", "kerosene", "rope", "logbook", "oilcan", "wick"]

function blank(width, height) {
    var grid = []
    for (var i = 0; i < height; ++i)
        grid.push(".".repeat(width))
    return grid
}

function dimmed(sprite) {
    return sprite.map(function(row) { return row.replace(/\+/g, ".").replace(/#/g, "+") })
}

function paint(grid, sprite, x, y) {
    if (!sprite)
        return
    for (var r = 0; r < sprite.length; ++r) {
        var line = grid[y + r]
        grid[y + r] = line.slice(0, x) + sprite[r] + line.slice(x + sprite[r].length)
    }
}
