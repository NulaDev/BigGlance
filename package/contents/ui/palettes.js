.pragma library

// Gradient palettes for the digits: [name, [left, middle, right]]
var list = [
    ["Ocean",       ["#00c6ff", "#0072ff", "#5b4bff"]],
    ["Sunset",      ["#ff512f", "#f09819", "#ffd200"]],
    ["Cyberpunk",   ["#ff00cc", "#a033ff", "#00e5ff"]],
    ["Forest",      ["#a8e063", "#56ab2f", "#1d976c"]],
    ["Fire",        ["#ffe259", "#ff8c00", "#ff2e2e"]],
    ["Ice",         ["#e0f7ff", "#8fd3fe", "#4facfe"]],
    ["Candy",       ["#ff9a9e", "#fbc2eb", "#a18cd1"]],
    ["Gold",        ["#fff1a8", "#f7c948", "#c99a2e"]],
    ["Mint",        ["#d4fc79", "#96e6a1", "#43c6ac"]],
    ["Lavender",    ["#e0c3fc", "#b8a1f5", "#8ec5fc"]],
    ["Rainbow",     ["#ff5f6d", "#ffd86f", "#47c6ff"]],
    ["Mono",        ["#ffffff", "#d0d0d0", "#9a9a9a"]],
    ["Catppuccin",  ["#f5c2e7", "#cba6f7", "#89b4fa"]],
    ["Nord",        ["#88c0d0", "#81a1c1", "#b48ead"]],
    ["Dracula",     ["#ff79c6", "#bd93f9", "#8be9fd"]],
    ["Tokyo Night", ["#7aa2f7", "#bb9af7", "#7dcfff"]],
    ["Gruvbox",     ["#fabd2f", "#fe8019", "#fb4934"]]
];

function colors(i) {
    var p = list[Math.max(0, Math.min(list.length - 1, i))];
    return p[1];
}
