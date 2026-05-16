import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import twodimensionaldiffractionproblem 1.0

ApplicationWindow {
    id: mainWindow
    visible: true
    visibility: Window.Maximized
    width: 1280
    height: 800
    title: "2D Diffraction Problem"
    color: "#ffffff"

    property bool hasCalculated: false

    DiffractionSolver {
        id: solver
        onResultsComputed: {
            fieldImage.imageSource = "image://heatmap/field?t=" + Math.random();
            energyImage.imageSource = "image://heatmap/energy?t=" + Math.random();
            absImage.imageSource = "image://heatmap/absorption?t=" + Math.random();
            profImage.imageSource = "image://heatmap/profile?t=" + Math.random();
        }
        onCalculationError: function(msg) {
            console.error("Ошибка расчета:", msg);
        }
    }

    TwoDimParametersDialog {
        id: paramsDialog
        solver: solver
        applyCallback: function() {
            solver.calculateAsync()
            hasCalculated = true
        }
    }

    ErrorMetricsDialog {
        id: errorDialog
        solver: solver
    }

    ConvergencePlotDialog {
        id: convergenceDialog
        solver: solver
    }

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            spacing: 5

            ToolButton {
                text: solver.isCalculating ? "Вычисление..." : (hasCalculated ? "Обновить расчет" : "Расчет")
                onClicked: {
                    if (!solver.isCalculating) {
                        solver.calculateAsync()
                        hasCalculated = true
                    }
                }
                enabled: !solver.isCalculating
            }

            ToolSeparator {}

            ToolButton {
                text: "Геометрия"
                onClicked: {
                    paramsDialog.currentIndex = 0;
                    paramsDialog.show()
                }
                enabled: !solver.isCalculating
            }

            ToolButton {
                text: "Сетка"
                onClicked: {
                    paramsDialog.currentIndex = 1;
                    paramsDialog.show()
                }
                enabled: !solver.isCalculating
            }

            ToolButton {
                text: "Среда"
                onClicked: {
                    paramsDialog.currentIndex = 2;
                    paramsDialog.show()
                }
                enabled: !solver.isCalculating
            }

            ToolSeparator { visible: solver.isDebugBuild }

            ToolButton {
                text: "Метрики погрешности"
                visible: solver.isDebugBuild
                enabled: !solver.isCalculating && hasCalculated
                onClicked: errorDialog.show()
            }

            ToolButton {
                text: "График сходимости"
                visible: solver.isDebugBuild
                enabled: !solver.isCalculating
                onClicked: convergenceDialog.show()
            }

            Item { Layout.fillWidth: true }

            // ── Индикатор закона сохранения энергии ──
            Label {
                id: energyLabel
                visible: hasCalculated && !solver.isCalculating
                text: solver.energyConserved
                      ? "✓ Энергия сохраняется (невязка " + (solver.energyResidual * 100).toFixed(2) + "%)"
                      : "✗ Нарушение закона сохранения (невязка " + (solver.energyResidual * 100).toFixed(2) + "%)"
                color: solver.energyConserved ? "#2e7d32" : "#d32f2f"
                font.bold: true
                Layout.rightMargin: 10

                HoverHandler { id: energyHover }
                ToolTip.visible: energyHover.hovered
                ToolTip.delay: 400
                ToolTip.text: "σ_ext  = " + solver.sigmaExt.toExponential(3) + "\n" +
                              "σ_scat = " + solver.sigmaScat.toExponential(3) + "\n" +
                              "σ_abs  = " + solver.sigmaAbs.toExponential(3) + "\n" +
                              "|σ_ext − σ_scat − σ_abs| / σ_ext = " +
                              solver.energyResidual.toExponential(3)
            }

            Label {
                text: solver.isCalculating ? "Вычисление..." : "Готово"
                Layout.rightMargin: 10
                color: solver.isCalculating ? "#d32f2f" : "#2e7d32"
                font.bold: true
            }
        }
    }

    // ── Фиксированные размеры декораций (одинаковые для всех 4 графиков) ──
    readonly property int plotLeftMargin: 58   // Y-метки (40) + Y-label (18)
    readonly property int plotBottomMargin: 32 // X-метки (14) + X-label (18)
    readonly property int plotRightMargin: 65  // Colorbar
    readonly property int plotTopMargin: 0     // (title GroupBox уже вне plot area)

    component ChartWithAxes : Item {
        id: chartRoot
        property alias imageSource: img.source
        property string chartTitle: ""
        property string unit: ""
        property double minValue: 0.0
        property double maxValue: 1.0

        Layout.fillWidth: true
        Layout.fillHeight: true

        // ── Заголовок графика ──
        Text {
            id: titleLabel
            text: chartRoot.chartTitle
            font.pixelSize: 13
            font.bold: true
            color: "#333"
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.leftMargin: plotLeftMargin
            anchors.topMargin: 2
        }

        // ── Всё содержимое графика (plotArea + оси + colorbar) ──
        Item {
            id: plotSpace
            anchors.fill: parent
            anchors.topMargin: titleLabel.implicitHeight + 6

            // ── Plot area с правильным aspect ratio, центрирован ──
            Rectangle {
                id: plotArea
                property real aspectRatio: solver.boundX > 0 && solver.boundY > 0
                                           ? solver.boundX / solver.boundY : 1.0
                // Доступная ширина/высота за вычетом декораций
                property real availW: plotSpace.width - plotLeftMargin - plotRightMargin
                property real availH: plotSpace.height - plotBottomMargin

                width: Math.min(availW, availH * aspectRatio)
                height: Math.min(availH, availW / aspectRatio)
                x: plotLeftMargin + (availW - width) / 2
                y: (availH - height) / 2

                color: "black"
                border.color: "#555"
                border.width: 1

                Image {
                    id: img
                    anchors.fill: parent
                    anchors.margins: 1
                    fillMode: Image.Stretch
                    cache: false
                }
            }

            // ── Y-axis метки ──
            Item {
                x: plotArea.x - 20 - 38
                y: plotArea.y
                width: 38
                height: plotArea.height

                Text {
                    anchors.top: parent.top
                    anchors.right: parent.right; anchors.rightMargin: 3
                    text: solver.boundY.toFixed(1)
                    font.pixelSize: 10; color: "#444"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right; anchors.rightMargin: 3
                    text: "0.0"
                    font.pixelSize: 10; color: "#444"
                }
                Text {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right; anchors.rightMargin: 3
                    text: "-" + solver.boundY.toFixed(1)
                    font.pixelSize: 10; color: "#444"
                }
            }

            // ── Y-axis label (повёрнутый) ──
            Text {
                text: "Y [м]"
                rotation: -90
                font.pixelSize: 12
                color: "#888"
                x: plotArea.x - 24
                y: plotArea.y + plotArea.height / 2 - implicitWidth / 2
            }

            // ── X-axis метки ──
            Item {
                x: plotArea.x
                y: plotArea.y + plotArea.height + 2
                width: plotArea.width
                height: 14

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "-" + solver.boundX.toFixed(1)
                    font.pixelSize: 10; color: "#444"
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    text: "0.0"
                    font.pixelSize: 10; color: "#444"
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: solver.boundX.toFixed(1)
                    font.pixelSize: 10; color: "#444"
                }
            }

            // ── X-axis label ──
            Text {
                text: "X [м]"
                font.pixelSize: 12
                color: "#888"
                x: plotArea.x + plotArea.width / 2 - implicitWidth / 2
                y: plotArea.y + plotArea.height + 18
            }

            // ── Colorbar ──
            Item {
                x: plotArea.x + plotArea.width + 5
                y: plotArea.y
                width: plotRightMargin - 10
                height: plotArea.height

                Text {
                    text: maxValue.toExponential(2)
                    font.pixelSize: 10
                    anchors.bottom: cbRect.top
                    anchors.bottomMargin: 2
                    anchors.horizontalCenter: cbRect.horizontalCenter
                }

                Rectangle {
                    id: cbRect
                    width: 20
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "red" }
                        GradientStop { position: 0.25; color: "yellow" }
                        GradientStop { position: 0.5; color: "cyan" }
                        GradientStop { position: 0.75; color: "blue" }
                        GradientStop { position: 1.0; color: "darkblue" }
                    }
                    border.color: "#888"
                    border.width: 1
                }

                Text {
                    text: minValue.toExponential(2)
                    font.pixelSize: 10
                    anchors.top: cbRect.bottom
                    anchors.topMargin: 2
                    anchors.horizontalCenter: cbRect.horizontalCenter
                }
                Text {
                    text: unit
                    font.pixelSize: 10
                    font.bold: true
                    anchors.top: cbRect.bottom
                    anchors.topMargin: 16
                    anchors.horizontalCenter: cbRect.horizontalCenter
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#f8f9fa"

        GridLayout {
            anchors.fill: parent
            anchors.margins: 10
            columns: 2
            columnSpacing: 10
            rowSpacing: 10
            visible: hasCalculated
            uniformCellWidths: true
            uniformCellHeights: true

            ChartWithAxes {
                chartTitle: "Модуль поля |u|"
                imageSource: "image://heatmap/field?t=0"
                id: fieldImage
                unit: "[В/м]"
                minValue: solver.minField
                maxValue: solver.maxField
            }

            ChartWithAxes {
                chartTitle: "Плотность энергии w(x,y)"
                imageSource: "image://heatmap/energy?t=0"
                id: energyImage
                unit: "[Дж/м³]"
                minValue: solver.minEnergy
                maxValue: solver.maxEnergy
            }

            ChartWithAxes {
                chartTitle: solver.absorptionTitle
                imageSource: "image://heatmap/absorption?t=0"
                id: absImage
                unit: (solver.inputMode === 0 && solver.shapeType === 0 && solver.kFunction === 0 && solver.sigma === 0.0) ? "[В/м]" : "[Вт/м³]"
                minValue: solver.minAbsorption
                maxValue: solver.maxAbsorption
            }

            ChartWithAxes {
                chartTitle: solver.profileTitle
                imageSource: "image://heatmap/profile?t=0"
                id: profImage
                unit: (solver.inputMode === 0 && solver.shapeType === 0 && solver.kFunction === 0) ? "[В/м]" : "[-]"
                minValue: solver.minProfile
                maxValue: solver.maxProfile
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
                        solver.calculateAsync()
                        hasCalculated = true
                    }
                }
            }
        }
    }

    BusyIndicator {
        anchors.centerIn: parent
        running: solver.isCalculating
        visible: running
        z: 100
        scale: 2
    }

    Component.onCompleted: {
        // Изначально ничего не рассчитываем, ждем действий пользователя
    }
}
