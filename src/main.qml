import QtQuick

// 2048 for reMarkable (AppLoad frontend-only app).
// Swipe on the board or use the arrow buttons. No animations, so it suits e-ink.
Item {
    id: root

    // Required by AppLoad
    signal close
    function unloading() {}

    // ---------- constants ----------
    // index 0 = empty cell, index k = tile 2^k (k = 12 covers 4096 and up)
    readonly property var palette: ["#cbd5e0", "#fde8c8", "#fbd38d", "#f6ad55", "#f56565", "#ed64a6",
                                    "#9f7aea", "#667eea", "#4299e1", "#38b2ac", "#48bb78", "#ecc94b", "#2d3748"]

    // ---------- state ----------
    property int n: 4
    property var cells: []
    property int score: 0
    property var bests: [0, 0, 0, 0, 0, 0, 0]
    property var undoCells: []
    property int undoScore: 0
    property bool canUndo: false
    property bool over: false
    property bool won: false
    property bool keepGoing: false
    property int lastSpawn: -1
    readonly property int best: bests[n]

    // ---------- layout ----------
    readonly property real m: Math.round(width * 0.03)
    readonly property real headerH: Math.round(width * 0.14)
    readonly property real scoreH: Math.round(width * 0.17)
    readonly property real panelMin: Math.round(width * 0.38)
    readonly property real bs: Math.max(150, Math.min(width - 2 * m, height - headerH - scoreH - panelMin - m))
    readonly property real gap: Math.max(4, Math.round(bs * 0.02))
    readonly property real cs: (bs - (n + 1) * gap) / n

    // LOGIC-BEGIN
    // dir: 0 = left, 1 = up, 2 = right, 3 = down
    function slideLine(line) {
        var vals = [], i;
        for (i = 0; i < line.length; i++) if (line[i] !== 0) vals.push(line[i]);
        var out = [], gained = 0;
        i = 0;
        while (i < vals.length) {
            if (i + 1 < vals.length && vals[i] === vals[i + 1]) {
                out.push(vals[i] * 2);
                gained += vals[i] * 2;
                i += 2;
            } else {
                out.push(vals[i]);
                i++;
            }
        }
        while (out.length < line.length) out.push(0);
        return { line: out, gained: gained };
    }

    // cell indices of line i, ordered from the edge the tiles move toward
    function lineIdx(dir, i) {
        var li = [], k;
        for (k = 0; k < n; k++) {
            if (dir === 0) li.push(i * n + k);
            else if (dir === 2) li.push(i * n + (n - 1 - k));
            else if (dir === 1) li.push(k * n + i);
            else li.push((n - 1 - k) * n + i);
        }
        return li;
    }

    function slideAll(a, dir) {
        var arr = a.slice(), gained = 0, moved = false;
        for (var i = 0; i < n; i++) {
            var li = lineIdx(dir, i), line = [];
            for (var j = 0; j < n; j++) line.push(a[li[j]]);
            var res = slideLine(line);
            gained += res.gained;
            for (var k = 0; k < n; k++) {
                if (arr[li[k]] !== res.line[k]) moved = true;
                arr[li[k]] = res.line[k];
            }
        }
        return { cells: arr, gained: gained, moved: moved };
    }

    function spawnIn(a) {
        var e = [];
        for (var i = 0; i < a.length; i++) if (a[i] === 0) e.push(i);
        if (e.length === 0) return null;
        return { i: e[Math.floor(Math.random() * e.length)], v: Math.random() < 0.9 ? 2 : 4 };
    }

    function canMoveAny(a) {
        for (var r = 0; r < n; r++) {
            for (var c = 0; c < n; c++) {
                var v = a[r * n + c];
                if (v === 0) return true;
                if (c + 1 < n && a[r * n + c + 1] === v) return true;
                if (r + 1 < n && a[(r + 1) * n + c] === v) return true;
            }
        }
        return false;
    }

    function maxTile(a) {
        var mx = 0;
        for (var i = 0; i < a.length; i++) if (a[i] > mx) mx = a[i];
        return mx;
    }

    function newGame() {
        var a = [];
        for (var i = 0; i < n * n; i++) a.push(0);
        score = 0; over = false; won = false; keepGoing = false; canUndo = false; lastSpawn = -1;
        var s1 = spawnIn(a); a[s1.i] = s1.v;
        var s2 = spawnIn(a); a[s2.i] = s2.v;
        lastSpawn = s2.i;
        cells = a;
    }

    function setSize(k) { n = k; newGame(); }

    function cycleSize() {
        setSize(n === 4 ? 5 : (n === 5 ? 6 : 4));
    }

    function move(dir) {
        if (over || won) return;
        var res = slideAll(cells, dir);
        if (!res.moved) return;
        undoCells = cells;
        undoScore = score;
        canUndo = true;
        var a = res.cells;
        score += res.gained;
        var sp = spawnIn(a);
        if (sp) { a[sp.i] = sp.v; lastSpawn = sp.i; }
        cells = a;
        if (score > bests[n]) {
            var b = bests.slice();
            b[n] = score;
            bests = b;
        }
        if (!keepGoing && maxTile(a) >= 2048) won = true;
        else if (!canMoveAny(a)) over = true;
    }

    function undo() {
        if (!canUndo) return;
        cells = undoCells;
        score = undoScore;
        canUndo = false;
        over = false;
        won = false;
        lastSpawn = -1;
    }

    function continueGame() {
        keepGoing = true;
        won = false;
        if (!canMoveAny(cells)) over = true;
    }

    function tileLevel(v) {
        var k = 0;
        while (v > 1) { v = v / 2; k++; }
        return k;
    }

    function tileColor(v) {
        if (v === 0) return palette[0];
        return palette[Math.min(12, tileLevel(v))];
    }

    function tileInk(v) {
        var k = tileLevel(v);
        return (v === 0 || k <= 3 || k === 11) ? "#1a202c" : "white";
    }

    function tileFont(v, size) {
        var d = String(v).length;
        var f = d <= 2 ? 0.5 : (d === 3 ? 0.42 : (d === 4 ? 0.34 : 0.28));
        return Math.round(size * f);
    }
    // LOGIC-END

    Component.onCompleted: newGame()

    // ---------- reusable button ----------
    component Btn: Rectangle {
        id: btn
        property alias label: lbl.text
        property color bg: "white"
        property color fg: "black"
        property bool dim: false
        signal tapped
        radius: 14
        color: dim ? "#e5e7eb" : bg
        border.color: "black"
        border.width: 3
        Text {
            id: lbl
            anchors.fill: parent
            anchors.margins: 10
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: btn.dim ? "#8a8a8a" : btn.fg
            font.pixelSize: Math.round(Math.min(btn.height * 0.38, btn.width * 0.22))
            fontSizeMode: Text.Fit
            minimumPixelSize: 10
            wrapMode: Text.NoWrap
            font.bold: true
        }
        MouseArea {
            anchors.fill: parent
            onClicked: if (!btn.dim) btn.tapped()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "white"
    }

    // ---------- header ----------
    Item {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.headerH

        Rectangle {
            id: logo
            x: root.m
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(root.width * 0.36)
            height: Math.round(root.headerH * 0.82)
            radius: 14
            color: "#ecc94b"
            border.color: "black"
            border.width: 3
            Text {
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "2048"
                font.pixelSize: Math.round(parent.height * 0.62)
                font.bold: true
                color: "#1a202c"
            }
        }
        Btn {
            anchors.right: parent.right
            anchors.rightMargin: root.m
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(root.width * 0.22)
            height: Math.round(root.headerH * 0.78)
            label: "Close"
            onTapped: root.close()
        }
    }

    // ---------- scores ----------
    Item {
        id: scores
        x: 0
        y: root.headerH
        width: root.width
        height: root.scoreH

        Rectangle {
            x: root.m
            y: 0
            width: Math.round((root.width - 3 * root.m) / 2)
            height: root.scoreH - Math.round(root.m * 0.6)
            radius: 14
            color: "#4299e1"
            border.color: "black"
            border.width: 3
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.08
                text: "SCORE"
                font.pixelSize: Math.round(parent.height * 0.22)
                font.bold: true
                color: "white"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.38
                text: root.score
                font.pixelSize: Math.round(parent.height * 0.46)
                font.bold: true
                color: "white"
            }
        }
        Rectangle {
            x: root.m * 2 + Math.round((root.width - 3 * root.m) / 2)
            y: 0
            width: Math.round((root.width - 3 * root.m) / 2)
            height: root.scoreH - Math.round(root.m * 0.6)
            radius: 14
            color: "#ed64a6"
            border.color: "black"
            border.width: 3
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.08
                text: "BEST"
                font.pixelSize: Math.round(parent.height * 0.22)
                font.bold: true
                color: "white"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.38
                text: root.best
                font.pixelSize: Math.round(parent.height * 0.46)
                font.bold: true
                color: "white"
            }
        }
    }

    // ---------- board ----------
    Item {
        id: board
        width: root.bs
        height: root.bs
        x: Math.round((root.width - root.bs) / 2)
        y: root.headerH + root.scoreH

        Rectangle {
            anchors.fill: parent
            radius: 18
            color: "#4a5568"
            border.color: "black"
            border.width: 3
        }

        Repeater {
            model: root.n * root.n
            delegate: Rectangle {
                id: tile
                property int v: root.cells.length > index ? root.cells[index] : 0
                x: root.gap + (index % root.n) * (root.cs + root.gap)
                y: root.gap + Math.floor(index / root.n) * (root.cs + root.gap)
                width: root.cs
                height: root.cs
                radius: Math.round(root.cs * 0.12)
                color: root.tileColor(v)
                border.color: "black"
                border.width: v === 0 ? 0 : (index === root.lastSpawn ? 5 : 2)
                Text {
                    anchors.fill: parent
                    anchors.margins: 4
                    visible: tile.v > 0
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: tile.v
                    color: root.tileInk(tile.v)
                    font.pixelSize: root.tileFont(tile.v, root.cs)
                    fontSizeMode: Text.Fit
                    minimumPixelSize: 8
                    font.bold: true
                }
            }
        }

        // swipe to move
        MouseArea {
            id: swipe
            anchors.fill: parent
            property real sx: 0
            property real sy: 0
            onPressed: (mouse) => { sx = mouse.x; sy = mouse.y }
            onReleased: (mouse) => {
                var dx = mouse.x - sx, dy = mouse.y - sy;
                var th = root.bs * 0.07;
                if (Math.abs(dx) < th && Math.abs(dy) < th) return;
                if (Math.abs(dx) > Math.abs(dy)) root.move(dx > 0 ? 2 : 0);
                else root.move(dy > 0 ? 3 : 1);
            }
        }

        // win / game-over overlay
        Rectangle {
            anchors.fill: parent
            visible: root.over || root.won
            z: 10
            radius: 18
            color: "white"
            opacity: 0.92
            border.color: "black"
            border.width: 3
            MouseArea { anchors.fill: parent }
        }
        Item {
            anchors.fill: parent
            visible: root.over || root.won
            z: 11
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.22
                text: root.won ? "You made 2048!" : "Game over"
                font.pixelSize: Math.round(root.bs * 0.1)
                font.bold: true
                color: "black"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.36
                text: "Score " + root.score
                font.pixelSize: Math.round(root.bs * 0.06)
                color: "black"
            }
            Btn {
                visible: root.won
                x: Math.round(parent.width * 0.2)
                y: Math.round(parent.height * 0.5)
                width: Math.round(parent.width * 0.6)
                height: Math.round(parent.height * 0.13)
                bg: "#48bb78"
                fg: "white"
                label: "Keep going"
                onTapped: root.continueGame()
            }
            Btn {
                x: Math.round(parent.width * 0.2)
                y: Math.round(parent.height * (root.won ? 0.68 : 0.5))
                width: Math.round(parent.width * 0.6)
                height: Math.round(parent.height * 0.13)
                bg: "#9f7aea"
                fg: "white"
                label: "New game"
                onTapped: root.newGame()
            }
        }
    }

    // ---------- bottom panel ----------
    Item {
        id: panel
        x: 0
        y: root.headerH + root.scoreH + root.bs + root.m
        width: root.width
        height: root.height - y - root.m

        readonly property real g2: Math.round(root.m * 0.5)
        readonly property real bw: Math.round(root.width * 0.19)
        readonly property real dpadW: 3 * bw + 2 * g2
        readonly property real dpadX: width - root.m - dpadW
        readonly property real bh: (height - g2) / 2
        readonly property real h3: (height - 2 * g2) / 3

        // left column
        Btn {
            x: root.m
            y: 0
            width: panel.dpadX - 2 * root.m
            height: panel.h3
            label: "Undo"
            dim: !root.canUndo
            bg: "#fde8c8"
            onTapped: root.undo()
        }
        Btn {
            x: root.m
            y: panel.h3 + panel.g2
            width: panel.dpadX - 2 * root.m
            height: panel.h3
            label: "New game"
            bg: "#9f7aea"
            fg: "white"
            onTapped: root.newGame()
        }
        Btn {
            x: root.m
            y: 2 * (panel.h3 + panel.g2)
            width: panel.dpadX - 2 * root.m
            height: panel.h3
            label: "Size " + root.n + "x" + root.n
            bg: "#4299e1"
            fg: "white"
            onTapped: root.cycleSize()
        }

        // arrow pad
        Btn {
            x: panel.dpadX + panel.bw + panel.g2
            y: 0
            width: panel.bw
            height: panel.bh
            label: "Up"
            bg: "#38b2ac"
            fg: "white"
            onTapped: root.move(1)
        }
        Btn {
            x: panel.dpadX
            y: panel.bh + panel.g2
            width: panel.bw
            height: panel.bh
            label: "Left"
            bg: "#38b2ac"
            fg: "white"
            onTapped: root.move(0)
        }
        Btn {
            x: panel.dpadX + panel.bw + panel.g2
            y: panel.bh + panel.g2
            width: panel.bw
            height: panel.bh
            label: "Down"
            bg: "#38b2ac"
            fg: "white"
            onTapped: root.move(3)
        }
        Btn {
            x: panel.dpadX + 2 * (panel.bw + panel.g2)
            y: panel.bh + panel.g2
            width: panel.bw
            height: panel.bh
            label: "Right"
            bg: "#38b2ac"
            fg: "white"
            onTapped: root.move(2)
        }
    }
}
