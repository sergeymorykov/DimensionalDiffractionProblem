import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

Window {
    id: root

    property QtObject solver: null
    property var applyCallback
    property alias currentIndex: tabBar.currentIndex

    title: "Настройки параметров"
    width: 850
    height: 700
    x: Screen.width / 2 - width / 2
    y: Screen.height / 2 - height / 2
    modality: Qt.NonModal
    color: "#ffffff"

    // FileDialog для выбора CSV
    FileDialog {
        id: csvFileDialog
        title: "Выбрать CSV-файл"
        nameFilters: ["CSV файлы (*.csv)", "Все файлы (*)"]
        onAccepted: {
            if (solver) {
                var url = selectedFile.toString()
                var ok = false
                if (solver.inputMode === 1) {         // CsvContour
                    ok = solver.loadCsvContour(url)
                } else if (solver.inputMode === 2) {  // CsvPointCloud
                    ok = solver.loadCsvPointCloud(url)
                }
                if (!ok) {
                    csvErrorLabel.visible = true
                } else {
                    csvErrorLabel.visible = false
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        TabBar {
            id: tabBar
            Layout.fillWidth: true
            
            TabButton { text: "Геометрия" }
            TabButton { text: "Сетка" }
            TabButton { text: "Среда" }
        }

        StackLayout {
            currentIndex: tabBar.currentIndex
            Layout.fillWidth: true
            Layout.fillHeight: true

            // ═══════════ Вкладка 1: Геометрия ═══════════
            ScrollView {
                clip: true
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth

                ColumnLayout {
                    width: parent.width
                    anchors.margins: 15
                    spacing: 15

                    // ── Предпросмотр k ──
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

                    // ── Источник данных ──
                    GroupBox {
                        title: "Источник данных"
                        Layout.fillWidth: true
                        Layout.margins: 5

                        ColumnLayout {
                            width: parent.width
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                Label { text: "Режим ввода:" }
                                ComboBox {
                                    id: cbInputMode
                                    model: ["Ручной ввод", "CSV: контур тела", "CSV: облако точек"]
                                    currentIndex: solver ? solver.inputMode : 0
                                    Layout.fillWidth: true
                                    onActivated: {
                                        if (solver) {
                                            if (index === 0) {
                                                solver.clearCsvData()
                                            } else {
                                                solver.inputMode = index
                                            }
                                            csvErrorLabel.visible = false
                                        }
                                    }
                                }
                                Connections {
                                    target: solver
                                    function onInputModeChanged() {
                                        cbInputMode.currentIndex = solver ? solver.inputMode : 0
                                    }
                                }
                            }

                            // CSV управление (видимо только для CSV-режимов)
                            RowLayout {
                                visible: solver && solver.inputMode > 0
                                Layout.fillWidth: true
                                spacing: 8

                                Button {
                                    text: "📂 Загрузить CSV..."
                                    onClicked: csvFileDialog.open()
                                }

                                Label {
                                    id: csvFileNameLabel
                                    text: solver && solver.csvFileName.length > 0
                                          ? "✓ " + solver.csvFileName
                                          : "Файл не выбран"
                                    color: solver && solver.csvFileName.length > 0 ? "#2e7d32" : "#888"
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true

                                    Connections {
                                        target: solver
                                        function onCsvDataLoaded() {
                                            csvFileNameLabel.text = solver && solver.csvFileName.length > 0
                                                ? "✓ " + solver.csvFileName
                                                : "Файл не выбран"
                                        }
                                    }
                                }

                                Button {
                                    text: "✕ Сбросить"
                                    flat: true
                                    onClicked: {
                                        if (solver) solver.clearCsvData()
                                        csvErrorLabel.visible = false
                                    }
                                }
                            }

                            Label {
                                id: csvErrorLabel
                                text: "⚠ Ошибка при загрузке CSV. Проверьте формат файла."
                                color: "#c62828"
                                visible: false
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                            }

                            // Подсказка по формату
                            Label {
                                visible: solver && solver.inputMode === 1
                                text: "Формат: x,y (с заголовком). Замкнутый контур, точки через запятую."
                                font.pixelSize: 11
                                color: "#666"
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                            }
                            Label {
                                visible: solver && solver.inputMode === 2
                                text: "Формат: x,y,eps,sigma (с заголовком). Регулярная или нерегулярная сетка."
                                font.pixelSize: 11
                                color: "#666"
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                            }
                        }
                    }

                    // ── Ручной ввод геометрии (скрыт при CSV) ──
                    GridLayout {
                        visible: solver && solver.inputMode === 0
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

                        Label { text: "Функция распределения k:" }
                        ComboBox {
                            id: cbKFunc
                            model: ["По форме (однородно)", "Линейный градиент", "Гауссово пятно", "Периодическая решетка"]
                            currentIndex: solver ? solver.kFunction : 0
                            onActivated: if (solver) solver.kFunction = index
                            Layout.fillWidth: true
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            // ═══════════ Вкладка 2: Сетка ═══════════
            ScrollView {
                clip: true
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth

                ColumnLayout {
                    width: parent.width
                    anchors.margins: 15
                    spacing: 15

                    // Информация об автоматически вычисленных границах при CSV
                    Rectangle {
                        visible: solver && solver.inputMode > 0
                        Layout.fillWidth: true
                        Layout.margins: 15
                        height: csvBoundsInfo.implicitHeight + 16
                        color: "#e3f2fd"
                        radius: 4
                        border.color: "#90caf9"

                        Label {
                            id: csvBoundsInfo
                            anchors { fill: parent; margins: 8 }
                            text: "ℹ Границы расчётной области автоматически подобраны по данным CSV.\n" +
                                  "Вы можете скорректировать их вручную ниже."
                            wrapMode: Text.Wrap
                            color: "#1565c0"
                            font.pixelSize: 12
                        }
                    }

                    GridLayout {
                        columns: 2
                        Layout.fillWidth: true
                        Layout.margins: 15
                        rowSpacing: 10
                        columnSpacing: 10

                        Label { text: "Граница расчетной области X [м]:" }
                        TextField {
                            id: tfBoundX
                            text: solver ? solver.boundX.toString() : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.boundX = parseFloat(text)
                            Layout.fillWidth: true
                            Connections {
                                target: solver
                                function onParametersChanged() {
                                    if (!tfBoundX.activeFocus)
                                        tfBoundX.text = solver ? solver.boundX.toString() : ""
                                }
                            }
                        }

                        Label { text: "Граница расчетной области Y [м]:" }
                        TextField {
                            id: tfBoundY
                            text: solver ? solver.boundY.toString() : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.boundY = parseFloat(text)
                            Layout.fillWidth: true
                            Connections {
                                target: solver
                                function onParametersChanged() {
                                    if (!tfBoundY.activeFocus)
                                        tfBoundY.text = solver ? solver.boundY.toString() : ""
                                }
                            }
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

            // ═══════════ Вкладка 3: Среда ═══════════
            ScrollView {
                clip: true
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth

                ColumnLayout {
                    width: parent.width
                    anchors.margins: 15
                    spacing: 15

                    // Подсказка для режима облака точек
                    Rectangle {
                        visible: solver && solver.inputMode === 2
                        Layout.fillWidth: true
                        Layout.margins: 15
                        height: pcInfo.implicitHeight + 16
                        color: "#fff8e1"
                        radius: 4
                        border.color: "#ffe082"

                        Label {
                            id: pcInfo
                            anchors { fill: parent; margins: 8 }
                            text: "ℹ В режиме «облако точек» ε и σ задаются из CSV-файла.\n" +
                                  "Значения ниже используются только за пределами области данных."
                            wrapMode: Text.Wrap
                            color: "#e65100"
                            font.pixelSize: 12
                        }
                    }

                    GridLayout {
                        columns: 2
                        Layout.fillWidth: true
                        Layout.margins: 15
                        rowSpacing: 10
                        columnSpacing: 10

                        Label { text: solver && solver.inputMode === 2
                                      ? "Диэл. проницаемость фона ε (Outer):"
                                      : "Диэл. проницаемость тела ε (Inner):"
                                visible: solver && solver.inputMode !== 2 }
                        TextField {
                            id: tfEpsInner
                            text: solver ? solver.epsInner.toString() : ""
                            visible: solver && solver.inputMode !== 2
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.epsInner = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Диэл. проницаемость среды ε (Outer):" }
                        TextField {
                            id: tfEpsOuter
                            text: solver ? solver.epsOuter.toString() : ""
                            validator: DoubleValidator { locale: "C" }
                            onEditingFinished: if (solver) solver.epsOuter = parseFloat(text)
                            Layout.fillWidth: true
                        }

                        Label { text: "Проводимость σ [См/м]:"
                                visible: solver && solver.inputMode !== 2 }
                        TextField {
                            id: tfSigma
                            text: solver ? solver.sigma.toString() : ""
                            visible: solver && solver.inputMode !== 2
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
                text: "Применить и закрыть"
                onClicked: {
                    if (applyCallback) applyCallback();
                    root.close();
                }
            }
        }
    }
}
