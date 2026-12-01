import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root
    width: 1100
    height: 720
    visible: true
    title: "Simulog"
    color: "#1e1f22"

    property var database: []
    property var activeCircuit: null
    property bool syncingUi: false

    property var selectedInput: null
    property var selectedOutput: null

    property var blockPositions: ({})
    property var pinPositions: ({})

    onActiveCircuitChanged: wireCanvas.requestPaint()

    function updatePinPosition(compName, pinName, isOutput, pos) {
        var key = compName + "." + pinName + (isOutput ? ":out" : ":in");
        pinPositions[key] = { x: pos.x, y: pos.y };
        wireCanvas.requestPaint();
    }

    function isOn(compName, pinName) {
        if (!root.activeCircuit) return false;
        if (compName === "__SELF__") {
            for (var i = 0; i < root.activeCircuit.inputs.length; i++) {
                if (root.activeCircuit.inputs[i].name === pinName) {
                    return !!root.activeCircuit.inputs[i].on;
                }
            }
            return false;
        }
        for (var c = 0; c < root.activeCircuit.components.length; c++) {
            var comp = root.activeCircuit.components[c];
            if (comp.name === compName) {
                for (var o = 0; o < comp.outputs.length; o++) {
                    if (comp.outputs[o].name === pinName) {
                        return !!comp.outputs[o].on;
                    }
                }
            }
        }
        return false;
    }

    Component.onCompleted: {
        retryTimer.start()
    }

    Timer {
        id: retryTimer
        interval: 100
        repeat: true
        onTriggered: {
            root.sendRequest("GET", "/database", null, function(ok, data) {
                if (ok && data && data.database) {
                    retryTimer.stop()
                    root.database = data.database
                    root.createNewCircuit(2, 1)
                }
            })
        }
    }

    Rectangle {
        id: sidebar
        width: 220
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        color: "#252629"

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 12

            Text {
                text: "Inventory (" + root.database.length + ")"
                color: "#ffffff"
                font.bold: true
                font.pixelSize: 15
            }

            ListView {
                width: parent.width
                height: parent.height - 32
                spacing: 12
                clip: true
                model: root.database

                delegate: Item {
                    width: ListView.view.width
                    height: previewBlock.height

                    Block {
                        id: previewBlock
                        anchors.horizontalCenter: parent.horizontalCenter
                        blockData: modelData
                        draggable: false
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!root.activeCircuit) return;
                            root.sendRequest("POST", "/circuit/component", {
                                type: modelData.type || modelData.name
                            }, function(ok, circuit) {
                                if (ok) root.activeCircuit = circuit;
                            });
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: toolbar
        width: 260
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        color: "#252629"

        GridLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            columns: 2
            columnSpacing: 10
            rowSpacing: 10

            Text {
                text: "Circuit name"
                color: "#ffffff"
                font.pixelSize: 13
                Layout.fillWidth: true
            }

            TextField {
                id: circuitNameField
                Layout.preferredWidth: 115
                placeholderText: "Unnamed"
                color: "#000000"
                font.pixelSize: 13
                onAccepted: root.renameCircuit()
                onEditingFinished: root.renameCircuit()
            }

            Text {
                text: "Inputs"
                color: "#ffffff"
                font.pixelSize: 13
                Layout.fillWidth: true
            }

            SpinBox {
                id: inputsSpinBox
                Layout.preferredWidth: 115
                from: 1
                to: 16
                value: 2
                editable: true
                onValueChanged: {
                    if (!root.syncingUi) root.updateCircuitPins()
                }
            }

            Text {
                text: "Outputs"
                color: "#ffffff"
                font.pixelSize: 13
                Layout.fillWidth: true
            }

            SpinBox {
                id: outputsSpinBox
                Layout.preferredWidth: 115
                from: 1
                to: 16
                value: 1
                editable: true
                onValueChanged: {
                    if (!root.syncingUi) root.updateCircuitPins()
                }
            }
        }
    }

    Item {
        id: workspace
        anchors.left: sidebar.right
        anchors.right: toolbar.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        clip: true

        Canvas {
            id: wireCanvas
            anchors.fill: parent
            z: -1

            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);

                if (!root.activeCircuit || !root.activeCircuit.connections) return;

                var conns = root.activeCircuit.connections;
                for (var i = 0; i < conns.length; i++) {
                    var c = conns[i];
                    var fromKey = c.fromComp + "." + c.fromPin + ":out";
                    var toKey   = c.toComp + "." + c.toPin + ":in";

                    var p1 = root.pinPositions[fromKey];
                    var p2 = root.pinPositions[toKey];
                    if (!p1 || !p2) continue;

                    var active = root.isOn(c.fromComp, c.fromPin);
                    var dx = Math.max(40, Math.abs(p2.x - p1.x) * 0.5);

                    ctx.beginPath();
                    ctx.moveTo(p1.x, p1.y);
                    ctx.bezierCurveTo(p1.x + dx, p1.y, p2.x - dx, p2.y, p2.x, p2.y);
                    ctx.lineWidth = active ? 3 : 2;
                    ctx.strokeStyle = active ? "#4caf50" : "#808b96";
                    ctx.stroke();
                }
            }
        }

        Text {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 10
            text: root.activeCircuit
                  ? ("Circuit: " + root.activeCircuit.name + " | Components: " + root.activeCircuit.components.length)
                  : "No active circuit"
            color: "#9aa0a6"
            font.pixelSize: 13
        }

        Rectangle {
            id: circuitFrame
            anchors.fill: parent
            anchors.margins: 30
            color: "transparent"
            border.color: "#4e5257"
            border.width: 1
            radius: 6

            Repeater {
                model: root.activeCircuit ? root.activeCircuit.inputs : []

                Row {
                    readonly property int count: root.activeCircuit ? root.activeCircuit.inputs.length : 1
                    x: -7
                    y: (circuitFrame.height / (count + 1)) * (index + 1) - height / 2
                    spacing: 6
                    height: 16

                    function reportSelfIn() {
                        var center = selfInDot.mapToItem(workspace, selfInDot.width / 2, selfInDot.height / 2);
                        root.updatePinPosition("__SELF__", modelData.name, true, center);
                    }

                    onYChanged: reportSelfIn()
                    Component.onCompleted: Qt.callLater(reportSelfIn)

                    Rectangle {
                        id: selfInDot
                        width: 14
                        height: 14
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        color: modelData.on ? "#4caf50" : "#1e1f22"
                        border.color: (root.selectedOutput && root.selectedOutput.compName === "__SELF__" && root.selectedOutput.pinName === modelData.name)
                                      ? "#ffca28" : "#a9b7c6"
                        border.width: 1.5

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var center = selfInDot.mapToItem(workspace, selfInDot.width / 2, selfInDot.height / 2);
                                root.handlePinClick("__SELF__", modelData.name, true, center);
                            }
                        }
                    }

                    Text {
                        text: modelData.name
                        color: "#d0d0d0"
                        font.pixelSize: 11
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            Repeater {
                model: root.activeCircuit ? root.activeCircuit.outputs : []

                Row {
                    readonly property int count: root.activeCircuit ? root.activeCircuit.outputs.length : 1
                    anchors.right: parent.right
                    anchors.rightMargin: -7
                    y: (circuitFrame.height / (count + 1)) * (index + 1) - height / 2
                    spacing: 6
                    height: 16

                    function reportSelfOut() {
                        var center = selfOutDot.mapToItem(workspace, selfOutDot.width / 2, selfOutDot.height / 2);
                        root.updatePinPosition("__SELF__", modelData.name, false, center);
                    }

                    onXChanged: reportSelfOut()
                    onYChanged: reportSelfOut()
                    Component.onCompleted: Qt.callLater(reportSelfOut)

                    Text {
                        text: modelData.name
                        color: "#d0d0d0"
                        font.pixelSize: 11
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Rectangle {
                        id: selfOutDot
                        width: 14
                        height: 14
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        color: modelData.on ? "#4caf50" : "#1e1f22"
                        border.color: (root.selectedInput && root.selectedInput.compName === "__SELF__" && root.selectedInput.pinName === modelData.name)
                                      ? "#ffca28" : "#a9b7c6"
                        border.width: 1.5

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var center = selfOutDot.mapToItem(workspace, selfOutDot.width / 2, selfOutDot.height / 2);
                                root.handlePinClick("__SELF__", modelData.name, false, center);
                            }
                        }
                    }
                }
            }
        }

        Repeater {
            model: root.activeCircuit ? root.activeCircuit.components : []

            Block {
                property var savedPos: root.blockPositions[modelData.name]
                x: savedPos ? savedPos.x : (110 + (index % 4) * 180)
                y: savedPos ? savedPos.y : (80 + Math.floor(index / 4) * 140)
                blockData: modelData

                onXChanged: {
                    if (!root.blockPositions[modelData.name]) root.blockPositions[modelData.name] = {};
                    root.blockPositions[modelData.name].x = x;
                }
                onYChanged: {
                    if (!root.blockPositions[modelData.name]) root.blockPositions[modelData.name] = {};
                    root.blockPositions[modelData.name].y = y;
                }

                onPinPositionUpdated: function(compName, pinName, isOutput, scenePos) {
                    root.updatePinPosition(compName, pinName, isOutput, scenePos);
                }

                onPinClicked: function(compName, pinName, isOutput, scenePos) {
                    root.handlePinClick(compName, pinName, isOutput, scenePos);
                }
            }
        }
    }

    function makePinNames(prefix, count) {
        var arr = [];
        for (var i = 1; i <= count; i++) arr.push(prefix + i);
        return arr;
    }

    function createNewCircuit(inCount, outCount) {
            sendRequest("POST", "/circuit/create", {
            inputs: makePinNames("IN", inCount),
            outputs: makePinNames("OUT", outCount)
        }, function(ok, circuit) {
            if (ok) {
                root.syncingUi = true;
                root.activeCircuit = circuit;
                root.blockPositions = {};
                root.pinPositions = {};
                circuitNameField.text = (circuit.name === "Unnamed") ? "" : circuit.name;
                inputsSpinBox.value = circuit.inputs.length;
                outputsSpinBox.value = circuit.outputs.length;
                root.syncingUi = false;
            }
        });
    }

    function renameCircuit() {
        if (!root.activeCircuit) return;
        var newName = circuitNameField.text.trim() !== "" ? circuitNameField.text.trim() : "Unnamed";
        if (newName === root.activeCircuit.name) return;

        sendRequest("POST", "/circuit/rename", {
            name: newName
        }, function(ok, circuit) {
            if (ok) root.activeCircuit = circuit;
        });
    }

    function updateCircuitPins() {
        if (!root.activeCircuit) return;
        sendRequest("POST", "/circuit/pins", {
            inputs: makePinNames("IN", inputsSpinBox.value),
            outputs: makePinNames("OUT", outputsSpinBox.value)
        }, function(ok, circuit) {
            if (ok) root.activeCircuit = circuit;
        });
    }

    function handlePinClick(compName, pinName, isOutput, scenePos) {
    if (!isOutput) {
        if (selectedInput && selectedInput.compName === compName && selectedInput.pinName === pinName) {
            selectedInput = null;
            return;
        }
        selectedInput = { compName: compName, pinName: pinName, pos: scenePos };
    } else {
        if (selectedOutput && selectedOutput.compName === compName && selectedOutput.pinName === pinName) {
            selectedOutput = null;
            return;
        }
        selectedOutput = { compName: compName, pinName: pinName, pos: scenePos };
    }

    if (selectedInput && selectedOutput) {
        console.log("connection");
        sendRequest("POST", "/circuit/connect", {
            fromComp: selectedOutput.compName,
            fromPin: selectedOutput.pinName,
            toComp: selectedInput.compName,
            toPin: selectedInput.pinName
        }, function(ok, circuit) {
            if (ok) root.activeCircuit = circuit;
            selectedInput = null;
            selectedOutput = null;
        });
    }
}

    function sendRequest(method, endpoint, payload, callback, contentType) {
        var xhr = new XMLHttpRequest();
        xhr.open(method, "http://localhost:8080" + endpoint, true);

        if (payload !== null && payload !== undefined) {
            xhr.setRequestHeader("Content-Type", contentType || "application/json");
        }

        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                var data = null;
                try {
                    data = xhr.responseText ? JSON.parse(xhr.responseText) : null;
                } catch (e) {
                    data = xhr.responseText;
                }
                if (callback) {
                    callback(xhr.status >= 200 && xhr.status < 300, data, xhr.status);
                }
            }
        };

        if (payload === null || payload === undefined) {
            xhr.send();
        } else if (typeof payload === "string") {
            xhr.send(payload);
        } else {
            xhr.send(JSON.stringify(payload));
        }
    }
}