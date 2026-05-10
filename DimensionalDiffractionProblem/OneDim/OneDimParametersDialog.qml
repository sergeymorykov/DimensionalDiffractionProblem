import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtCharts

Window {
    id: root
    width: 850
    height: 700
    x: Screen.width / 2 - width / 2
    y: Screen.height / 2 - height / 2
    title: "Параметры вычислений"
    color: "#ffffff"

    property var solver
    property var applyCallback
    property alias currentIndex: tabBar.currentIndex

    // Локальные переменные для реактивной привязки геометрии
    property double localBoundLeft: solver.boundLeft
    property double localBoundRight: solver.boundRight
    property double localA: solver.paramA
    property double localB: solver.paramB
    property double localC: solver.paramC
    property int localTotalN: solver.nInner + solver.nLeft + solver.nRight
    
    property bool ignoreShareChanges: false

    ListModel {
        id: segmentsModel
    }

    Component.onCompleted: {
        profileCombo.currentIndex = solver.profile;
        inputFrequency.text = (solver.omega / (2 * Math.PI)).toString();
        inputEps.text = solver.eps.toString();
        inputSigma.text = solver.sigma.toString();
        inputAlpha.text = solver.alpha.toString();
        inputBeta.text = solver.beta.toString();
        inputGamma.text = solver.gamma.toString();

        segmentsModel.clear();
        let segs = solver.stepwiseSegments;
        let layerLen = solver.paramB - solver.paramA;
        if (layerLen <= 0) layerLen = 1;
        
        for (let i = 0; i < segs.length; i++) {
            let segLen = segs[i].endX - segs[i].startX;
            let share = (segLen / layerLen) * 100.0;
            segmentsModel.append({
                "share": share.toFixed(2),
                "eps": segs[i].eps.toString(), 
                "sigma": segs[i].sigma.toString()
            });
        }
        updateGeomChart();
        updatePhysicsChart();
    }

    function adjustShares(index, newShare) {
        if (ignoreShareChanges) return;
        ignoreShareChanges = true;

        let oldShare = parseFloat(segmentsModel.get(index).share) || 0;
        newShare = Math.max(0, Math.min(100, newShare));
        
        let diff = newShare - oldShare;
        if (Math.abs(diff) < 0.001) {
            ignoreShareChanges = false;
            return;
        }

        let totalOthers = 0;
        for (let j = 0; j < segmentsModel.count; j++) {
            if (j !== index) totalOthers += parseFloat(segmentsModel.get(j).share) || 0;
        }

        if (diff > totalOthers) {
            newShare = oldShare + totalOthers;
            diff = totalOthers;
        }

        segmentsModel.setProperty(index, "share", newShare.toFixed(2));

        let rem = diff;
        if (rem > 0) { // subtract from others
            for (let j = index + 1; j < segmentsModel.count && rem > 0.001; j++) {
                let cur = parseFloat(segmentsModel.get(j).share) || 0;
                let take = Math.min(cur, rem);
                segmentsModel.setProperty(j, "share", (cur - take).toFixed(2));
                rem -= take;
            }
            for (let j = index - 1; j >= 0 && rem > 0.001; j--) {
                let cur = parseFloat(segmentsModel.get(j).share) || 0;
                let take = Math.min(cur, rem);
                segmentsModel.setProperty(j, "share", (cur - take).toFixed(2));
                rem -= take;
            }
        } else if (rem < 0) { // add to others
            if (index + 1 < segmentsModel.count) {
                let cur = parseFloat(segmentsModel.get(index + 1).share) || 0;
                segmentsModel.setProperty(index + 1, "share", (cur - rem).toFixed(2));
            } else if (index - 1 >= 0) {
                let cur = parseFloat(segmentsModel.get(index - 1).share) || 0;
                segmentsModel.setProperty(index - 1, "share", (cur - rem).toFixed(2));
            }
        }
        
        ignoreShareChanges = false;
        updatePhysicsChart();
    }

    function updateGeomChart() {
        geomSeriesBoundLeft.clear()
        geomSeriesBoundRight.clear()
        geomSeriesLayerA.clear()
        geomSeriesLayerB.clear()
        geomSeriesSource.clear()
        
        let yMin = 0; let yMax = 1;
        
        geomSeriesBoundLeft.append(localBoundLeft, yMin); geomSeriesBoundLeft.append(localBoundLeft, yMax);
        geomSeriesBoundRight.append(localBoundRight, yMin); geomSeriesBoundRight.append(localBoundRight, yMax);
        geomSeriesLayerA.append(localA, yMin); geomSeriesLayerA.append(localA, yMax);
        geomSeriesLayerB.append(localB, yMin); geomSeriesLayerB.append(localB, yMax);
        geomSeriesSource.append(localC, 0.5);

        geomAxisX.min = localBoundLeft - 0.5;
        geomAxisX.max = localBoundRight + 0.5;
    }

    function updatePhysicsChart() {
        physSeries.clear()
        let N = 200;
        let x0 = localBoundLeft;
        let x1 = localBoundRight;
        let dx = (x1 - x0) / N;
        
        let profile = profileCombo.currentIndex;
        let epsBase = parseFloat(inputEps.text) || 1.0;
        let alpha = parseFloat(inputAlpha.text) || 0.0;
        let beta = parseFloat(inputBeta.text) || 1.0;
        let gamma = parseFloat(inputGamma.text) || 1.0;
        let sigmaBase = parseFloat(inputSigma.text) || 0.0;
        let freq = parseFloat(inputFrequency.text) || 0.0;
        
        let omega = freq * 2 * Math.PI;
        let c_light = 5e5;
        let mu_0 = 4.0 * Math.PI * 1e-7;
        let k0 = omega / c_light;
        
        let stepEdges = []
        let stepEps = []
        let stepSigma = []
        if (profile === 3) {
            let curX = localA;
            for(let i=0; i<segmentsModel.count; i++) {
                let share = parseFloat(segmentsModel.get(i).share) || 0;
                let len = (share / 100.0) * (localB - localA);
                stepEdges.push({start: curX, end: curX + len});
                stepEps.push(parseFloat(segmentsModel.get(i).eps) || 1.0);
                stepSigma.push(parseFloat(segmentsModel.get(i).sigma) || 0.0);
                curX += len;
            }
        }

        let maxY = 1e-9;
        for (let i=0; i<=N; i++) {
            let x = x0 + i*dx;
            let valEps = 1.0;
            let valSigma = 0.0;
            if (x >= localA && x <= localB) {
                if (profile === 0) {
                    valEps = epsBase;
                    valSigma = sigmaBase;
                } else if (profile === 1) {
                    valEps = epsBase + alpha * x;
                    valSigma = sigmaBase;
                } else if (profile === 2) {
                    valEps = epsBase + beta * Math.exp(-gamma * x * x);
                    valSigma = sigmaBase;
                } else if (profile === 3) {
                    valEps = epsBase;
                    valSigma = sigmaBase;
                    for(let j=0; j<stepEdges.length; j++) {
                        if (x >= stepEdges[j].start && x <= stepEdges[j].end) {
                            valEps = stepEps[j];
                            valSigma = stepSigma[j];
                            break;
                        }
                    }
                }
            }
            let re_k2 = k0 * k0 * valEps;
            let im_k2 = omega * mu_0 * valSigma;
            let abs_k = Math.sqrt(Math.sqrt(re_k2 * re_k2 + im_k2 * im_k2));
            
            physSeries.append(x, abs_k);
            if (abs_k > maxY) maxY = abs_k;
        }
        physAxisX.min = x0; physAxisX.max = x1;
        physAxisY.min = 0; physAxisY.max = maxY * 1.2;
    }

    onLocalBoundLeftChanged: updateGeomChart()
    onLocalBoundRightChanged: updateGeomChart()
    onLocalAChanged: { updateGeomChart(); updatePhysicsChart(); }
    onLocalBChanged: { updateGeomChart(); updatePhysicsChart(); }
    onLocalCChanged: updateGeomChart()

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        TabBar {
            id: tabBar
            Layout.fillWidth: true
            
            TabButton { text: "Геометрия и сетка" }
            TabButton { text: "Среда и физика" }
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
                    width: parent.width - 50
                    x: 25
                    anchors.topMargin: 5
                    anchors.bottomMargin: 5
                    spacing: 5

                    ChartView {
                        title: "Визуализация геометрии"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 180
                        antialiasing: true
                        legend.visible: false
                        margins.top: 0
                        margins.bottom: 0
                        margins.left: 0
                        margins.right: 0

                        ValueAxis { id: geomAxisX; titleText: "Координата X (м)" }
                        ValueAxis { id: geomAxisY; min: 0; max: 1; labelsVisible: false; gridVisible: false }

                        LineSeries { id: geomSeriesBoundLeft; color: "red"; width: 2; axisX: geomAxisX; axisY: geomAxisY }
                        LineSeries { id: geomSeriesBoundRight; color: "red"; width: 2; axisX: geomAxisX; axisY: geomAxisY }
                        LineSeries { id: geomSeriesLayerA; color: "blue"; width: 2; axisX: geomAxisX; axisY: geomAxisY }
                        LineSeries { id: geomSeriesLayerB; color: "blue"; width: 2; axisX: geomAxisX; axisY: geomAxisY }
                        ScatterSeries { id: geomSeriesSource; color: "green"; markerSize: 12; axisX: geomAxisX; axisY: geomAxisY }
                    }

                    GridLayout {
                        columns: 3
                        Layout.fillWidth: true
                        rowSpacing: 5
                        columnSpacing: 10

                        Label { text: "Границы области:"; font.bold: true }
                        RangeSlider {
                            from: -50; to: 50
                            stepSize: 0.01
                            first.value: localBoundLeft
                            second.value: localBoundRight
                            first.onValueChanged: { if(first.value !== localBoundLeft) localBoundLeft = first.value; tfBL.text = Number(first.value.toFixed(2)).toString() }
                            second.onValueChanged: { if(second.value !== localBoundRight) localBoundRight = second.value; tfBR.text = Number(second.value.toFixed(2)).toString() }
                            Layout.fillWidth: true
                        }
                        RowLayout {
                            TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                                id: tfBL
                                text: localBoundLeft.toString()
                                validator: DoubleValidator{locale:"C"}
                                onEditingFinished: localBoundLeft = parseFloat(text)
                                Layout.preferredWidth: 100 
                            }
                            Label { text: " - " }
                            TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                                id: tfBR
                                text: localBoundRight.toString()
                                validator: DoubleValidator{locale:"C"}
                                onEditingFinished: localBoundRight = parseFloat(text)
                                Layout.preferredWidth: 100 
                            }
                        }

                        Label { text: "Границы слоя (A, B):"; font.bold: true }
                        RangeSlider {
                            from: localBoundLeft; to: localBoundRight
                            stepSize: 0.01
                            first.value: localA
                            second.value: localB
                            first.onValueChanged: { if(first.value !== localA) localA = first.value; tfA.text = Number(first.value.toFixed(2)).toString() }
                            second.onValueChanged: { if(second.value !== localB) localB = second.value; tfB.text = Number(second.value.toFixed(2)).toString() }
                            Layout.fillWidth: true
                        }
                        RowLayout {
                            TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                                id: tfA
                                text: localA.toString()
                                validator: DoubleValidator{locale:"C"}
                                onEditingFinished: localA = parseFloat(text)
                                Layout.preferredWidth: 100 
                            }
                            Label { text: " - " }
                            TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                                id: tfB
                                text: localB.toString()
                                validator: DoubleValidator{locale:"C"}
                                onEditingFinished: localB = parseFloat(text)
                                Layout.preferredWidth: 100 
                            }
                        }
                        
                        Label { text: "Источник (C):"; font.bold: true }
                        Slider {
                            from: localBoundLeft; to: localA
                            stepSize: 0.01
                            value: localC
                            onValueChanged: { if(value !== localC) localC = value; tfC.text = Number(value.toFixed(2)).toString() }
                            Layout.fillWidth: true
                        }
                        TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                            id: tfC
                            text: localC.toString()
                            validator: DoubleValidator{locale:"C"}
                            onEditingFinished: localC = parseFloat(text)
                            Layout.preferredWidth: 175 
                        }

                        Label { text: "Общее кол-во точек (N):"; font.bold: true }
                        Item { Layout.fillWidth: true }
                        TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                            id: tfTotalN
                            text: localTotalN.toString()
                            validator: IntValidator{bottom: 10}
                            onEditingFinished: localTotalN = parseInt(text)
                            Layout.preferredWidth: 175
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
                    width: parent.width - 50
                    x: 25
                    anchors.topMargin: 5
                    anchors.bottomMargin: 5
                    spacing: 5

                    ChartView {
                        title: "Профиль волнового числа |k(x)|"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 180
                        antialiasing: true
                        legend.visible: false
                        margins.top: 0
                        margins.bottom: 0
                        margins.left: 0
                        margins.right: 0

                        ValueAxis { id: physAxisX; titleText: "x (м)" }
                        ValueAxis { id: physAxisY; titleText: "|k(x)|" }

                        LineSeries { id: physSeries; color: "#0d6efd"; width: 2; axisX: physAxisX; axisY: physAxisY }
                    }
                    
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: formulaText.height + 20
                        color: "#f8f9fa"
                        border.color: "#dee2e6"
                        radius: 5
                        
                        Text {
                            id: formulaText
                            anchors.centerIn: parent
                            width: parent.width - 20
                            wrapMode: Text.WordWrap
                            textFormat: Text.RichText
                            horizontalAlignment: Text.AlignHCenter
                            text: {
                                let f = "<b>Формулы:</b><br/>" +
                                        "Волновое число k: &nbsp; k = &radic;[k<sub>0</sub>&sup2;&epsilon; + i&omega;&mu;<sub>0</sub>&sigma;]<br/>" +
                                        "Где k<sub>0</sub> = &omega; / c";
                                if (profileCombo.currentIndex === 0) f += "<br/><b>Constant:</b> &epsilon;(x) = &epsilon;<sub>base</sub>";
                                else if (profileCombo.currentIndex === 1) f += "<br/><b>Linear:</b> &epsilon;(x) = &epsilon;<sub>base</sub> + &alpha; &middot; x";
                                else if (profileCombo.currentIndex === 2) f += "<br/><b>Gaussian:</b> &epsilon;(x) = &epsilon;<sub>base</sub> + &beta; &middot; exp(-&gamma; &middot; x&sup2;)";
                                else if (profileCombo.currentIndex === 3) f += "<br/><b>Stepwise:</b> &epsilon;(x) и &sigma;(x) задаются кусочно-постоянно";
                                return f;
                            }
                        }
                    }

                    GridLayout {
                        columns: 2
                        Layout.fillWidth: true
                        rowSpacing: 5
                        columnSpacing: 10

                        Label { text: "Профиль среды:" }
                        ComboBox {
                            id: profileCombo
                            Layout.fillWidth: true
                            model: ["Constant", "Linear", "Gaussian", "Stepwise"]
                            onCurrentIndexChanged: updatePhysicsChart()
                        }

                        Label { text: "Частота (Гц):" }
                        TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                            id: inputFrequency
                            Layout.fillWidth: true
                            validator: DoubleValidator{locale: "C"; bottom: 1e-15} 
                            onTextChanged: updatePhysicsChart()
                        }

                        Label { text: "Базовая ε:"; visible: profileCombo.currentIndex !== 3 }
                        TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                            id: inputEps
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex !== 3
                            validator: DoubleValidator{locale: "C"} 
                            onTextChanged: updatePhysicsChart()
                        }

                        Label { text: "Базовая σ (См/м):"; visible: profileCombo.currentIndex !== 3 }
                        TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                            id: inputSigma
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex !== 3
                            validator: DoubleValidator{locale: "C"; bottom: 0.0} 
                            onTextChanged: updatePhysicsChart()
                        }
                        
                        Label { text: "α:"; visible: profileCombo.currentIndex === 1 }
                        TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                            id: inputAlpha
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex === 1
                            validator: DoubleValidator{locale: "C"} 
                            onTextChanged: updatePhysicsChart()
                        }

                        Label { text: "β:"; visible: profileCombo.currentIndex === 2 }
                        TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                            id: inputBeta
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex === 2
                            validator: DoubleValidator{locale: "C"} 
                            onTextChanged: updatePhysicsChart()
                        }

                        Label { text: "γ (м⁻²):"; visible: profileCombo.currentIndex === 2 }
                        TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                            id: inputGamma
                            Layout.fillWidth: true
                            visible: profileCombo.currentIndex === 2
                            validator: DoubleValidator{locale: "C"} 
                            onTextChanged: updatePhysicsChart()
                        }
                    }

                    ColumnLayout {
                        visible: profileCombo.currentIndex === 3
                        Layout.fillWidth: true
                        spacing: 5

                        Label { text: "Участки (Stepwise):"; font.bold: true }
                        Label { text: "Сумма долей равна 100%. При изменении одной доли соседние подстраиваются." }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Label { text: "Доля (%)"; Layout.fillWidth: true; Layout.minimumWidth: 60 }
                            Label { text: "ε"; Layout.fillWidth: true; Layout.minimumWidth: 60 }
                            Label { text: "σ"; Layout.fillWidth: true; Layout.minimumWidth: 60 }
                            Item { Layout.preferredWidth: 40 }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: segmentsModel
                                delegate: RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 5
                                    TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                                        text: model.share
                                        onEditingFinished: adjustShares(index, parseFloat(text))
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 60 
                                    }
                                    TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                                        text: model.eps
                                        onTextChanged: { model.eps = text; updatePhysicsChart() }
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 60 
                                    }
                                    TextField { topPadding: 0; bottomPadding: 0; Layout.preferredHeight: 24 
                                        text: model.sigma
                                        onTextChanged: { model.sigma = text; updatePhysicsChart() }
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 60 
                                    }
                                    Button {
                                        text: "✕"            
                                        font.pointSize: 10
                                        onClicked: { 
                                            // Раздадим долю удаляемого участка остальным
                                            if (segmentsModel.count > 1) {
                                                let shareToGive = parseFloat(model.share) || 0;
                                                let giveEach = shareToGive / (segmentsModel.count - 1);
                                                for(let i=0; i<segmentsModel.count; i++) {
                                                    if (i !== index) {
                                                        let v = parseFloat(segmentsModel.get(i).share) || 0;
                                                        segmentsModel.setProperty(i, "share", (v + giveEach).toFixed(2));
                                                    }
                                                }
                                            }
                                            segmentsModel.remove(index); 
                                            updatePhysicsChart(); 
                                        }
                                    }
                                }
                            }
                        }
                        RowLayout {
                            Button {
                                text: "Добавить участок"
                                onClicked: {
                                    if (segmentsModel.count === 0) {
                                        segmentsModel.append({"share": "100.00", "eps": "2.0", "sigma": "0.0"});
                                    } else {
                                        // отнимем поровну у существующих, чтобы дать новому 10%
                                        let takeEach = 10.0 / segmentsModel.count;
                                        for(let i=0; i<segmentsModel.count; i++) {
                                            let v = parseFloat(segmentsModel.get(i).share) || 0;
                                            segmentsModel.setProperty(i, "share", Math.max(0, v - takeEach).toFixed(2));
                                        }
                                        segmentsModel.append({"share": "10.00", "eps": "2.0", "sigma": "0.0"});
                                    }
                                    updatePhysicsChart();
                                }
                            }
                            Button {
                                text: "Нормализовать доли (на случай ошибки)"
                                onClicked: {
                                    let sum = 0;
                                    for(let i=0; i<segmentsModel.count; i++) sum += parseFloat(segmentsModel.get(i).share) || 0;
                                    if(sum > 0) {
                                        for(let i=0; i<segmentsModel.count; i++) {
                                            let v = parseFloat(segmentsModel.get(i).share) || 0;
                                            segmentsModel.setProperty(i, "share", (v / sum * 100.0).toFixed(2));
                                        }
                                        updatePhysicsChart();
                                    }
                                }
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }

        // Кнопка применения
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 15
            Item { Layout.fillWidth: true }
            Button {
                text: "Применить и закрыть"
                onClicked: {
                    solver.profile = profileCombo.currentIndex;
                    if (inputFrequency.text) solver.omega = parseFloat(inputFrequency.text) * 2 * Math.PI;
                    if (inputEps.text) solver.eps = parseFloat(inputEps.text);
                    if (inputSigma.text) solver.sigma = parseFloat(inputSigma.text);
                    if (inputAlpha.text) solver.alpha = parseFloat(inputAlpha.text);
                    if (inputBeta.text) solver.beta = parseFloat(inputBeta.text);
                    if (inputGamma.text) solver.gamma = parseFloat(inputGamma.text);
                    
                    solver.paramA = localA;
                    solver.paramB = localB;
                    solver.paramC = localC;
                    solver.boundLeft = localBoundLeft;
                    solver.boundRight = localBoundRight;

                    // Пропорциональное разбиение точек
                    let L = localBoundRight - localBoundLeft;
                    if (L <= 0) L = 1;
                    let lLeft = localA - localBoundLeft; if (lLeft < 0) lLeft = 0;
                    let lInner = localB - localA; if (lInner < 0) lInner = 0;
                    let lRight = localBoundRight - localB; if (lRight < 0) lRight = 0;
                    
                    solver.nLeft = Math.max(1, Math.round(localTotalN * (lLeft / L)));
                    solver.nInner = Math.max(1, Math.round(localTotalN * (lInner / L)));
                    solver.nRight = Math.max(1, Math.round(localTotalN * (lRight / L)));

                    // Stepwise сегменты
                    let arr = [];
                    let curX = localA;
                    
                    // Сначала нормализуем доли перед сохранением
                    let sum = 0;
                    for(let i=0; i<segmentsModel.count; i++) sum += parseFloat(segmentsModel.get(i).share) || 0;
                    
                    for(let i = 0; i < segmentsModel.count; i++) {
                        let item = segmentsModel.get(i);
                        let share = parseFloat(item.share) || 0;
                        if (sum > 0) share = (share / sum); else share = 0;
                        
                        let len = share * (localB - localA);
                        arr.push({
                            "startX": curX,
                            "endX": curX + len,
                            "eps": parseFloat(item.eps),
                            "sigma": parseFloat(item.sigma)
                        });
                        curX += len;
                    }
                    solver.stepwiseSegments = arr;

                    if (applyCallback) applyCallback();
                    root.close();
                }
            }
        }
    }
}
