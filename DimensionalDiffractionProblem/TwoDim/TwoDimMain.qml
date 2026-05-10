import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import twodimensionaldiffractionproblem 1.0

ApplicationWindow {
    visible: true
    width: 1280
    height: 800
    title: "2D Diffraction Problem"
    color: "#ffffff"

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
    }

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            spacing: 5

            ToolButton {
                text: solver.isCalculating ? "Остановить" : "Запуск расчета"
                onClicked: if (!solver.isCalculating) solver.calculateAsync()
                enabled: !solver.isCalculating // Assuming no cancel for now, just disabled during calc
            }

            ToolSeparator {}

            ToolButton {
                text: "Геометрия и сетка"
                onClicked: {
                    paramsDialog.currentIndex = 0;
                    paramsDialog.show()
                }
                enabled: !solver.isCalculating
            }

            ToolButton {
                text: "Среда и физика"
                onClicked: {
                    paramsDialog.currentIndex = 1;
                    paramsDialog.show()
                }
                enabled: !solver.isCalculating
            }

            Item { Layout.fillWidth: true }
            Label {
                text: solver.isCalculating ? "Вычисление..." : "Готово"
                Layout.rightMargin: 10
                color: solver.isCalculating ? "#d32f2f" : "#2e7d32"
                font.bold: true
            }
        }
    }

    component ChartWithAxes : GroupBox {
        property alias imageSource: img.source
        property string unit: ""
        property double minValue: 0.0
        property double maxValue: 1.0
        
        Layout.fillWidth: true
        Layout.fillHeight: true

        RowLayout {
            anchors.fill: parent
            spacing: 5

            // Y-axis markers and label
            ColumnLayout {
                height: img.paintedHeight
                Layout.alignment: Qt.AlignVCenter
                spacing: 0
                Text { text: solver.boundY.toFixed(1); font.pixelSize: 10; color: "#444" }
                Item { Layout.fillHeight: true }
                Text { text: "0.0"; font.pixelSize: 10; color: "#444" }
                Item { Layout.fillHeight: true }
                Text { text: "-" + solver.boundY.toFixed(1); font.pixelSize: 10; color: "#444" }
            }

            Text {
                text: "Y [м]"
                rotation: -90
                font.pixelSize: 12
                color: "#888"
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 2

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: "black"
                    border.color: "#555"
                    border.width: 1

                    Image {
                        id: img
                        anchors.fill: parent
                        anchors.margins: 1
                        fillMode: Image.PreserveAspectFit
                        cache: false
                    }
                }

                // X-axis markers
                RowLayout {
                    width: img.paintedWidth
                    Layout.alignment: Qt.AlignHCenter
                    Text { text: "-" + solver.boundX.toFixed(1); font.pixelSize: 10; color: "#444" }
                    Item { Layout.fillWidth: true }
                    Text { text: "0.0"; font.pixelSize: 10; color: "#444" }
                    Item { Layout.fillWidth: true }
                    Text { text: solver.boundX.toFixed(1); font.pixelSize: 10; color: "#444" }
                }

                // X-axis label
                Text {
                    text: "X [м]"
                    Layout.alignment: Qt.AlignHCenter
                    font.pixelSize: 12
                    color: "#888"
                }
            }

            // Colorbar
            ColumnLayout {
                width: 60
                Layout.fillHeight: true
                spacing: 2
                
                Text { text: maxValue.toExponential(2); font.pixelSize: 10; Layout.alignment: Qt.AlignHCenter }
                
                Rectangle {
                    width: 20
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignHCenter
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

                Text { text: minValue.toExponential(2); font.pixelSize: 10; Layout.alignment: Qt.AlignHCenter }
                Text { text: unit; font.pixelSize: 10; font.bold: true; Layout.alignment: Qt.AlignHCenter }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#f8f9fa"

        GridLayout {
            anchors.fill: parent
            anchors.margins: 15
            columns: 2
            columnSpacing: 15
            rowSpacing: 15

            ChartWithAxes {
                title: "Модуль поля |u|"
                imageSource: "image://heatmap/field?t=0"
                id: fieldImage
                unit: "[В/м]"
                minValue: solver.minField
                maxValue: solver.maxField
            }

            ChartWithAxes {
                title: "Плотность энергии w(x,y)"
                imageSource: "image://heatmap/energy?t=0"
                id: energyImage
                unit: "[Дж/м³]"
                minValue: solver.minEnergy
                maxValue: solver.maxEnergy
            }

            ChartWithAxes {
                title: solver.absorptionTitle
                imageSource: "image://heatmap/absorption?t=0"
                id: absImage
                unit: (solver.shapeType === 0 && solver.kFunction === 0 && solver.sigma === 0.0) ? "[В/м]" : "[Вт/м³]"
                minValue: solver.minAbsorption
                maxValue: solver.maxAbsorption
            }

            ChartWithAxes {
                title: solver.profileTitle
                imageSource: "image://heatmap/profile?t=0"
                id: profImage
                unit: (solver.shapeType === 0 && solver.kFunction === 0) ? "[В/м]" : "[-]"
                minValue: solver.minProfile
                maxValue: solver.maxProfile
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
        solver.calculateAsync();
    }
}
