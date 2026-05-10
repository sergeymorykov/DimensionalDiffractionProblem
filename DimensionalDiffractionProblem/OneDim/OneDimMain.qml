import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtCharts
import OneDimensionalDiffractionProblem 1.0

Window {
    id: mainWindow
    visible: true
    width: 1280
    height: 800
    title: "One-Dimensional Diffraction Problem"
    color: "#f8f9fa" // Soft light background

    // Explicitly set a light palette for the whole window
    palette.window: "#f8f9fa"
    palette.windowText: "#212529"
    palette.base: "#ffffff"
    palette.text: "#212529"
    palette.button: "#ffffff"
    palette.buttonText: "#212529"
    palette.highlight: "#0d6efd"
    palette.highlightedText: "#ffffff"

    DiffractionSolver {
        id: solver
        displayMode: displayModeCombo.currentIndex
        displayModeW: displayModeWCombo.currentIndex
    }

    OneDimParametersDialog {
        id: paramsDialog
        solver: solver
            applyCallback: function() {
                axisXField.min = solver.boundLeft
                axisXField.max = solver.boundRight
                axisXEnergy.min = solver.boundLeft
                axisXEnergy.max = solver.boundRight
                solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
            }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Sidebar
        Rectangle {
            Layout.preferredWidth: 320
            Layout.fillHeight: true
            color: "#ffffff"
            border.color: "#dee2e6"
            border.width: 1

            ScrollView {
                anchors.fill: parent
                anchors.margins: 15
                clip: true

                ColumnLayout {
                    width: parent.width
                    spacing: 12

                    Text {
                        text: "Параметры задачи"
                        font.pixelSize: 18
                        font.bold: true
                        color: "#333333"
                    }

                    Button {
                        text: "Изменить параметры"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        font.bold: true
                        onClicked: {
                            paramsDialog.show()
                        }
                        background: Rectangle {
                            color: "#005fb8"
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

                    Button {
                        id: calcButton
                        text: "Обновить графики"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        font.bold: true
                        onClicked: {
                            axisXField.min = solver.boundLeft
                            axisXField.max = solver.boundRight
                            axisXEnergy.min = solver.boundLeft
                            axisXEnergy.max = solver.boundRight
                            solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                        }
                        background: Rectangle {
                            color: calcButton.down ? "#0b5ed7" : (calcButton.hovered ? "#0078d7" : "#0d6efd")
                            radius: 8
                            // Simple shadow-like border
                            border.color: calcButton.hovered ? "#0a58ca" : "transparent"
                        }
                        contentItem: Text {
                            text: calcButton.text
                            font: calcButton.font
                            color: "white"
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    CheckBox {
                        id: showExtremaCheck
                        text: "Показывать экстремумы"
                        checked: true
                        palette.text: "#495057"
                        Layout.fillWidth: true
                    }

                    Item { Layout.preferredHeight: 10 }

                    Label {
                        text: "Отображение поля u(x):"
                        color: "#495057"
                        font.pixelSize: 13
                        font.bold: true
                    }
                    ComboBox {
                        id: displayModeCombo
                        Layout.fillWidth: true
                        model: ["Модуль |u(x)|", "Дейст. часть Re(u)", "Мнимая часть Im(u)"]
                        palette.text: "#212529"
                        palette.base: "#ffffff"
                        palette.window: "#ffffff"
                        onCurrentIndexChanged: {
                            if (typeof solver !== "undefined" && typeof seriesNumU !== "undefined") {
                                solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                            }
                        }
                    }

                    Label {
                        text: "Отображение плотности энергии w(x):"
                        color: "#495057"
                        font.pixelSize: 13
                        font.bold: true
                    }
                    ComboBox {
                        id: displayModeWCombo
                        Layout.fillWidth: true
                        model: ["Модуль |w(x)|", "Дейст. часть Re(w)", "Мнимая часть Im(w)"]
                        palette.text: "#212529"
                        palette.base: "#ffffff"
                        palette.window: "#ffffff"
                        onCurrentIndexChanged: {
                            if (typeof solver !== "undefined" && typeof seriesNumW !== "undefined") {
                                solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                            }
                        }
                    }

                    Label {
                        text: "Отображение профиля k(x):"
                        color: "#495057"
                        font.pixelSize: 13
                        font.bold: true
                    }
                    ComboBox {
                        id: displayModeKCombo
                        Layout.fillWidth: true
                        model: ["Модуль |k(x)|", "Дейст. часть Re(k)", "Мнимая часть Im(k)", "Скрыть"]
                        palette.text: "#212529"
                        palette.base: "#ffffff"
                        palette.window: "#ffffff"
                        onCurrentIndexChanged: {
                            seriesNumK.visible = (currentIndex !== 3)
                            if (typeof solver !== "undefined" && typeof seriesNumK !== "undefined") {
                                if (currentIndex !== 3) solver.displayModeK = currentIndex;
                                solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                            }
                        }
                    }

                    Label {
                        text: "Отображение поглощения P(x):"
                        color: "#495057"
                        font.pixelSize: 13
                        font.bold: true
                    }
                    ComboBox {
                        id: displayModePCombo
                        Layout.fillWidth: true
                        model: ["Модуль |P(x)|", "Дейст. часть Re(P)", "Мнимая часть Im(P)", "Скрыть"]
                        palette.text: "#212529"
                        palette.base: "#ffffff"
                        palette.window: "#ffffff"
                        onCurrentIndexChanged: {
                            seriesNumP.visible = (currentIndex !== 3)
                            if (typeof solver !== "undefined" && typeof seriesNumP !== "undefined") {
                                if (currentIndex !== 3) solver.displayModeP = currentIndex;
                                solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                            }
                        }
                    }

                    Item { Layout.preferredHeight: 15 }

                    Label { text: "Результаты вычислений:"; color: "#333333"; font.bold: true }
                    Label { text: "Отражение |A|²: " + solver.reflection.toExponential(4); color: "#333333" }
                    Label { text: "Прохождение |B|²: " + solver.transmission.toExponential(4); color: "#333333" }
                    Label { text: "Потери энергии P: " + solver.powerLoss.toExponential(4); color: "#333333" }
                    Label { text: "Невязка δ: " + solver.residual.toExponential(4); color: Math.abs(solver.residual) < 5e-3 ? "#2e7d32" : "#d32f2f" }
                    Label {
                        text: Math.abs(solver.residual) < 5e-3 ? "✅ Баланс энергии" : "❌ Ошибка баланса"
                        color: Math.abs(solver.residual) < 5e-3 ? "#2e7d32" : "#d32f2f"
                        font.bold: true
                    }

                    Item { Layout.preferredHeight: 10 }

                    Label { text: "Ошибки (числ. vs аналит.):"; color: "#333333"; font.bold: true; visible: solver.hasAnalytic }
                    Label { text: "Max Err |u(x)|: " + solver.maxErrorU.toExponential(4); color: "#d32f2f"; visible: solver.hasAnalytic }
                    Label { text: "Avg Err |u(x)|: " + solver.averageErrorU.toExponential(4); color: "#d32f2f"; visible: solver.hasAnalytic }
                    Label { text: "Max Err w(x): " + solver.maxErrorW.toExponential(4); color: "#d32f2f"; visible: solver.hasAnalytic }
                    Label { text: "Avg Err w(x): " + solver.averageErrorW.toExponential(4); color: "#d32f2f"; visible: solver.hasAnalytic }
                }
            }
        }

        // Charts Area
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "#f8f9fa"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 10

                ChartView {
                    id: chartField
                    title: "Поле u(x) и Профиль среды k(x)"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    backgroundColor: "#ffffff"
                    plotAreaColor: "#ffffff"
                    legend.labelColor: "#495057"
                    legend.alignment: Qt.AlignBottom
                    theme: ChartView.ChartThemeLight
                    antialiasing: true
                    
                    ValueAxis { id: axisXField; titleText: "<font color='#333333'>x, м</font>"; labelsColor: "#333333"; gridLineColor: "#e0e0e0"; color: "#333333" }
                    ValueAxis { 
                        id: axisYField
                        labelsColor: "#333333"
                        gridLineColor: "#e0e0e0"
                        color: "#333333"
                    }
                    ValueAxis {
                        id: axisYK
                        labelsColor: "#333333"
                        gridLineColor: "#f0f0f0"
                        color: "#333333"
                    }

                    Text {
                        text: {
                            if (solver.displayMode === 0) return "|u(x)|, м";
                            if (solver.displayMode === 1) return "Re(u), м";
                            return "Im(u), м";
                        }
                        color: "#333333"
                        font.pixelSize: 12
                        font.bold: true
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.leftMargin: 15
                        anchors.topMargin: 15
                    }

                    Text {
                        text: {
                             if (solver.displayModeK === 0) return "|k(x)|, м⁻¹";
                             if (solver.displayModeK === 1) return "Re(k), м⁻¹";
                             return "Im(k), м⁻¹";
                        }
                        color: "#333333"
                        font.pixelSize: 12
                        font.bold: true
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.rightMargin: 15
                        anchors.topMargin: 15
                    }

                    LineSeries {
                        id: seriesNumU
                        name: "u(x) Числ."
                        color: "#0d6efd"
                        width: 2
                        axisX: axisXField; axisY: axisYField
                        onHovered: (point, state) => showTooltip(chartField, this, point, state)
                    }
                    LineSeries {
                        id: seriesExactU
                        name: "u(x) Аналит."
                        color: "#0a58ca"
                        width: 2
                        style: Qt.DashLine
                        axisX: axisXField; axisY: axisYField
                        visible: solver.hasAnalytic
                        onHovered: (point, state) => showTooltip(chartField, this, point, state)
                    }
                    ScatterSeries {
                        id: seriesExtremaU
                        name: "u(x) Экстремумы"
                        color: "#000000"
                        markerSize: 8
                        axisX: axisXField; axisY: axisYField
                        visible: showExtremaCheck.checked
                        borderColor: "white"
                        borderWidth: 2
                        onHovered: (point, state) => showTooltip(chartField, this, point, state, "u(x) ЭКСТРЕМУМ")
                    }
                    LineSeries {
                        id: seriesNumK
                        name: "k(x) Профиль"
                        color: "#6c757d"
                        width: 2
                        axisX: axisXField; axisYRight: axisYK
                        onHovered: (point, state) => showTooltip(chartField, this, point, state, "k(x)")
                    }
                }

                ChartView {
                    id: chartEnergy
                    title: "Плотность энергии w(x) и Поглощение P(x)"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    backgroundColor: "#ffffff"
                    plotAreaColor: "#ffffff"
                    legend.labelColor: "#495057"
                    legend.alignment: Qt.AlignBottom
                    theme: ChartView.ChartThemeLight
                    antialiasing: true
                    
                    ValueAxis { id: axisXEnergy; titleText: "<font color='#333333'>x, м</font>"; labelsColor: "#333333"; gridLineColor: "#e0e0e0"; color: "#333333" }
                    ValueAxis { 
                        id: axisYEnergy
                        labelsColor: "#333333"
                        gridLineColor: "#e0e0e0"
                        color: "#333333"
                    }
                    ValueAxis {
                        id: axisYP
                        labelsColor: "#333333"
                        gridLineColor: "#f0f0f0"
                        color: "#333333"
                    }

                    Text {
                        text: {
                            if (solver.displayModeW === 1) return "Re(w), м²";
                            if (solver.displayModeW === 2) return "Im(w), м²";
                            return "|w(x)|, м²";
                        }
                        color: "#333333"
                        font.pixelSize: 12
                        font.bold: true
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.leftMargin: 15
                        anchors.topMargin: 15
                    }

                    Text {
                        text: {
                            if (displayModePCombo.currentIndex === 1) return "Re(P), м²";
                            if (displayModePCombo.currentIndex === 2) return "Im(P), м²";
                            return "|P(x)|, м²";
                        }
                        color: "#333333"
                        font.pixelSize: 12
                        font.bold: true
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.rightMargin: 15
                        anchors.topMargin: 15
                    }

                    LineSeries {
                        id: seriesNumW
                        name: "w(x) Плотность"
                        color: "#198754"
                        width: 2
                        axisX: axisXEnergy; axisY: axisYEnergy
                        onHovered: (point, state) => showTooltip(chartEnergy, this, point, state)
                    }
                    LineSeries {
                        id: seriesExactW
                        name: "w(x) Аналит."
                        color: "#146c43"
                        width: 2
                        style: Qt.DashLine
                        axisX: axisXEnergy; axisY: axisYEnergy
                        visible: solver.hasAnalytic
                        onHovered: (point, state) => showTooltip(chartEnergy, this, point, state)
                    }
                    ScatterSeries {
                        id: seriesExtremaW
                        name: "w(x) Экстремумы"
                        color: "#198754"
                        markerSize: 8
                        axisX: axisXEnergy; axisY: axisYEnergy
                        visible: showExtremaCheck.checked
                        borderColor: "white"
                        borderWidth: 2
                        onHovered: (point, state) => showTooltip(chartEnergy, this, point, state, "w(x) ЭКСТРЕМУМ")
                    }
                    LineSeries {
                        id: seriesNumP
                        name: "P(x) Поглощение"
                        color: "#dc3545"
                        width: 2
                        axisX: axisXEnergy; axisYRight: axisYP
                        onHovered: (point, state) => showTooltip(chartEnergy, this, point, state, "P(x)")
                    }
                }
            }
        }
    }
    
    Connections {
        target: solver
        function onResultsComputed() {
            let maxU = -1e9, minU = 1e9
            for(let i=0; i<seriesNumU.count; ++i) { 
                maxU = Math.max(maxU, seriesNumU.at(i).y)
                minU = Math.min(minU, seriesNumU.at(i).y)
            }
            if (minU === 1e9) minU = 0; if (maxU === -1e9) maxU = 1;
            let diffU = maxU - minU; if (diffU === 0) diffU = 1.0;
            if (solver.displayMode === 0) { axisYField.min = 0; axisYField.max = maxU > 0 ? maxU * 1.1 : 1.0; }
            else { let marginU = diffU * 0.1; axisYField.min = minU - marginU; axisYField.max = maxU + marginU; }

            let maxK = 0, minK = 0; 
            for(let i=0; i<seriesNumK.count; ++i) { 
                maxK = Math.max(maxK, seriesNumK.at(i).y)
                minK = Math.min(minK, seriesNumK.at(i).y)
            }
            if (solver.displayModeK === 0) { axisYK.min = 0; axisYK.max = maxK > 0 ? maxK * 1.1 : 1.0; }
            else { let mK = Math.max(Math.abs(maxK), Math.abs(minK)) * 1.1; axisYK.min = -mK; axisYK.max = mK; }

            let maxW = -1e9, minW = 1e9;
            for(let i=0; i<seriesNumW.count; ++i) { 
                maxW = Math.max(maxW, seriesNumW.at(i).y)
                minW = Math.min(minW, seriesNumW.at(i).y)
            }
            if (minW === 1e9) minW = 0; if (maxW === -1e9) maxW = 1;
            let diffW = maxW - minW; if (diffW === 0) diffW = 1.0;
            if (solver.displayModeW === 0) { axisYEnergy.min = 0; axisYEnergy.max = maxW > 0 ? maxW * 1.1 : 1.0; }
            else { let marginW = diffW * 0.1; axisYEnergy.min = minW - marginW; axisYEnergy.max = maxW + marginW; }

            let maxP = -1e9, minP = 1e9;
            for(let i=0; i<seriesNumP.count; ++i) { 
                maxP = Math.max(maxP, seriesNumP.at(i).y)
                minP = Math.min(minP, seriesNumP.at(i).y)
            }
            if (minP === 1e9) minP = 0; if (maxP === -1e9) maxP = 1;
            let diffP = maxP - minP; if (diffP === 0) diffP = 1.0;
            let marginP = diffP * 0.1; 
            axisYP.min = minP - marginP; 
            axisYP.max = maxP + marginP;
        }
        function onCalculationError(msg) { console.error("Error:", msg) }
    }
    
    function showTooltip(chart, series, point, state, label = "") {
        if (state) {
            let pos = chart.mapToPosition(point, series);
            let scenePos = chart.mapToItem(mainWindow.contentItem, pos.x, pos.y);
            let targetX = scenePos.x + 10;
            let targetY = scenePos.y - tooltipRect.height - 10;
            if (targetX + tooltipRect.width > mainWindow.width) targetX = scenePos.x - tooltipRect.width - 10;
            if (targetY < 0) targetY = scenePos.y + 20;
            tooltipRect.x = targetX; tooltipRect.y = targetY;
            let txt = (label !== "" ? "<b>" + label + "</b><br/>" : "");
            txt += "x: " + point.x.toPrecision(6) + "<br/>y: " + point.y.toPrecision(6);
            tooltipText.text = txt; tooltipRect.visible = true;
        } else { tooltipRect.visible = false; }
    }

    Rectangle {
        id: tooltipRect
        visible: false
        z: 100
        width: 130
        height: implicitHeight
        implicitHeight: tooltipColumn.height + 20
        color: "#ffffff"
        opacity: 1.0
        radius: 6
        border.color: "#dddddd"
        border.width: 1

        Column {
            id: tooltipColumn
            anchors.centerIn: parent
            spacing: 2
            Text {
                id: tooltipText
                color: "#333333"
                font.pixelSize: 11
                font.family: "Segoe UI, Arial"
                textFormat: Text.RichText
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    Component.onCompleted: {
        axisXField.min = solver.boundLeft
        axisXField.max = solver.boundRight
        axisXEnergy.min = solver.boundLeft
        axisXEnergy.max = solver.boundRight
        solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
    }
}
