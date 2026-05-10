import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts

Window {
    id: root

    property QtObject solver: null
    property alias currentIndex: tabBar.currentIndex

    title: "Настройки параметров"
    width: 500
    height: 600
    modality: Qt.NonModal
    color: "#ffffff"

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

                        Label { text: "Форма тела:" }
                        ComboBox {
                            id: cbShape
                            model: ["Круг", "Овал", "Квадрат"]
                            currentIndex: solver ? solver.shapeType : 0
                            onActivated: if (solver) solver.shapeType = index
                            Layout.fillWidth: true
                        }

                        Label { text: "Радиус R [м]:"; visible: cbShape.currentIndex === 0 }
                        TextField {
                            id: tfRadius
                            text: solver ? solver.radius.toString() : ""
                            visible: cbShape.currentIndex === 0
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.radius = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Ширина [м]:"; visible: cbShape.currentIndex !== 0 }
                        TextField {
                            id: tfWidth
                            text: solver ? solver.shapeWidth.toString() : ""
                            visible: cbShape.currentIndex !== 0
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.shapeWidth = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Высота [м]:"; visible: cbShape.currentIndex !== 0 }
                        TextField {
                            id: tfHeight
                            text: solver ? solver.shapeHeight.toString() : ""
                            visible: cbShape.currentIndex !== 0
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.shapeHeight = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Угол поворота [град]:"; visible: cbShape.currentIndex !== 0 }
                        TextField {
                            id: tfAngle
                            text: solver ? solver.rotationAngle.toString() : ""
                            visible: cbShape.currentIndex !== 0
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.rotationAngle = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Граница расчетной области X [м]:" }
                        TextField {
                            id: tfBoundX
                            text: solver ? solver.boundX.toString() : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.boundX = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Граница расчетной области Y [м]:" }
                        TextField {
                            id: tfBoundY
                            text: solver ? solver.boundY.toString() : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.boundY = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Разбиение сетки по X (nX):" }
                        TextField {
                            id: tfNx
                            text: solver ? solver.nX.toString() : ""
                            validator: IntValidator { bottom: 50; top: 2000 }
                            onEditingFinished: if (solver) solver.nX = parseInt(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Разбиение сетки по Y (nY):" }
                        TextField {
                            id: tfNy
                            text: solver ? solver.nY.toString() : ""
                            validator: IntValidator { bottom: 50; top: 2000 }
                            onEditingFinished: if (solver) solver.nY = parseInt(text)
                            Layout.fillWidth: true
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

                    GroupBox {
                        title: "Предпросмотр распределения k"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 180

                        Image {
                            id: previewImg
                            anchors.fill: parent
                            anchors.margins: 5
                            fillMode: Image.PreserveAspectFit
                            cache: false
                            source: "image://heatmap/profile_preview?t=0"

                            Connections {
                                target: solver
                                function onProfilePreviewUpdated() {
                                    previewImg.source = "image://heatmap/profile_preview?t=" + Math.random();
                                }
                            }
                        }
                    }

                    GridLayout {
                        columns: 2
                        Layout.fillWidth: true
                        Layout.margins: 15
                        rowSpacing: 10
                        columnSpacing: 10

                        Label { text: "Функция распределения k:" }
                        ComboBox {
                            id: cbKFunc
                            model: ["По форме (однородно)", "Линейный градиент", "Гауссово пятно", "Периодическая решетка"]
                            currentIndex: solver ? solver.kFunction : 0
                            onActivated: if (solver) solver.kFunction = index
                            Layout.fillWidth: true
                        }

                        Label { text: "Диэл. проницаемость тела eps (Inner):" }
                        TextField {
                            id: tfEpsInner
                            text: solver ? solver.epsInner.toString() : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.epsInner = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Диэл. проницаемость среды eps (Outer):" }
                        TextField {
                            id: tfEpsOuter
                            text: solver ? solver.epsOuter.toString() : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.epsOuter = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Проводимость sigma [См/м]:" }
                        TextField {
                            id: tfSigma
                            text: solver ? solver.sigma.toString() : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.sigma = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Частота f [Гц]:" }
                        TextField {
                            id: tfFrequency
                            text: solver ? solver.frequency.toExponential(3) : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.frequency = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Амплитуда волны A0 [В/м]:" }
                        TextField {
                            id: tfAmp
                            text: solver ? solver.amplitude.toString() : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.amplitude = parseFloat(text)
                            Layout.fillWidth: true
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 15
            Item { Layout.fillWidth: true }
            Button {
                text: "Закрыть"
                onClicked: root.close()
            }
        }
    }
}
