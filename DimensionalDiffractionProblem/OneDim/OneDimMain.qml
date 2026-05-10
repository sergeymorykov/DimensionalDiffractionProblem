import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtCharts
import OneDimensionalDiffractionProblem 1.0

ApplicationWindow {
    id: mainWindow
    visible: true
    width: 1280
    height: 800
    title: "One-Dimensional Diffraction Problem"
    color: "#ffffff"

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

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            spacing: 5
            
            ToolButton {
                text: "Обновить расчет"
                onClicked: {
                    axisXField.min = solver.boundLeft
                    axisXField.max = solver.boundRight
                    axisXEnergy.min = solver.boundLeft
                    axisXEnergy.max = solver.boundRight
                    solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                }
            }
            
            ToolSeparator {}

            ToolButton {
                text: "Геометрия и сетка"
                onClicked: {
                    paramsDialog.currentIndex = 0;
                    paramsDialog.show();
                }
            }

            ToolButton {
                text: "Среда и физика"
                onClicked: {
                    paramsDialog.currentIndex = 1;
                    paramsDialog.show();
                }
            }
            
            ToolSeparator {}
            
            Label { text: "Отображение поля:" }
            ComboBox {
                id: displayModeCombo
                model: ["Модуль |u(x)|", "Дейст. часть Re(u)", "Мнимая часть Im(u)"]
                onCurrentIndexChanged: {
                    if (typeof solver !== "undefined" && typeof seriesNumU !== "undefined") {
                        solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                    }
                }
            }

            Label { text: "Энергия:" }
            ComboBox {
                id: displayModeWCombo
                model: ["Модуль |w(x)|", "Дейст. часть Re(w)", "Мнимая часть Im(w)"]
                onCurrentIndexChanged: {
                    if (typeof solver !== "undefined" && typeof seriesNumW !== "undefined") {
                        solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                    }
                }
            }
            
            ToolSeparator {}
            
            CheckBox {
                id: showExtremaCheck
                text: "Экстремумы"
                checked: true
            }

            Item { Layout.fillWidth: true }
            
            Label {
                text: Math.abs(solver.residual) < 5e-3 ? "✅ Баланс энергии" : "❌ Ошибка баланса"
                Layout.rightMargin: 10
            }
        }
    }

    Rectangle {
        anchors.fill: parent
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
                
                ValueAxis { id: axisXField; titleText: "x, м"; labelsColor: "#333333"; gridLineColor: "#e0e0e0"; color: "#333333" }
                ValueAxis { id: axisYField; labelsColor: "#333333"; gridLineColor: "#e0e0e0"; color: "#333333" }
                ValueAxis { id: axisYK; labelsColor: "#333333"; gridLineColor: "#f0f0f0"; color: "#333333" }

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
                
                ValueAxis { id: axisXEnergy; titleText: "x, м"; labelsColor: "#333333"; gridLineColor: "#e0e0e0"; color: "#333333" }
                ValueAxis { id: axisYEnergy; labelsColor: "#333333"; gridLineColor: "#e0e0e0"; color: "#333333" }
                ValueAxis { id: axisYP; labelsColor: "#333333"; gridLineColor: "#f0f0f0"; color: "#333333" }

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
