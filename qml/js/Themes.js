.pragma library
// The preset themes, read by the app and by make-icons.py. "typed" is the text being entered.
// make-icons.py reads each value as "#rrggbb", so keep one theme to a block like these.

var presets = {
    c64:   { name: "C64",    paper: "#352879", ink: "#a9a0ff", border: "#6c5eb5",
             selection: "#a9a0ff", selected: "#352879", typed: "#ffffff" },
    vic20: { name: "VIC-20", paper: "#ffffff", ink: "#352879", border: "#70a4b2",
             selection: "#352879", selected: "#ffffff", typed: "#000000" },
    amiga: { name: "AMIGA",  paper: "#0055aa", ink: "#ffffff", border: "#ffffff",
             selection: "#ff8800", selected: "#000000", typed: "#ffffff" }
}
