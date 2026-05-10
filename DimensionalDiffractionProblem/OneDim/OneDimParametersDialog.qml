import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts

Window {
    id: root
    width: 600
    height: 700
    title: "Параметры вычислений"
    color: "#ffffff"

    property var solver
    property var applyCallback

    ListModel {
        id: segmentsModel
    }

    Component.onCompleted: {
        // Init fields with existing solver values
        profileCombo.currentIndex = solver.profile;
        inputFrequency.text = (solver.omega / (2 * Math.PI)).toString();
        inputEps.text = solver.eps.toString();
        inputSigma.text = solver.sigma.toString();
        inputAlpha.text = solver.alpha.toString();
        inputBeta.text = solver.beta.toString();
        inputGamma.text = solver.gamma.toString();
        inputA.text = solver.paramA.toString();
        inputB.text = solver.paramB.toString();
        inputC.text = solver.paramC.toString();
        inputNInner.text = solver.nInner.toString();
        inputNLeft.text = solver.nLeft.toString();
        inputNRight.text = solver.nRight.toString();
        inputBoundLeft.text = solver.boundLeft.toString();
        inputBoundRight.text = solver.boundRight.toString();

        // Init stepwise segments
        segmentsModel.clear();
        let segs = solver.stepwiseSegments;
        for (let i = 0; i < segs.length; i++) {
            segmentsModel.append({
                "startX": segs[i].startX.toString(), 
                "endX": segs[i].endX.toString(), 
                "eps": segs[i].eps.toString(), 
                "sigma": segs[i].sigma.toString()
            });
        }
    }

    ScrollView {
        anchors.fill: parent
        anchors.margins: 15
        clip: true

        ColumnLayout {
            width: root.width - 30
            spacing: 15

            Label { text: "Профиль среды:"; color: "#333333"; font.bold: true }
            ComboBox {
                id: profileCombo
                Layout.fillWidth: true
                model: ["Constant", "Linear", "Gaussian", "Stepwise"]
                palette.text: "#333333"
                palette.buttonText: "#333333"
                palette.window: "#ffffff"
                palette.base: "#ffffff"
                palette.button: "#f0f0f0"
            }

            GridLayout {
                columns: 2
                Layout.fillWidth: true
                rowSpacing: 10
                columnSpacing: 10

                Label { text: "Частота (Гц):"; color: "#555555" }
                TextField { 
                    id: inputFrequency; Layout.fillWidth: true; color: "#333333"
                    validator: DoubleValidator{locale: "C"; bottom: 1e-15}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "Базовая ε:"; color: "#555555"; visible: profileCombo.currentIndex !== 3 }
                TextField { 
                    id: inputEps; Layout.fillWidth: true; visible: profileCombo.currentIndex !== 3; color: "#333333"
                    validator: DoubleValidator{locale: "C"}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "Базовая Sigma (σ, См/м):"; color: "#555555"; visible: profileCombo.currentIndex !== 3 }
                TextField { 
                    id: inputSigma; Layout.fillWidth: true; visible: profileCombo.currentIndex !== 3; color: "#333333"
                    validator: DoubleValidator{locale: "C"; bottom: 0.0}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }
                
                Label { text: "Alpha:"; color: "#555555"; visible: profileCombo.currentIndex === 1 }
                TextField { 
                    id: inputAlpha; Layout.fillWidth: true; visible: profileCombo.currentIndex === 1; color: "#333333"
                    validator: DoubleValidator{locale: "C"}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "Beta:"; color: "#555555"; visible: profileCombo.currentIndex === 2 }
                TextField { 
                    id: inputBeta; Layout.fillWidth: true; visible: profileCombo.currentIndex === 2; color: "#333333"
                    validator: DoubleValidator{locale: "C"}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "Gamma (м⁻²):"; color: "#555555"; visible: profileCombo.currentIndex === 2 }
                TextField { 
                    id: inputGamma; Layout.fillWidth: true; visible: profileCombo.currentIndex === 2; color: "#333333"
                    validator: DoubleValidator{locale: "C"}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }
            }

            // Stepwise Dynamic list
            ColumnLayout {
                visible: profileCombo.currentIndex === 3
                Layout.fillWidth: true
                spacing: 5

                Label { text: "Участки (Stepwise):"; color: "#333333"; font.bold: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Label { text: "X нач. (м)"; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#555555" }
                    Label { text: "X кон. (м)"; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#555555" }
                    Label { text: "ε"; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#555555" }
                    Label { text: "σ (См/м)"; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#555555" }
                    Item { Layout.preferredWidth: 40 }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Repeater {
                        model: segmentsModel
                        delegate: RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            TextField { placeholderText: "x start"; text: model.startX; onTextChanged: model.startX = text; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#333333"; background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } }
                            TextField { placeholderText: "x end"; text: model.endX; onTextChanged: model.endX = text; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#333333"; background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } }
                            TextField { placeholderText: "ε"; text: model.eps; onTextChanged: model.eps = text; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#333333"; background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } }
                            TextField { placeholderText: "σ"; text: model.sigma; onTextChanged: model.sigma = text; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#333333"; background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } }
                            Button {
                                text: "X"
                                Layout.preferredWidth: 40
                                onClicked: segmentsModel.remove(index)
                                background: Rectangle { color: "#ffccd5"; border.color: "#ff4d6d"; radius: 2 }
                                contentItem: Text { text: "X"; color: "#c9184a"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                            }
                        }
                    }
                }
                Button {
                    text: "+ Добавить участок"
                    onClicked: segmentsModel.append({"startX": "-0.5", "endX": "0.5", "eps": "2.0", "sigma": "0.0"})
                    background: Rectangle { color: "#e3f2fd"; border.color: "#90caf9"; radius: 4 }
                    contentItem: Text { text: parent.text; color: "#1565c0"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: "#e0e0e0" }

            Label { text: "Геометрия и сетка:"; color: "#333333"; font.bold: true }
            GridLayout {
                columns: 2
                Layout.fillWidth: true
                rowSpacing: 10
                columnSpacing: 10

                Label { text: "A (Слой начало, м):"; color: "#555555" }
                TextField { 
                    id: inputA; Layout.fillWidth: true; color: "#333333"
                    validator: DoubleValidator{locale: "C"}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "B (Слой конец, м):"; color: "#555555" }
                TextField { 
                    id: inputB; Layout.fillWidth: true; color: "#333333"
                    validator: DoubleValidator{locale: "C"}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "C (Источник, м):"; color: "#555555" }
                TextField { 
                    id: inputC; Layout.fillWidth: true; color: "#333333"
                    validator: DoubleValidator{locale: "C"}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "Точек в слое (nInner):"; color: "#555555" }
                TextField { 
                    id: inputNInner; Layout.fillWidth: true; color: "#333333"
                    validator: IntValidator{bottom: 1}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "Слева (nLeft):"; color: "#555555" }
                TextField { 
                    id: inputNLeft; Layout.fillWidth: true; color: "#333333"
                    validator: IntValidator{bottom: 1}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "Справа (nRight):"; color: "#555555" }
                TextField { 
                    id: inputNRight; Layout.fillWidth: true; color: "#333333"
                    validator: IntValidator{bottom: 1}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "Граница слева (м):"; color: "#555555" }
                TextField { 
                    id: inputBoundLeft; Layout.fillWidth: true; color: "#333333"
                    validator: DoubleValidator{locale: "C"}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }

                Label { text: "Граница справа (м):"; color: "#555555" }
                TextField { 
                    id: inputBoundRight; Layout.fillWidth: true; color: "#333333"
                    validator: DoubleValidator{locale: "C"}
                    background: Rectangle { border.color: "#cccccc"; radius: 2; color: "white" } 
                }
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button {
                    text: "Применить и закрыть"
                    font.bold: true
                    onClicked: {
                        solver.profile = profileCombo.currentIndex;
                        if (inputFrequency.text) solver.omega = parseFloat(inputFrequency.text) * 2 * Math.PI;
                        if (inputEps.text) solver.eps = parseFloat(inputEps.text);
                        if (inputSigma.text) solver.sigma = parseFloat(inputSigma.text);
                        if (inputAlpha.text) solver.alpha = parseFloat(inputAlpha.text);
                        if (inputBeta.text) solver.beta = parseFloat(inputBeta.text);
                        if (inputGamma.text) solver.gamma = parseFloat(inputGamma.text);
                        if (inputA.text) solver.paramA = parseFloat(inputA.text);
                        if (inputB.text) solver.paramB = parseFloat(inputB.text);
                        if (inputC.text) solver.paramC = parseFloat(inputC.text);
                        if (inputNInner.text) solver.nInner = parseInt(inputNInner.text);
                        if (inputNLeft.text) solver.nLeft = parseInt(inputNLeft.text);
                        if (inputNRight.text) solver.nRight = parseInt(inputNRight.text);
                        if (inputBoundLeft.text) solver.boundLeft = parseFloat(inputBoundLeft.text);
                        if (inputBoundRight.text) solver.boundRight = parseFloat(inputBoundRight.text);

                        // Save stepwise segments
                        let arr = [];
                        for(let i = 0; i < segmentsModel.count; i++) {
                            let item = segmentsModel.get(i);
                            arr.push({
                                "startX": parseFloat(item.startX),
                                "endX": parseFloat(item.endX),
                                "eps": parseFloat(item.eps),
                                "sigma": parseFloat(item.sigma)
                            });
                        }
                        solver.stepwiseSegments = arr;

                        if (applyCallback) applyCallback();
                        root.close();
                    }
                    background: Rectangle {
                        color: parent.down ? "#005a9e" : (parent.hovered ? "#0078d7" : "#005fb8")
                        radius: 4
                    }
                    contentItem: Text {
                        text: parent.text
                        font: parent.font
                        color: "white"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}
