import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: selector
    visible: true
    width: 520
    height: 360
    title: "Задача дифракции — выбор размерности"

    property var oneDimWindow: null
    property var twoDimWindow: null

    function openOneDim() {
        if (oneDimWindow === null) {
            var comp = Qt.createComponent("qrc:/qt/qml/dimensionaldiffractionproblem/OneDim/OneDimMain.qml");
            if (comp.status === Component.Ready) {
                oneDimWindow = comp.createObject(null);
                oneDimWindow.onClosing.connect(function() { oneDimWindow = null; selector.show(); });
            } else {
                console.error("OneDim load error:", comp.errorString());
                return;
            }
        }
        oneDimWindow.showMaximized();
        selector.hide();
    }

    function openTwoDim() {
        if (twoDimWindow === null) {
            var comp = Qt.createComponent("qrc:/qt/qml/dimensionaldiffractionproblem/TwoDim/TwoDimMain.qml");
            if (comp.status === Component.Ready) {
                twoDimWindow = comp.createObject(null);
                twoDimWindow.onClosing.connect(function() { twoDimWindow = null; selector.show(); });
            } else {
                console.error("TwoDim load error:", comp.errorString());
                return;
            }
        }
        twoDimWindow.showMaximized();
        selector.hide();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 32
        spacing: 24

        Label {
            text: "Выберите задачу дифракции"
            font.pixelSize: 22
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        Label {
            text: "Запустите одномерную или двумерную модель."
            font.pixelSize: 14
            opacity: 0.75
            Layout.alignment: Qt.AlignHCenter
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            spacing: 20
            Layout.alignment: Qt.AlignHCenter

            Button {
                text: "Одномерная задача"
                Layout.preferredWidth: 200
                Layout.preferredHeight: 60
                font.pixelSize: 15
                font.bold: true
                onClicked: selector.openOneDim()
            }

            Button {
                text: "Двумерная задача"
                Layout.preferredWidth: 200
                Layout.preferredHeight: 60
                font.pixelSize: 15
                font.bold: true
                onClicked: selector.openTwoDim()
            }
        }

        Item { Layout.fillHeight: true }
    }
}
