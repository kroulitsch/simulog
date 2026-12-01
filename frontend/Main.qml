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

                    root.sendRequest("POST", "/circuit/create", {
                        name: "NEW_CIRCUIT",
                        inputs: ["IN1", "IN2"],
                        outputs: ["OUT1"]
                    }, function(okCreate, circuit) {
                        if (okCreate) root.activeCircuit = circuit
                    })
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
            spacing: 10

            Text {
                text: "Inventory (" + root.database.length + ")"
                color: "#ffffff"
                font.bold: true
                font.pixelSize: 15
            }

            ListView {
                width: parent.width
                height: parent.height - 30
                spacing: 8
                clip: true
                model: root.database

                delegate: Button {
                    width: ListView.view.width
                    text: modelData.name + " (" + modelData.inputs.length + " -> " + modelData.outputs.length + ")"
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
                color: "#000000"
                font.pixelSize: 13
                onAccepted: console.log("Component name:", text)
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
                onValueChanged: console.log("inpNum:", value)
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
                onValueChanged: console.log("outNum:", value)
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
            anchors.margins: 16
            text: root.activeCircuit
                  ? ("Circuit: " + root.activeCircuit.name + " | Components: " + root.activeCircuit.components.length)
                  : "No active circuit"
            color: "#9aa0a6"
            font.pixelSize: 14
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
                model: inputsSpinBox.value

                Row {
                    id: inPinRow
                    readonly property int count: inputsSpinBox.value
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
                        color: (root.activeCircuit && root.activeCircuit.inputs && root.activeCircuit.inputs[index] && root.activeCircuit.inputs[index].on)
                               ? "#4caf50" : "#1e1f22"
                        border.color: "#a9b7c6"
                        border.width: 1.5

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var pinName = (root.activeCircuit && root.activeCircuit.inputs && root.activeCircuit.inputs[index])
                                              ? root.activeCircuit.inputs[index].name
                                              : ("IN" + (index + 1));
                                var center = selfInDot.mapToItem(workspace, selfInDot.width / 2, selfInDot.height / 2);
                                console.log("Self Input Pin:", "__SELF__." + pinName, "pos:", center);
                            }
                        }
                    }

                    Text {
                        text: (root.activeCircuit && root.activeCircuit.inputs && root.activeCircuit.inputs[index])
                              ? root.activeCircuit.inputs[index].name
                              : ("IN" + (index + 1))
                        color: "#d0d0d0"
                        font.pixelSize: 11
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

        Repeater {
                model: outputsSpinBox.value

                Row {
                    id: outPinRow
                    readonly property int count: outputsSpinBox.value
                    anchors.right: parent.right
                    anchors.rightMargin: -7
                    y: (circuitFrame.height / (count + 1)) * (index + 1) - height / 2
                    spacing: 6
                    height: 16

                    Text {
                        text: (root.activeCircuit && root.activeCircuit.outputs && root.activeCircuit.outputs[index])
                              ? root.activeCircuit.outputs[index].name
                              : ("OUT" + (index + 1))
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
                        color: (root.activeCircuit && root.activeCircuit.outputs && root.activeCircuit.outputs[index] && root.activeCircuit.outputs[index].on)
                               ? "#4caf50" : "#1e1f22"
                        border.color: "#a9b7c6"
                        border.width: 1.5

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var pinName = (root.activeCircuit && root.activeCircuit.outputs && root.activeCircuit.outputs[index])
                                              ? root.activeCircuit.outputs[index].name
                                              : ("OUT" + (index + 1));
                                var center = selfOutDot.mapToItem(workspace, selfOutDot.width / 2, selfOutDot.height / 2);
                                console.log("Self Output Pin:", "__SELF__." + pinName, "pos:", center);
                            }
                        }
                    }
                }
            }
        }
    }

    function loadStartup() {
        sendRequest("GET", "/database", null, function(ok, data, status) {
            if (ok && data && data.database) {
                root.database = data.database;
                sendRequest("POST", "/circuit/create", {
                    name: "NEW_CIRCUIT",
                    inputs: ["IN1", "IN2"],
                    outputs: ["OUT1"]
                }, function(okCreate, circuit) {
                    if (okCreate) root.activeCircuit = circuit;
                });
            } else {
                console.warn("Error loading the fatabase:", status);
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