import QtQuick
import QtQuick.Effects

// One animated character slot. Its box is cropped tightly to the glyph,
// so huge digits don't carry the font's empty ascent/descent space.
//
// animStyle: 0 roll, 1 fade + zoom, 2 none, 3 split-flap, 4 blur morph, 5 slot spin
Item {
    id: d

    property string value: ""
    property font digitFont
    property color color: "white"
    property bool outline: false
    property int animStyle: 0
    property int duration: 450
    property string sample: "0123456789"   // glyphs used for the box height
    property string widthSample: sample    // glyphs used for the box width
    property real widthFactor: 1.0

    property string _shown: ""
    property string _old: ""
    property string _target: ""
    property int _spinLeft: 0
    property int _stepDur: duration
    property int _stepEase: Easing.OutBack
    property real _glyphTop: 0
    property real _glyphH: 0
    property real _advance: 0
    readonly property real pad: _glyphH * 0.06
    readonly property real _restY: pad - _glyphTop
    readonly property real _half: Math.round(height / 2)

    implicitWidth: _advance
    implicitHeight: _glyphH + pad * 2
    clip: animStyle === 0 || animStyle === 5

    // inline components can't see `d`, so styling is passed in at each use
    component GlyphText: Text {
        id: gt
        property real blurAmt: 0
        property bool blurOn: false
        renderType: Text.QtRendering
        layer.enabled: blurOn
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 48
            blur: gt.blurAmt
            autoPaddingEnabled: true
        }
    }

    readonly property color _fill: outline ? "transparent" : color
    readonly property int _style: outline ? Text.Outline : Text.Normal

    FontMetrics {
        id: fm
        font: d.digitFont
        onFontChanged: d.measure()
    }

    function measure() {
        const r = fm.tightBoundingRect(sample)
        _glyphTop = fm.ascent + r.y
        _glyphH = r.height
        let w = 0
        for (let i = 0; i < widthSample.length; ++i)
            w = Math.max(w, fm.advanceWidth(widthSample[i]))
        _advance = w * widthFactor
    }

    function randomGlyph() {
        return sample[Math.floor(Math.random() * sample.length)]
    }

    // ── plain texts (roll / fade / blur / slot / none) ──
    GlyphText {
        id: oldText
        x: (d.width - width) / 2
        y: d._restY
        text: d._old
        opacity: 0
        font: d.digitFont; color: d._fill; style: d._style; styleColor: d.color; blurOn: d.animStyle === 4
        visible: !flipAnim.running
    }
    GlyphText {
        id: newText
        x: (d.width - width) / 2
        y: d._restY
        text: d._shown
        visible: !flipAnim.running
        font: d.digitFont; color: d._fill; style: d._style; styleColor: d.color; blurOn: d.animStyle === 4
    }

    // ── split-flap pieces ──
    Item {
        anchors.fill: parent
        visible: flipAnim.running

        Item {   // top half: new
            width: d.width; height: d._half; clip: true
            GlyphText { x: (d.width - width) / 2; y: d._restY; text: d._shown; font: d.digitFont; color: d._fill; style: d._style; styleColor: d.color }
        }
        Item {   // bottom half: old (until the flap covers it)
            y: d._half; width: d.width; height: d.height - d._half; clip: true
            GlyphText { x: (d.width - width) / 2; y: d._restY - d._half; text: d._old; font: d.digitFont; color: d._fill; style: d._style; styleColor: d.color }
        }
        Item {   // falling flap: top half of old
            width: d.width; height: d._half; clip: true
            transform: Rotation { id: rotTop; origin.x: d.width / 2; origin.y: d._half; axis { x: 1; y: 0; z: 0 } angle: 0 }
            GlyphText { x: (d.width - width) / 2; y: d._restY; text: d._old; font: d.digitFont; color: d._fill; style: d._style; styleColor: d.color }
        }
        Item {   // landing flap: bottom half of new
            y: d._half; width: d.width; height: d.height - d._half; clip: true
            transform: Rotation { id: rotBottom; origin.x: d.width / 2; origin.y: 0; axis { x: 1; y: 0; z: 0 } angle: 90 }
            GlyphText { x: (d.width - width) / 2; y: d._restY - d._half; text: d._shown; font: d.digitFont; color: d._fill; style: d._style; styleColor: d.color }
        }
    }

    // ── animations ──
    ParallelAnimation {
        id: rollAnim
        NumberAnimation { target: oldText; property: "y"; from: d._restY; to: d._restY - d.height; duration: d._stepDur; easing.type: d._stepEase === Easing.Linear ? Easing.Linear : Easing.InOutCubic }
        NumberAnimation { target: oldText; property: "opacity"; from: 1; to: 0; duration: d._stepDur; easing.type: Easing.InQuad }
        NumberAnimation { target: newText; property: "y"; from: d._restY + d.height; to: d._restY; duration: d._stepDur; easing.type: d._stepEase; easing.overshoot: 1.1 }
        NumberAnimation { target: newText; property: "opacity"; from: 0; to: 1; duration: d._stepDur; easing.type: Easing.OutQuad }
        onFinished: if (d._spinLeft > 0) Qt.callLater(d.nextSpin)
    }

    ParallelAnimation {
        id: fadeAnim
        NumberAnimation { target: oldText; property: "opacity"; from: 1; to: 0; duration: d.duration * 0.6; easing.type: Easing.OutQuad }
        NumberAnimation { target: oldText; property: "scale"; from: 1; to: 1.25; duration: d.duration * 0.6; easing.type: Easing.OutQuad }
        NumberAnimation { target: newText; property: "opacity"; from: 0; to: 1; duration: d.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: newText; property: "scale"; from: 0.75; to: 1; duration: d.duration; easing.type: Easing.OutBack }
    }

    SequentialAnimation {
        id: flipAnim
        PropertyAction { target: rotTop; property: "angle"; value: 0 }
        PropertyAction { target: rotBottom; property: "angle"; value: 90 }
        NumberAnimation { target: rotTop; property: "angle"; to: 90; duration: d.duration * 0.45; easing.type: Easing.InQuad }
        NumberAnimation { target: rotBottom; property: "angle"; to: 0; duration: d.duration * 0.55; easing.type: Easing.OutBounce }
    }

    ParallelAnimation {
        id: blurAnim
        NumberAnimation { target: oldText; property: "blurAmt"; from: 0; to: 1; duration: d.duration * 0.6; easing.type: Easing.OutQuad }
        NumberAnimation { target: oldText; property: "opacity"; from: 1; to: 0; duration: d.duration * 0.6; easing.type: Easing.OutQuad }
        NumberAnimation { target: newText; property: "blurAmt"; from: 1; to: 0; duration: d.duration; easing.type: Easing.OutCubic }
        NumberAnimation { target: newText; property: "opacity"; from: 0; to: 1; duration: d.duration * 0.7; easing.type: Easing.OutQuad }
    }

    function resetTexts() {
        oldText.opacity = 0
        oldText.y = _restY
        oldText.scale = 1
        oldText.blurAmt = 0
        newText.opacity = 1
        newText.y = _restY
        newText.scale = 1
        newText.blurAmt = 0
    }

    function stopAll() {
        _spinLeft = 0
        rollAnim.stop(); fadeAnim.stop(); flipAnim.stop(); blurAnim.stop()
        resetTexts()
    }

    function startRoll(next, dur, ease) {
        rollAnim.stop()
        resetTexts()
        _stepDur = Math.max(40, dur)
        _stepEase = ease
        _old = _shown
        _shown = next
        rollAnim.restart()
    }

    function nextSpin() {
        _spinLeft--
        const last = _spinLeft <= 0
        if (last) _spinLeft = 0
        startRoll(last ? _target : randomGlyph(),
                  last ? duration * 0.6 : duration / 6,
                  last ? Easing.OutBack : Easing.Linear)
    }

    onSampleChanged: measure()
    onWidthSampleChanged: measure()
    onWidthFactorChanged: measure()
    on_RestYChanged: if (!rollAnim.running && !fadeAnim.running && !blurAnim.running) resetTexts()
    onAnimStyleChanged: stopAll()

    onValueChanged: {
        if (_shown === "") { _shown = value; resetTexts(); return }
        if (value === _shown && _spinLeft === 0) return
        stopAll()
        switch (animStyle) {
        case 0:
            startRoll(value, duration, Easing.OutBack)
            break
        case 1:
            _old = _shown; _shown = value; fadeAnim.restart()
            break
        case 3:
            _old = _shown; _shown = value; flipAnim.restart()
            break
        case 4:
            _old = _shown; _shown = value; blurAnim.restart()
            break
        case 5:
            _target = value
            _spinLeft = 4
            startRoll(randomGlyph(), duration / 6, Easing.Linear)
            break
        default:
            _old = _shown; _shown = value
        }
    }

    Component.onCompleted: { measure(); _shown = value; resetTexts() }
}
