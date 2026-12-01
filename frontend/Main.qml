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
                    root.createNewCircuit("UNNAMED", 2, 1)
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
                            var instName = modelData.name.toLowerCase() + "_" + (root.activeCircuit.components.length + 1);
                            root.sendRequest("POST", "/circuit/component", {
                                type: modelData.name,
                                name: instName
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
                onAccepted: root.updateCircuit()
                onEditingFinished: root.updateCircuit()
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
                    if (!root.syncingUi) root.updateCircuit()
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
                    if (!root.syncingUi) root.updateCircuit()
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

        Text {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 10
            text: root.activeCircuit ? 
                        ("Circuit: " + (root.activeCircuit.name === "UNNAMED" ?
                                    "Unnamed"
                                    : root.activeCircuit.name)+ " | Components: " + root.activeCircuit.components.length)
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

                    Rectangle {
                        id: selfInDot
                        width: 14
                        height: 14
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        color: modelData.on ? "#4caf50" : "#1e1f22"
                        border.color: "#a9b7c6"
                        border.width: 1.5

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var center = selfInDot.mapToItem(workspace, selfInDot.width / 2, selfInDot.height / 2);
                                console.log("Self Input Pin:", "__SELF__." + modelData.name, "pos:", center);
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
                        border.color: "#a9b7c6"
                        border.width: 1.5

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var center = selfOutDot.mapToItem(workspace, selfOutDot.width / 2, selfOutDot.height / 2);
                                console.log("Self Output Pin:", "__SELF__." + modelData.name, "pos:", center);
                            }
                        }
                    }
                }
            }
        }

        Repeater {
            model: root.activeCircuit ? root.activeCircuit.components : []

            Block {
                x: 110 + (index % 4) * 180
                y: 80 + Math.floor(index / 4) * 140
                blockData: modelData

                onPinClicked: function(compName, pinName, isOutput, scenePos) {
                    console.log("Pin:", compName + "." + pinName, "isOutput:", isOutput, "pos:", scenePos);
                }
            }
        }
    }

    function makePinNames(prefix, count) {
        var arr = [];
        for (var i = 1; i <= count; i++) arr.push(prefix + i);
        return arr;
    }

    function createNewCircuit(name, inCount, outCount) {
        sendRequest("POST", "/circuit/create", {
            name: name,
            inputs: makePinNames("IN", inCount),
            outputs: makePinNames("OUT", outCount)
        }, function(ok, circuit) {
            if (ok) {
                root.syncingUi = true;
                root.activeCircuit = circuit;
                circuitNameField.text = (circuit.name === "UNNAMED") ? "" : circuit.name;
                inputsSpinBox.value = circuit.inputs.length;
                outputsSpinBox.value = circuit.outputs.length;
                root.syncingUi = false;
            }
        });
    }

    function updateCircuit() {
        if (!root.activeCircuit) return;
        var newName = circuitNameField.text.trim() !== "" ? circuitNameField.text.trim() : "UNNAMED";
        sendRequest("POST", "/circuit/pins", {
            name: newName,
            inputs: makePinNames("IN", inputsSpinBox.value),
            outputs: makePinNames("OUT", outputsSpinBox.value)
        }, function(ok, circuit) {
            if (ok) root.activeCircuit = circuit;
        });
    }

    function loadStartup() {
        sendRequest("GET", "/database", null, function(ok, data, status) {
            if (ok && data && data.database) {
                root.database = data.database;
                sendRequest("POST", "/circuit/create", {
                    name: "Unnamed_circuit",
                    inputs: ["IN1", "IN2"],
                    outputs: ["OUT1"]
                }, function(okCreate, circuit) {
                    if (okCreate) root.activeCircuit = circuit;
                });
            } else {
                console.warn("Error loading the database:", status);
            }
        });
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