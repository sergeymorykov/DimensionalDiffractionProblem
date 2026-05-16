import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts

Window {
    id: root
    property QtObject solver: null

    title: "Метрики погрешности"
    width: 520
    height: 360
    x: Screen.width / 2 - width / 2
    y: Screen.height / 2 - height / 2
    modality: Qt.NonModal
    color: "#ffffff"

    Rectangle {
        anchors.fill: parent
        anchors.margins: 16
        color: "#fafafa"
        border.color: "#ddd"
        border.width: 1
        radius: 4

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8

            Label {
                text: "Сравнение численного решения (МОИУ) с аналитикой Mie"
                font.pixelSize: 14
                font.bold: true
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }
            Label {
                visible: !solver || !solver.hasErrorData
                text: "Метрики недоступны.\n\nДоступны только в Debug-сборке при выборе геометрии Manual + Circle + ByShape, для которой существует аналитика Mie."
                color: "#888"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            GridLayout {
                visible: solver && solver.hasErrorData
                columns: 2
                columnSpacing: 18
                rowSpacing: 6
                Layout.fillWidth: true

                Label { text: "Грид (nX × nY):" }
                Label { text: solver ? solver.nX + " × " + solver.nY : ""; font.bold: true }

                Label { text: "Размер тела (число ячеек):" }
                Label { text: "автоматически по геометрии" }

                Label { text: "Максимальная абсолютная ошибка ‖u_VIE − u_Mie‖∞:" }
                Label { text: solver ? solver.maxError.toExponential(4) : ""; font.bold: true }

                Label { text: "Средняя абсолютная ошибка:" }
                Label { text: solver ? solver.meanError.toExponential(4) : ""; font.bold: true }

                Label { text: "L²-ошибка ‖u_VIE − u_Mie‖₂ (с весом ΔS):" }
                Label { text: solver ? solver.l2Error.toExponential(4) : ""; font.bold: true }

                Label { text: "Относительная L²-ошибка:" }
                Label { text: solver ? solver.relativeError.toExponential(4) : ""; font.bold: true }
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                Button {
                    text: "Закрыть"
                    onClicked: root.close()
                }
            }
        }
    }
}
