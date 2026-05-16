import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtCharts

Window {
    id: root
    property QtObject solver: null

    title: "График сходимости погрешности (1D)"
    width: 800
    height: 600
    x: Screen.width / 2 - width / 2
    y: Screen.height / 2 - height / 2
    modality: Qt.NonModal
    color: "#ffffff"

    property bool isComputing: false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        // ── Параметры расчёта сходимости ──
        GroupBox {
            title: "Параметры исследования сходимости (n_inner)"
            Layout.fillWidth: true

            GridLayout {
                anchors.fill: parent
                columns: 4
                columnSpacing: 10
                rowSpacing: 6

                Label { text: "n_min:" }
                SpinBox { id: nMin; from: 8;   to: 5000; value: 16;  editable: true }
                Label { text: "n_max:" }
                SpinBox { id: nMax; from: 16;  to: 20000; value: 512; editable: true }
                Label { text: "Число точек:" }
                SpinBox { id: nPts; from: 3;   to: 30;   value: 6;   editable: true }
                Item { Layout.fillWidth: true }
                Button {
                    text: isComputing ? "Расчёт…" : "Рассчитать"
                    enabled: !isComputing
                    onClicked: runConvergence()
                }
            }
        }

        // ── График log-log ──
        ChartView {
            id: chart
            Layout.fillWidth: true
            Layout.fillHeight: true
            antialiasing: true
            legend.visible: true
            title: "Погрешность от размера сетки n_inner"

            LogValueAxis {
                id: axisX
                base: 2
                titleText: "Размер внутренней сетки n_inner"
                min: 8
                max: 1024
                labelFormat: "%.0f"
            }
            LogValueAxis {
                id: axisY
                base: 10
                titleText: "Погрешность"
                min: 1e-8
                max: 1.0
                labelFormat: "%.0e"
                minorTickCount: 8
            }

            LineSeries {
                id: errUSeries
                name: "L² погрешность u(x)"
                axisX: axisX
                axisY: axisY
                pointsVisible: true
                width: 2
                color: "#1976d2"        // синий
            }
            LineSeries {
                id: maxUSeries
                name: "max |u_num − u_ex|"
                axisX: axisX
                axisY: axisY
                pointsVisible: true
                width: 2
                style: Qt.DashLine
                color: "#d32f2f"        // красный
            }
        }

        Label {
            id: statusLabel
            text: ""
            color: "#666"
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            Button {
                text: "Закрыть"
                onClicked: root.close()
            }
        }
    }

    function runConvergence() {
        if (!solver) return
        if (!solver.hasAnalytic) {
            statusLabel.text = "Аналитика недоступна для текущего профиля k(x). " +
                               "Для исследования сходимости выберите Constant."
            statusLabel.color = "#d32f2f"
            return
        }
        isComputing = true
        statusLabel.text = "Идёт расчёт. Программа на время заблокирует UI…"
        statusLabel.color = "#666"

        Qt.callLater(function() {
            var raw = solver.computeConvergenceData(nMin.value, nMax.value, nPts.value)
            errUSeries.clear()
            maxUSeries.clear()
            if (raw.length === 0) {
                statusLabel.text = "Нет данных. Расчёт сходимости работает только в Debug-сборке " +
                                   "и при наличии аналитики (Constant-профиль)."
                statusLabel.color = "#d32f2f"
                isComputing = false
                return
            }

            var data = []
            var skipped = 0
            var attempted = nPts.value
            for (var k = 0; k < raw.length; ++k) {
                if (raw[k].__meta__) {
                    skipped = raw[k].skipped
                    attempted = raw[k].attempted
                } else {
                    data.push(raw[k])
                }
            }
            if (data.length === 0) {
                statusLabel.text = "Все " + attempted + " точек пропущены."
                statusLabel.color = "#d32f2f"
                isComputing = false
                return
            }

            var xMin = 1e30, xMax = -1e30, yMin = 1e30, yMax = -1e30
            for (var i = 0; i < data.length; ++i) {
                var n = data[i].n
                var l2u  = Math.max(data[i].l2ErrorU,  1e-30)
                var maxu = Math.max(data[i].maxErrorU, 1e-30)
                errUSeries.append(n, l2u)
                maxUSeries.append(n, maxu)
                if (n < xMin) xMin = n
                if (n > xMax) xMax = n
                yMin = Math.min(yMin, l2u, maxu)
                yMax = Math.max(yMax, l2u, maxu)
            }

            function pow2Floor(x) { return Math.pow(2, Math.floor(Math.log(x) / Math.LN2)) }
            function pow2Ceil(x)  { return Math.pow(2, Math.ceil(Math.log(x) / Math.LN2)) }
            function pow10Floor(x){ return Math.pow(10, Math.floor(Math.log(x) / Math.LN10)) }
            function pow10Ceil(x) { return Math.pow(10, Math.ceil(Math.log(x) / Math.LN10)) }
            axisX.min = pow2Floor(xMin)
            axisX.max = pow2Ceil(xMax)
            axisY.min = pow10Floor(yMin)
            axisY.max = pow10Ceil(yMax)

            if (skipped > 0) {
                statusLabel.text = "Готово. Удачных точек: " + data.length +
                                   "  (пропущено: " + skipped + " из " + attempted + ")"
                statusLabel.color = "#d32f2f"
            } else {
                statusLabel.text = "Готово. Точек: " + data.length
                statusLabel.color = "#2e7d32"
            }
            isComputing = false
        })
    }
}
