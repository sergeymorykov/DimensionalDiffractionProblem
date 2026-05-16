import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtCharts
import OneDimensionalDiffractionProblem 1.0

ApplicationWindow {
    id: mainWindow
    visible: true
    visibility: Window.Maximized
    width: 1280
    height: 800
    title: "One-Dimensional Diffraction Problem"
    color: "#ffffff"

    property bool hasCalculated: false

    // Видимость серий на графиках (управляется из меню «Настройки отображения»)
    property bool showFieldU:      true
    property bool showProfileK:    true
    property bool showEnergyW:     true
    property bool showAbsorptionP: true

    DiffractionSolver {
        id: solver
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
            hasCalculated = true
        }
    }

    Dialog {
        id: errorsDialog
        title: "Метрики погрешности"
        standardButtons: Dialog.Close
        x: Math.round((mainWindow.width - width) / 2)
        y: Math.round((mainWindow.height - height) / 2)
        width: 480

        ColumnLayout {
            spacing: 10
            anchors.fill: parent

            Label {
                text: "Сравнение численного и аналитического решений"
                font.bold: true
                font.pixelSize: 14
            }

            Label {
                text: "Сетка n_inner = " + solver.nInner +
                      "   (всего узлов: " + (solver.nLeft + solver.nInner + solver.nRight) + ")"
                color: "#666"
            }

            Label { text: "Поле u(x):"; font.bold: true; Layout.topMargin: 6 }
            GridLayout {
                columns: 2
                columnSpacing: 15
                rowSpacing: 4
                Layout.leftMargin: 10

                Label { text: "Максимум ‖u_num − u_ex‖∞:" }
                Label { text: solver.maxErrorU.toExponential(4); color: "#d32f2f" }

                Label { text: "Среднее |u_num − u_ex|:" }
                Label { text: solver.averageErrorU.toExponential(4); color: "#d32f2f" }

                Label { text: "L² ‖u_num − u_ex‖₂:" }
                Label { text: solver.l2ErrorU.toExponential(4); color: "#d32f2f" }

                Label { text: "Относительная L²:" }
                Label { text: solver.relativeErrorU.toExponential(4); color: "#d32f2f" }
            }

            Label { text: "Плотность энергии w(x):"; font.bold: true; Layout.topMargin: 8 }
            GridLayout {
                columns: 2
                columnSpacing: 15
                rowSpacing: 4
                Layout.leftMargin: 10

                Label { text: "Максимум ‖w_num − w_ex‖∞:" }
                Label { text: solver.maxErrorW.toExponential(4); color: "#d32f2f" }

                Label { text: "Среднее |w_num − w_ex|:" }
                Label { text: solver.averageErrorW.toExponential(4); color: "#d32f2f" }

                Label { text: "L² ‖w_num − w_ex‖₂:" }
                Label { text: solver.l2ErrorW.toExponential(4); color: "#d32f2f" }

                Label { text: "Относительная L²:" }
                Label { text: solver.relativeErrorW.toExponential(4); color: "#d32f2f" }
            }

            Label { text: "Закон сохранения энергии:"; font.bold: true; Layout.topMargin: 8 }
            GridLayout {
                columns: 2
                columnSpacing: 15
                rowSpacing: 4
                Layout.leftMargin: 10

                Label { text: "Коэффициент отражения R:" }
                Label { text: solver.reflection.toExponential(4) }

                Label { text: "Коэффициент прохождения T:" }
                Label { text: solver.transmission.toExponential(4) }

                Label { text: "Поглощённая мощность P:" }
                Label { text: solver.powerLoss.toExponential(4) }

                Label { text: "|1 − R − T − P| (невязка):" }
                Label {
                    text: solver.residual.toExponential(4)
                    color: solver.energyConserved ? "#2e7d32" : "#d32f2f"
                    font.bold: true
                }
            }

            Item { Layout.fillHeight: true }
        }
    }

    OneDimConvergencePlotDialog {
        id: convergenceDialog
        solver: solver
    }

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            spacing: 5
            
            ToolButton {
                text: hasCalculated ? "Обновить расчет" : "Расчет"
                onClicked: {
                    axisXField.min = solver.boundLeft
                    axisXField.max = solver.boundRight
                    axisXEnergy.min = solver.boundLeft
                    axisXEnergy.max = solver.boundRight
                    solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                    hasCalculated = true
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

            ToolButton {
                text: "Настройки отображения ▼"
                onClicked: displayMenu.open()
                Menu {
                    id: displayMenu
                    y: parent.height
                    width: 260
                    
                    Menu {
                        title: "Поле u(x)"
                        width: 250
                        MenuItem { 
                            text: "Модуль |u(x)|"; checkable: true; checked: solver.displayMode === 0
                            onTriggered: { solver.displayMode = 0; solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK) }
                        }
                        MenuItem { 
                            text: "Дейст. часть Re(u)"; checkable: true; checked: solver.displayMode === 1
                            onTriggered: { solver.displayMode = 1; solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK) }
                        }
                        MenuItem { 
                            text: "Мнимая часть Im(u)"; checkable: true; checked: solver.displayMode === 2
                            onTriggered: { solver.displayMode = 2; solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK) }
                        }
                    }
                    Menu {
                        title: "Плотность энергии w(x)"
                        width: 250
                        MenuItem { 
                            text: "Модуль |w(x)|"; checkable: true; checked: solver.displayModeW === 0
                            onTriggered: { solver.displayModeW = 0; solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK) }
                        }
                        MenuItem { 
                            text: "Дейст. часть Re(w)"; checkable: true; checked: solver.displayModeW === 1
                            onTriggered: { solver.displayModeW = 1; solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK) }
                        }
                        MenuItem { 
                            text: "Мнимая часть Im(w)"; checkable: true; checked: solver.displayModeW === 2
                            onTriggered: { solver.displayModeW = 2; solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK) }
                        }
                    }
                    MenuItem {
                        text: "Показывать экстремумы"
                        checkable: true
                        checked: false
                        id: menuExtremaCheck
                    }

                    MenuSeparator {}

                    Label {
                        text: "  Видимость серий:"
                        font.bold: true
                        color: "#666"
                        leftPadding: 8
                        topPadding: 4
                        bottomPadding: 2
                    }

                    MenuItem {
                        text: "Поле u(x)"
                        checkable: true
                        checked: showFieldU
                        onTriggered: showFieldU = !showFieldU
                    }
                    MenuItem {
                        text: "Профиль среды k(x)"
                        checkable: true
                        checked: showProfileK
                        onTriggered: showProfileK = !showProfileK
                    }
                    MenuItem {
                        text: "Плотность энергии w(x)"
                        checkable: true
                        checked: showEnergyW
                        onTriggered: showEnergyW = !showEnergyW
                    }
                    MenuItem {
                        text: "Поглощение P(x)"
                        checkable: true
                        checked: showAbsorptionP
                        onTriggered: showAbsorptionP = !showAbsorptionP
                    }
                }
            }

            ToolSeparator { visible: solver.hasAnalytic }

            ToolButton {
                text: "Метрики погрешности"
                visible: solver.hasAnalytic
                onClicked: errorsDialog.open()
            }

            ToolButton {
                text: "График сходимости"
                visible: solver.isDebugBuild && solver.hasAnalytic
                onClicked: convergenceDialog.show()
            }

            Item { Layout.fillWidth: true }

            // ── Индикатор закона сохранения энергии ──
            Label {
                id: energyLabel
                visible: hasCalculated
                text: solver.energyConserved
                      ? "✓ Энергия сохраняется (невязка " + (solver.residual * 100).toFixed(2) + "%)"
                      : "✗ Нарушение закона сохранения (невязка " + (solver.residual * 100).toFixed(2) + "%)"
                color: solver.energyConserved ? "#2e7d32" : "#d32f2f"
                font.bold: true
                Layout.rightMargin: 10

                HoverHandler { id: energyHover }
                ToolTip.visible: energyHover.hovered
                ToolTip.delay: 400
                ToolTip.text: "R    = " + solver.reflection.toExponential(3)   + "\n" +
                              "T    = " + solver.transmission.toExponential(3) + "\n" +
                              "P    = " + solver.powerLoss.toExponential(3)    + "\n" +
                              "|1 − R − T − P| = " + solver.residual.toExponential(3)
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#f8f9fa"

        ColumnLayout {
            id: chartsLayout
            anchors.fill: parent
            anchors.margins: 10
            spacing: 10
            visible: hasCalculated

            ChartView {
                id: chartField
                title: showFieldU && showProfileK ? "Поле u(x) и Профиль среды k(x)"
                       : showFieldU              ? "Поле u(x)"
                       : showProfileK            ? "Профиль среды k(x)"
                                                 : "(серии скрыты)"
                Layout.fillWidth: true
                Layout.fillHeight: true
                backgroundColor: "#ffffff"
                plotAreaColor: "#ffffff"
                legend.labelColor: "#495057"
                legend.alignment: Qt.AlignBottom
                theme: ChartView.ChartThemeLight
                antialiasing: true
                
                ValueAxis { id: axisXField; titleText: "x, м"; labelsColor: "#333333"; gridLineColor: "#e0e0e0"; color: "#333333" }
                ValueAxis {
                    id: axisYField
                    titleText: "u"
                    labelsColor: "#333333"
                    gridLineColor: "#e0e0e0"
                    color: "#333333"
                    visible: showFieldU
                }
                ValueAxis {
                    id: axisYK
                    titleText: "k(x)"
                    labelsColor: "#333333"
                    gridLineColor: "#f0f0f0"
                    color: "#333333"
                    visible: showProfileK
                }

                LineSeries {
                    id: seriesNumU
                    name: "u(x) Числ."
                    color: "#0d6efd"
                    width: 2
                    axisX: axisXField; axisY: axisYField
                    visible: showFieldU
                    onHovered: (point, state) => showTooltip(chartField, this, point, state)
                }
                LineSeries {
                    id: seriesExactU
                    name: "u(x) Аналит."
                    color: "#0a58ca"
                    width: 2
                    style: Qt.DashLine
                    axisX: axisXField; axisY: axisYField
                    visible: showFieldU && solver.hasAnalytic
                    onHovered: (point, state) => showTooltip(chartField, this, point, state)
                }
                ScatterSeries {
                    id: seriesExtremaU
                    name: "u(x) Экстремумы"
                    color: "#000000"
                    markerSize: 8
                    axisX: axisXField; axisY: axisYField
                    visible: showFieldU && menuExtremaCheck.checked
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
                    visible: showProfileK
                    onHovered: (point, state) => showTooltip(chartField, this, point, state, "k(x)")
                }
            }

            ChartView {
                id: chartEnergy
                title: showEnergyW && showAbsorptionP ? "Плотность энергии w(x) и Поглощение P(x)"
                       : showEnergyW                  ? "Плотность энергии w(x)"
                       : showAbsorptionP              ? "Поглощение P(x)"
                                                     : "(серии скрыты)"
                Layout.fillWidth: true
                Layout.fillHeight: true
                backgroundColor: "#ffffff"
                plotAreaColor: "#ffffff"
                legend.labelColor: "#495057"
                legend.alignment: Qt.AlignBottom
                theme: ChartView.ChartThemeLight
                antialiasing: true
                
                ValueAxis { id: axisXEnergy; titleText: "x, м"; labelsColor: "#333333"; gridLineColor: "#e0e0e0"; color: "#333333" }
                ValueAxis {
                    id: axisYEnergy
                    titleText: "w"
                    labelsColor: "#333333"
                    gridLineColor: "#e0e0e0"
                    color: "#333333"
                    visible: showEnergyW
                }
                ValueAxis {
                    id: axisYP
                    titleText: "P"
                    labelsColor: "#333333"
                    gridLineColor: "#f0f0f0"
                    color: "#333333"
                    visible: showAbsorptionP
                }

                LineSeries {
                    id: seriesNumW
                    name: "w(x) Плотность"
                    color: "#198754"
                    width: 2
                    axisX: axisXEnergy; axisY: axisYEnergy
                    visible: showEnergyW
                    onHovered: (point, state) => showTooltip(chartEnergy, this, point, state)
                }
                LineSeries {
                    id: seriesExactW
                    name: "w(x) Аналит."
                    color: "#146c43"
                    width: 2
                    style: Qt.DashLine
                    axisX: axisXEnergy; axisY: axisYEnergy
                    visible: showEnergyW && solver.hasAnalytic
                    onHovered: (point, state) => showTooltip(chartEnergy, this, point, state)
                }
                ScatterSeries {
                    id: seriesExtremaW
                    name: "w(x) Экстремумы"
                    color: "#198754"
                    markerSize: 8
                    axisX: axisXEnergy; axisY: axisYEnergy
                    visible: showEnergyW && menuExtremaCheck.checked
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
                    visible: showAbsorptionP
                    onHovered: (point, state) => showTooltip(chartEnergy, this, point, state, "P(x)")
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            visible: !hasCalculated
            
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 20
                
                Label {
                    text: "Для получения результатов необходимо ввести параметры,\nа затем нажать кнопку «Расчет»."
                    font.pixelSize: 18
                    font.bold: true
                    color: "#6c757d"
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                }
                
                Button {
                    text: "Ввести параметры"
                    Layout.alignment: Qt.AlignHCenter
                    onClicked: {
                        paramsDialog.currentIndex = 0;
                        paramsDialog.show();
                    }
                }
                
                Button {
                    text: "Расчет"
                    Layout.alignment: Qt.AlignHCenter
                    onClicked: {
                        axisXField.min = solver.boundLeft
                        axisXField.max = solver.boundRight
                        axisXEnergy.min = solver.boundLeft
                        axisXEnergy.max = solver.boundRight
                        solver.solveAndPlot(seriesNumU, seriesExactU, seriesNumW, seriesExactW, seriesExtremaU, seriesExtremaW, seriesNumP, seriesNumK)
                        hasCalculated = true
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
        // Изначально ничего не рассчитываем, ждем действий пользователя
    }
}
