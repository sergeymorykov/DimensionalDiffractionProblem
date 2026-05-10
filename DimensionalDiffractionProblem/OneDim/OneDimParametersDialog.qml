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
    property alias currentIndex: tabBar.currentIndex

    ListModel {
        id: segmentsModel
    }

    Component.onCompleted: {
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

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        TabBar {
            id: tabBar
            Layout.fillWidth: true
            
            TabButton {
                text: "Геометрия и сетка"
            }
            TabButton {
                text: "Среда и физика"
            }
        }

        StackLayout {
            currentIndex: tabBar.currentIndex
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Вкладка 1: Геометрия и сетка
            ScrollView {
                clip: true
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth
                
                ColumnLayout {
                    width: parent.width
                    anchors.margins: 15
                    spacing: 15

                    GridLayout {
                        columns: 2
                        Layout.fillWidth: true
                        Layout.margins: 15
                        rowSpacing: 10
                        columnSpacing: 10

                        Label { text: "Граница слева (м):"; color: "#333333" }
                        TextField { 
                            id: inputBoundLeft
                            Layout.fillWidth: true
                            validator: DoubleValidator{locale: "C"} 
                        }

                        Label { text: "Граница справа (м):"; color: "#333333" }
                        TextField { 
                            id: inputBoundRight
                            Layout.fillWidth: true
                            validator: DoubleValidator{locale: "C"} 
                        }

                        Label { text: "A (Слой начало, м):"; color: "#333333" }
                        TextField { 
                            id: inputA
                            Layout.fillWidth: true
                            validator: DoubleValidator{locale: "C"} 
                        }

                        Label { text: "B (Слой конец, м):"; color: "#333333" }
                        TextField { 
                            id: inputB
                            Layout.fillWidth: true
                            validator: DoubleValidator{locale: "C"} 
                        }

                        Label { text: "C (Источник, м):"; color: "#333333" }
                        TextField { 
                            id: inputC
                            Layout.fillWidth: true
                            validator: DoubleValidator{locale: "C"} 
                        }

                        Label { text: "Точек в слое (nInner):"; color: "#333333" }
                        TextField { 
                            id: inputNInner
                            Layout.fillWidth: true
                            validator: IntValidator{bottom: 1} 
                        }

                        Label { text: "Слева (nLeft):"; color: "#333333" }
                        TextField { 
                            id: inputNLeft
                            Layout.fillWidth: true
                            validator: IntValidator{bottom: 1} 
                        }

                        Label { text: "Справа (nRight):"; color: "#333333" }
                        TextField { 
                            id: inputNRight
                            Layout.fillWidth: true
                            validator: IntValidator{bottom: 1} 
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
            }

            // Вкладка 2: Среда и физика
            ScrollView {
                clip: true
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth
                
                ColumnLayout {
                    width: parent.width
                    anchors.margins: 15
                    spacing: 15

                    GridLayout {
                        columns: 2
                        Layout.fillWidth: true
                        Layout.margins: 15
                        rowSpacing: 10
                        columnSpacing: 10

                        Label { text: "Профиль среды:"; color: "#333333" }
                        ComboBox {
                            id: profileCombo
                            Layout.fillWidth: true
                            model: ["Constant", "Linear", "Gaussian", "Stepwise"]
                        }

                        Label { text: "Частота (Гц):"; color: "#333333" }
                        TextField { 
                            id: inputFrequency
                            Layout.fillWidth: true
                            validator: DoubleValidator{locale: "C"; bottom: 1e-15} 
                        }

                        Label { text: "Базовая ε:"; color: "#333333"; visible: profileCombo.currentIndex !== 3 }
                        TextField { 
                            id: inputEps
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex !== 3
                            validator: DoubleValidator{locale: "C"} 
                        }

                        Label { text: "Базовая Sigma (σ, См/м):"; color: "#333333"; visible: profileCombo.currentIndex !== 3 }
                        TextField { 
                            id: inputSigma
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex !== 3
                            validator: DoubleValidator{locale: "C"; bottom: 0.0} 
                        }
                        
                        Label { text: "Alpha:"; color: "#333333"; visible: profileCombo.currentIndex === 1 }
                        TextField { 
                            id: inputAlpha
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex === 1
                            validator: DoubleValidator{locale: "C"} 
                        }

                        Label { text: "Beta:"; color: "#333333"; visible: profileCombo.currentIndex === 2 }
                        TextField { 
                            id: inputBeta
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex === 2
                            validator: DoubleValidator{locale: "C"} 
                        }

                        Label { text: "Gamma (м⁻²):"; color: "#333333"; visible: profileCombo.currentIndex === 2 }
                        TextField { 
                            id: inputGamma
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex === 2
                            validator: DoubleValidator{locale: "C"} 
                        }
                    }

                    ColumnLayout {
                        visible: profileCombo.currentIndex === 3
                        Layout.fillWidth: true
                        Layout.margins: 15
                        spacing: 5

                        Label { text: "Участки (Stepwise):"; color: "#333333"; font.bold: true }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Label { text: "X нач."; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#555555" }
                            Label { text: "X кон."; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#555555" }
                            Label { text: "ε"; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#555555" }
                            Label { text: "σ"; Layout.fillWidth: true; Layout.minimumWidth: 50; color: "#555555" }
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
                                    TextField { 
                                        text: model.startX
                                        onTextChanged: model.startX = text
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 50 
                                    }
                                    TextField { 
                                        text: model.endX
                                        onTextChanged: model.endX = text
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 50 
                                    }
                                    TextField { 
                                        text: model.eps
                                        onTextChanged: model.eps = text
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 50 
                                    }
                                    TextField { 
                                        text: model.sigma
                                        onTextChanged: model.sigma = text
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 50 
                                    }
                                    Button {
                                        text: "X"
                                        Layout.preferredWidth: 40
                                        onClicked: segmentsModel.remove(index)
                                    }
                                }
                            }
                        }
                        Button {
                            text: "Добавить участок"
                            onClicked: segmentsModel.append({"startX": "-0.5", "endX": "0.5", "eps": "2.0", "sigma": "0.0"})
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }

        // Кнопка применения
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 15
            Item { Layout.fillWidth: true }
            Button {
                text: "Применить и закрыть"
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
            }
        }
    }
}
