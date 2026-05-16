import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtCharts

Window {
    id: root
    property QtObject solver: null

    title: "График сходимости погрешности"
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
            title: "Параметры исследования сходимости"
            Layout.fillWidth: true

            GridLayout {
                anchors.fill: parent
                columns: 4
                columnSpacing: 10
                rowSpacing: 6

                Label { text: "n_min:" }
                SpinBox { id: nMin; from: 8;  to: 1000; value: 16; editable: true }
                Label { text: "n_max:" }
                SpinBox { id: nMax; from: 16; to: 2000; value: 128; editable: true }
                Label { text: "Число точек:" }
                SpinBox { id: nPts; from: 3;  to: 30;   value: 6;  editable: true }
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
            title: "L² погрешность от размера сетки"

            LogValueAxis {
                id: axisX
                // Base 2 — пользователь обычно выбирает n ∈ {16, 32, 64, 128, 256},
                // и major ticks при base=2 попадают ровно на эти значения.
                base: 2
                titleText: "Размер сетки n (n × n)"
                min: 8
                max: 256
                labelFormat: "%.0f"
            }
            LogValueAxis {
                id: axisY
                base: 10
                titleText: "L² погрешность"
                min: 1e-6
                max: 1.0
                labelFormat: "%.0e"
                minorTickCount: 8
            }

            LineSeries {
                id: errSeries
                name: "L² погрешность"
                axisX: axisX
                axisY: axisY
                pointsVisible: true
                width: 2
                color: "#1976d2"        // синий
                pointLabelsColor: "#1976d2"
            }
            LineSeries {
                id: maxErrSeries
                name: "Максимум |u_VIE − u_Mie|"
                axisX: axisX
                axisY: axisY
                pointsVisible: true
                width: 2
                style: Qt.DashLine
                color: "#d32f2f"        // красный
                pointLabelsColor: "#d32f2f"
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
        isComputing = true
        statusLabel.text = "Идёт расчёт. Программа на время заблокирует UI…"

        Qt.callLater(function() {
            var raw = solver.computeConvergenceData(nMin.value, nMax.value, nPts.value)
            errSeries.clear()
            maxErrSeries.clear()
            if (raw.length === 0) {
                statusLabel.text = "Нет данных. Расчёт сходимости работает только в Debug-сборке."
                isComputing = false
                return
            }

            // Отделить мета-запись (если есть) от точек данных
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
                statusLabel.text = "Все " + attempted + " точек пропущены: матрица не помещается в 4 ГБ. " +
                                   "Уменьшите n_max."
                isComputing = false
                return
            }

            var xMin = 1e30, xMax = -1e30, yMin = 1e30, yMax = -1e30
            for (var i = 0; i < data.length; ++i) {
                var n = data[i].n
                var e = data[i].error
                var em = data[i].maxError
                if (e <= 0) e = 1e-30
                if (em <= 0) em = 1e-30
                errSeries.append(n, e)
                maxErrSeries.append(n, em)
                if (n < xMin) xMin = n
                if (n > xMax) xMax = n
                if (e < yMin) yMin = e
                if (e > yMax) yMax = e
                if (em < yMin) yMin = em
                if (em > yMax) yMax = em
            }
            // Snap X-bounds to powers of 2 so that LogValueAxis(base:2) shows
            // ticks at the actual grid sizes used.
            function pow2Floor(x) { return Math.pow(2, Math.floor(Math.log(x) / Math.LN2)) }
            function pow2Ceil(x)  { return Math.pow(2, Math.ceil(Math.log(x) / Math.LN2)) }
            axisX.min = pow2Floor(xMin)
            axisX.max = pow2Ceil(xMax)
            // Y-bounds: snap to powers of 10.
            function pow10Floor(x) { return Math.pow(10, Math.floor(Math.log(x) / Math.LN10)) }
            function pow10Ceil(x)  { return Math.pow(10, Math.ceil (Math.log(x) / Math.LN10)) }
            axisY.min = pow10Floor(yMin)
            axisY.max = pow10Ceil(yMax)
            if (skipped > 0) {
                statusLabel.text = "Готово. Удачных точек: " + data.length +
                                   "  (пропущено по памяти: " + skipped +
                                   " из " + attempted + ")"
                statusLabel.color = "#d32f2f"
            } else {
                statusLabel.text = "Готово. Точек: " + data.length
                statusLabel.color = "#2e7d32"
            }
            isComputing = false
        })
    }
}
