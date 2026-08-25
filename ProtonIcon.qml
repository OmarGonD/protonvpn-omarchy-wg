import QtQuick

// Monochrome Proton VPN mark drawn natively so it follows the bar's theme
// color like the other Omarchy icons: a rounded inverted triangle ring with
// a solid triangle nested in its top-left, offset from the right edge.
Item {
  id: root

  property real iconSize: 16
  property color color: "white"
  // Diagonal slash across the mark, the Omarchy convention for "off".
  property bool crossed: false

  width: iconSize
  height: iconSize
  implicitWidth: iconSize
  implicitHeight: iconSize

  onColorChanged: canvas.requestPaint()
  onIconSizeChanged: canvas.requestPaint()

  Canvas {
    id: canvas
    anchors.fill: parent
    antialiasing: true
    renderStrategy: Canvas.Cooperative

    function roundedPoly(ctx, pts, r) {
      var n = pts.length
      ctx.beginPath()
      for (var i = 0; i < n; i++) {
        var p0 = pts[(i + n - 1) % n], p1 = pts[i], p2 = pts[(i + 1) % n]
        var d1x = p0.x - p1.x, d1y = p0.y - p1.y, l1 = Math.hypot(d1x, d1y)
        var d2x = p2.x - p1.x, d2y = p2.y - p1.y, l2 = Math.hypot(d2x, d2y)
        var rr = Math.min(r, l1 / 2, l2 / 2)
        var sx = p1.x + d1x / l1 * rr, sy = p1.y + d1y / l1 * rr
        var ex = p1.x + d2x / l2 * rr, ey = p1.y + d2y / l2 * rr
        if (i === 0) ctx.moveTo(sx, sy); else ctx.lineTo(sx, sy)
        ctx.quadraticCurveTo(p1.x, p1.y, ex, ey)
      }
      ctx.closePath()
    }

    function scaled(pts, f, cx, cy) {
      return pts.map(function(p) { return { x: cx + (p.x - cx) * f, y: cy + (p.y - cy) * f } })
    }

    onPaint: {
      var ctx = getContext("2d")
      var s = Math.min(width, height)
      var ox = (width - s) / 2, oy = (height - s) / 2
      ctx.reset()
      ctx.clearRect(0, 0, width, height)
      ctx.translate(ox, oy)

      function P(x, y) { return { x: x * s, y: y * s } }

      // Outer rounded inverted triangle.
      var outer = [P(0.01, 0.08), P(0.99, 0.15), P(0.44, 0.99)]
      var cx = (outer[0].x + outer[1].x + outer[2].x) / 3
      var cy = (outer[0].y + outer[1].y + outer[2].y) / 3

      ctx.fillStyle = root.color
      roundedPoly(ctx, outer, 0.16 * s)
      ctx.fill()

      // Punch the interior out to leave a ring.
      var gap = scaled(outer, 0.64, cx, cy)
      ctx.globalCompositeOperation = "destination-out"
      roundedPoly(ctx, gap, 0.09 * s)
      ctx.fill()

      // Solid inner triangle hugging the ring's top-left, shorter on the right.
      ctx.globalCompositeOperation = "source-over"
      var inner = scaled([
        { x: gap[0].x, y: gap[0].y },
        { x: gap[1].x - 0.22 * s, y: gap[1].y - 0.015 * s },
        { x: gap[2].x, y: gap[2].y }
      ], 0.9, cx, cy)
      roundedPoly(ctx, inner, 0.06 * s)
      ctx.fill()
    }
  }

  Rectangle {
    visible: root.crossed
    anchors.centerIn: parent
    width: parent.width * 1.25
    height: Math.max(2, parent.height * 0.14)
    radius: height / 2
    color: root.color
    rotation: -45
  }
}
