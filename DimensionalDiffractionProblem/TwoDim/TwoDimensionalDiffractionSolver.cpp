#include "TwoDimensionalDiffractionSolver.h"
#include <cmath>
#include <iostream>
#include <vector>
#include <complex>
#include <algorithm>
#include <stdexcept>
#include <utility>
#include <QImage>
#include <omp.h>
#include <QtConcurrent>
#include <QFutureWatcher>
#include <QFile>
#include <QTextStream>
#include <QUrl>
#include <QFileInfo>
#include <QVariantMap>
#include <QVariantList>

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

#include <QMutex>
#include <QMutexLocker>

// Global Image maps accessible by ImageProvider
static QMutex g_imageMutex;
std::map<QString, QImage> &getGlobalImages() {
    static std::map<QString, QImage> images;
    return images;
}

QMutex &getGlobalImageMutex() {
    return g_imageMutex;
}

const double C_LIGHT = 3e8; 
const double MU_0 = 4.0 * M_PI * 1e-7;
const double EPS_0 = 8.8541878128e-12;

TwoDimensionalDiffractionSolver::TwoDimensionalDiffractionSolver(QObject *parent)
    : QObject(parent), m_radius(1.0), m_epsInner(4.0), m_epsOuter(1.0), m_sigma(0.0), m_frequency(3e8),
      m_boundX(2.0), m_boundY(2.0), m_nX(100), m_nY(100), m_amplitude(1.0), m_isCalculating(false),
      m_minField(0.0), m_maxField(1.0), m_minEnergy(0.0), m_maxEnergy(1.0),
      m_minAbsorption(0.0), m_maxAbsorption(1.0), m_minProfile(0.0), m_maxProfile(1.0),
      m_shapeType(Circle), m_kFunction(ByShape), m_shapeWidth(1.0), m_shapeHeight(0.5), m_rotationAngle(0.0),
      m_inputMode(Manual)
{
    // Initialize empty images
    QMutexLocker locker(&getGlobalImageMutex());
    getGlobalImages()["field"] = QImage(m_nX, m_nY, QImage::Format_RGB32);
    getGlobalImages()["energy"] = QImage(m_nX, m_nY, QImage::Format_RGB32);
    getGlobalImages()["absorption"] = QImage(m_nX, m_nY, QImage::Format_RGB32);
    getGlobalImages()["profile"] = QImage(m_nX, m_nY, QImage::Format_RGB32);
    getGlobalImages()["profile_preview"] = QImage(200, 200, QImage::Format_RGB32);

    connect(this, &TwoDimensionalDiffractionSolver::parametersChanged, this, &TwoDimensionalDiffractionSolver::updateProfilePreview);
    connect(this, &TwoDimensionalDiffractionSolver::shapeChanged, this, &TwoDimensionalDiffractionSolver::updateProfilePreview);
}

// ─── InputMode / CSV ────────────────────────────────────────────────────────

int TwoDimensionalDiffractionSolver::inputMode() const { return static_cast<int>(m_inputMode); }
void TwoDimensionalDiffractionSolver::setInputMode(int mode)
{
    InputMode m = static_cast<InputMode>(mode);
    if (m_inputMode != m) {
        m_inputMode = m;
        emit inputModeChanged();
        updateProfilePreview();
    }
}

QString TwoDimensionalDiffractionSolver::csvFileName() const { return m_csvFileName; }

// Utility: strip "file:///" prefix from QML URL
static QString urlToPath(const QString &fileUrl)
{
    QUrl url(fileUrl);
    return url.isLocalFile() ? url.toLocalFile() : fileUrl;
}

bool TwoDimensionalDiffractionSolver::loadCsvContour(const QString &fileUrl)
{
    QString path = urlToPath(fileUrl);
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return false;

    QTextStream in(&f);
    QVector<QPointF> pts;
    bool firstLine = true;
    while (!in.atEnd()) {
        QString line = in.readLine().trimmed();
        if (line.isEmpty()) continue;
        if (firstLine) { firstLine = false; continue; } // skip header
        QStringList parts = line.split(',');
        if (parts.size() < 2) continue;
        bool okX, okY;
        double x = parts[0].trimmed().toDouble(&okX);
        double y = parts[1].trimmed().toDouble(&okY);
        if (okX && okY) pts.append(QPointF(x, y));
    }
    if (pts.size() < 3) return false;

    // Derive bounding box and update grid to fit the contour data
    double xMin = pts[0].x(), xMax = pts[0].x();
    double yMin = pts[0].y(), yMax = pts[0].y();
    for (const auto &p : pts) {
        xMin = std::min(xMin, p.x()); xMax = std::max(xMax, p.x());
        yMin = std::min(yMin, p.y()); yMax = std::max(yMax, p.y());
    }
    double margin = std::max((xMax - xMin), (yMax - yMin)) * 0.25;
    double newBoundX = std::max(std::abs(xMin), std::abs(xMax)) + margin;
    double newBoundY = std::max(std::abs(yMin), std::abs(yMax)) + margin;
    m_boundX = newBoundX;
    m_boundY = newBoundY;

    m_contourPoints = pts;
    m_csvFileName = QFileInfo(path).fileName();
    m_inputMode = CsvContour;
    emit inputModeChanged();
    emit csvDataLoaded();
    emit parametersChanged();
    updateProfilePreview();
    return true;
}

bool TwoDimensionalDiffractionSolver::loadCsvPointCloud(const QString &fileUrl)
{
    QString path = urlToPath(fileUrl);
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return false;

    QTextStream in(&f);
    std::vector<double> xs, ys, epss, sigs;
    bool firstLine = true;
    while (!in.atEnd()) {
        QString line = in.readLine().trimmed();
        if (line.isEmpty()) continue;
        if (firstLine) { firstLine = false; continue; }
        QStringList parts = line.split(',');
        if (parts.size() < 4) continue;
        bool ok1,ok2,ok3,ok4;
        double x  = parts[0].trimmed().toDouble(&ok1);
        double y  = parts[1].trimmed().toDouble(&ok2);
        double ep = parts[2].trimmed().toDouble(&ok3);
        double sg = parts[3].trimmed().toDouble(&ok4);
        if (ok1&&ok2&&ok3&&ok4) { xs.push_back(x); ys.push_back(y); epss.push_back(ep); sigs.push_back(sg); }
    }
    if (xs.size() < 4) return false;

    // Determine bounding box
    double xMin = *std::min_element(xs.begin(), xs.end());
    double xMax = *std::max_element(xs.begin(), xs.end());
    double yMin = *std::min_element(ys.begin(), ys.end());
    double yMax = *std::max_element(ys.begin(), ys.end());

    // Detect unique x/y counts to build a regular grid
    std::vector<double> uxs = xs, uys = ys;
    std::sort(uxs.begin(), uxs.end()); uxs.erase(std::unique(uxs.begin(), uxs.end()), uxs.end());
    std::sort(uys.begin(), uys.end()); uys.erase(std::unique(uys.begin(), uys.end()), uys.end());
    int gNx = static_cast<int>(uxs.size());
    int gNy = static_cast<int>(uys.size());

    // CSV must define at least a 2x2 regular grid for bilinear interpolation
    if (gNx < 2 || gNy < 2) return false;

    // Build regular grid arrays
    PointCloudData cd;
    cd.xMin = xMin; cd.xMax = xMax;
    cd.yMin = yMin; cd.yMax = yMax;
    cd.gridNx = gNx; cd.gridNy = gNy;
    cd.dx = (xMax - xMin) / (gNx - 1);
    cd.dy = (yMax - yMin) / (gNy - 1);
    if (cd.dx <= 0.0 || cd.dy <= 0.0) return false;

    const size_t total = static_cast<size_t>(gNx) * static_cast<size_t>(gNy);
    cd.eps.assign(total, m_epsOuter);
    cd.sigma.assign(total, 0.0);

    for (int i = 0; i < (int)xs.size(); ++i) {
        int ix = (int)std::round((xs[i] - xMin) / cd.dx);
        int iy = (int)std::round((ys[i] - yMin) / cd.dy);
        ix = std::max(0, std::min(ix, gNx - 1));
        iy = std::max(0, std::min(iy, gNy - 1));
        cd.eps [static_cast<size_t>(iy) * gNx + ix] = epss[i];
        cd.sigma[static_cast<size_t>(iy) * gNx + ix] = sigs[i];
    }
    cd.valid = true;
    m_cloudData = cd;

    // Update simulation bounds to match CSV data bounds
    double margin = std::max((xMax - xMin), (yMax - yMin)) * 0.1;
    m_boundX = std::max(std::abs(xMin), std::abs(xMax)) + margin;
    m_boundY = std::max(std::abs(yMin), std::abs(yMax)) + margin;

    m_csvFileName = QFileInfo(path).fileName();
    m_inputMode = CsvPointCloud;
    emit inputModeChanged();
    emit csvDataLoaded();
    emit parametersChanged();
    updateProfilePreview();
    return true;
}

void TwoDimensionalDiffractionSolver::clearCsvData()
{
    m_contourPoints.clear();
    m_cloudData.valid = false;
    m_csvFileName.clear();
    m_inputMode = Manual;
    emit inputModeChanged();
    emit csvDataLoaded();
    updateProfilePreview();
}

// Ray-casting algorithm: point-in-polygon
bool TwoDimensionalDiffractionSolver::isInContour(double x, double y) const
{
    int n = m_contourPoints.size();
    if (n < 3) return false;
    bool inside = false;
    for (int i = 0, j = n - 1; i < n; j = i++) {
        double xi = m_contourPoints[i].x(), yi = m_contourPoints[i].y();
        double xj = m_contourPoints[j].x(), yj = m_contourPoints[j].y();
        if (((yi > y) != (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi) + xi))
            inside = !inside;
    }
    return inside;
}

// Bilinear interpolation for point-cloud eps
double TwoDimensionalDiffractionSolver::interpolateCloudEps(double x, double y) const
{
    const auto &cd = m_cloudData;
    if (!cd.valid || cd.gridNx < 2 || cd.gridNy < 2 || cd.dx <= 0.0 || cd.dy <= 0.0)
        return m_epsOuter;
    if (x < cd.xMin || x > cd.xMax || y < cd.yMin || y > cd.yMax) return m_epsOuter;
    double fx = (x - cd.xMin) / cd.dx;
    double fy = (y - cd.yMin) / cd.dy;
    int ix = std::max(0, std::min((int)fx, cd.gridNx - 2));
    int iy = std::max(0, std::min((int)fy, cd.gridNy - 2));
    double tx = fx - ix, ty = fy - iy;
    if (tx < 0) tx = 0; if (tx > 1) tx = 1;
    if (ty < 0) ty = 0; if (ty > 1) ty = 1;
    double v00 = cd.eps[(size_t)iy     * cd.gridNx + ix];
    double v10 = cd.eps[(size_t)iy     * cd.gridNx + ix + 1];
    double v01 = cd.eps[(size_t)(iy+1) * cd.gridNx + ix];
    double v11 = cd.eps[(size_t)(iy+1) * cd.gridNx + ix + 1];
    return v00*(1-tx)*(1-ty) + v10*tx*(1-ty) + v01*(1-tx)*ty + v11*tx*ty;
}

// Bilinear interpolation for point-cloud sigma
double TwoDimensionalDiffractionSolver::interpolateCloudSigma(double x, double y) const
{
    const auto &cd = m_cloudData;
    if (!cd.valid || cd.gridNx < 2 || cd.gridNy < 2 || cd.dx <= 0.0 || cd.dy <= 0.0)
        return 0.0;
    if (x < cd.xMin || x > cd.xMax || y < cd.yMin || y > cd.yMax) return 0.0;
    double fx = (x - cd.xMin) / cd.dx;
    double fy = (y - cd.yMin) / cd.dy;
    int ix = std::max(0, std::min((int)fx, cd.gridNx - 2));
    int iy = std::max(0, std::min((int)fy, cd.gridNy - 2));
    double tx = fx - ix, ty = fy - iy;
    if (tx < 0) tx = 0; if (tx > 1) tx = 1;
    if (ty < 0) ty = 0; if (ty > 1) ty = 1;
    double v00 = cd.sigma[(size_t)iy     * cd.gridNx + ix];
    double v10 = cd.sigma[(size_t)iy     * cd.gridNx + ix + 1];
    double v01 = cd.sigma[(size_t)(iy+1) * cd.gridNx + ix];
    double v11 = cd.sigma[(size_t)(iy+1) * cd.gridNx + ix + 1];
    return v00*(1-tx)*(1-ty) + v10*tx*(1-ty) + v01*(1-tx)*ty + v11*tx*ty;
}

TwoDimensionalDiffractionSolver::ShapeType TwoDimensionalDiffractionSolver::shapeType() const { return m_shapeType; }
void TwoDimensionalDiffractionSolver::setShapeType(ShapeType type) { if (m_shapeType != type) { m_shapeType = type; emit shapeChanged(); } }

TwoDimensionalDiffractionSolver::KFunctionType TwoDimensionalDiffractionSolver::kFunction() const { return m_kFunction; }
void TwoDimensionalDiffractionSolver::setKFunction(KFunctionType type) { if (m_kFunction != type) { m_kFunction = type; emit shapeChanged(); } }

double TwoDimensionalDiffractionSolver::shapeWidth() const { return m_shapeWidth; }
void TwoDimensionalDiffractionSolver::setShapeWidth(double val) { if (m_shapeWidth != val) { m_shapeWidth = val; emit shapeChanged(); } }

double TwoDimensionalDiffractionSolver::shapeHeight() const { return m_shapeHeight; }
void TwoDimensionalDiffractionSolver::setShapeHeight(double val) { if (m_shapeHeight != val) { m_shapeHeight = val; emit shapeChanged(); } }

double TwoDimensionalDiffractionSolver::rotationAngle() const { return m_rotationAngle; }
void TwoDimensionalDiffractionSolver::setRotationAngle(double val) { if (m_rotationAngle != val) { m_rotationAngle = val; emit shapeChanged(); } }

double TwoDimensionalDiffractionSolver::radius() const { return m_radius; }
void TwoDimensionalDiffractionSolver::setRadius(double val) { if (m_radius != val) { m_radius = val; emit parametersChanged(); } }

double TwoDimensionalDiffractionSolver::epsInner() const { return m_epsInner; }
void TwoDimensionalDiffractionSolver::setEpsInner(double val) { if (m_epsInner != val) { m_epsInner = val; emit parametersChanged(); } }

double TwoDimensionalDiffractionSolver::epsOuter() const { return m_epsOuter; }
void TwoDimensionalDiffractionSolver::setEpsOuter(double val) { if (m_epsOuter != val) { m_epsOuter = val; emit parametersChanged(); } }

double TwoDimensionalDiffractionSolver::sigma() const { return m_sigma; }
void TwoDimensionalDiffractionSolver::setSigma(double val) { if (m_sigma != val) { m_sigma = val; emit parametersChanged(); } }

double TwoDimensionalDiffractionSolver::frequency() const { return m_frequency; }
void TwoDimensionalDiffractionSolver::setFrequency(double val) { if (m_frequency != val) { m_frequency = val; emit parametersChanged(); } }

double TwoDimensionalDiffractionSolver::boundX() const { return m_boundX; }
void TwoDimensionalDiffractionSolver::setBoundX(double val) { if (m_boundX != val) { m_boundX = val; emit parametersChanged(); } }

double TwoDimensionalDiffractionSolver::boundY() const { return m_boundY; }
void TwoDimensionalDiffractionSolver::setBoundY(double val) { if (m_boundY != val) { m_boundY = val; emit parametersChanged(); } }

int TwoDimensionalDiffractionSolver::nX() const { return m_nX; }
void TwoDimensionalDiffractionSolver::setNX(int val) { if (m_nX != val) { m_nX = val; emit parametersChanged(); } }

int TwoDimensionalDiffractionSolver::nY() const { return m_nY; }
void TwoDimensionalDiffractionSolver::setNY(int val) { if (m_nY != val) { m_nY = val; emit parametersChanged(); } }

double TwoDimensionalDiffractionSolver::amplitude() const { return m_amplitude; }
void TwoDimensionalDiffractionSolver::setAmplitude(double val) { if (m_amplitude != val) { m_amplitude = val; emit parametersChanged(); } }

bool TwoDimensionalDiffractionSolver::isCalculating() const { return m_isCalculating; }

double TwoDimensionalDiffractionSolver::minField() const { return m_minField; }
double TwoDimensionalDiffractionSolver::maxField() const { return m_maxField; }
double TwoDimensionalDiffractionSolver::minEnergy() const { return m_minEnergy; }
double TwoDimensionalDiffractionSolver::maxEnergy() const { return m_maxEnergy; }
double TwoDimensionalDiffractionSolver::minAbsorption() const { return m_minAbsorption; }
double TwoDimensionalDiffractionSolver::maxAbsorption() const { return m_maxAbsorption; }
double TwoDimensionalDiffractionSolver::minProfile() const { return m_minProfile; }
double TwoDimensionalDiffractionSolver::maxProfile() const { return m_maxProfile; }

double TwoDimensionalDiffractionSolver::sigmaExt() const   { return m_sigmaExt; }
double TwoDimensionalDiffractionSolver::sigmaScat() const  { return m_sigmaScat; }
double TwoDimensionalDiffractionSolver::sigmaAbs() const   { return m_sigmaAbs; }
double TwoDimensionalDiffractionSolver::energyResidual() const { return m_energyResidual; }
bool   TwoDimensionalDiffractionSolver::energyConserved() const { return m_energyConserved; }
double TwoDimensionalDiffractionSolver::l2Error() const    { return m_l2Error; }
double TwoDimensionalDiffractionSolver::maxError() const   { return m_maxError; }
double TwoDimensionalDiffractionSolver::meanError() const  { return m_meanError; }
double TwoDimensionalDiffractionSolver::relativeError() const { return m_relativeError; }
bool   TwoDimensionalDiffractionSolver::hasErrorData() const  { return m_hasErrorData; }
bool   TwoDimensionalDiffractionSolver::isDebugBuild() const  {
#ifdef NDEBUG
    return false;
#else
    return true;
#endif
}

QString TwoDimensionalDiffractionSolver::profileTitle() const {
#ifndef NDEBUG
    if (m_inputMode == Manual && m_shapeType == Circle && m_kFunction == ByShape) {
        return "Разность |Аналитическое решение - Численное решение|";
    }
#endif
    return "Распределение коэффициента k(eps)";
}

QString TwoDimensionalDiffractionSolver::absorptionTitle() const {
#ifndef NDEBUG
    if (m_inputMode == Manual && m_shapeType == Circle && m_kFunction == ByShape && m_sigma == 0.0) {
        return "Аналитическое решение [В/м]";
    }
#endif
    return "Поглощенная энергия [Вт/м³]";
}

void TwoDimensionalDiffractionSolver::calculateAsync()
{
    if (m_isCalculating) return;

    m_isCalculating = true;
    emit isCalculatingChanged();

    (void)QtConcurrent::run([this]() {
        this->calculate();
    });
}

// Helper: complex Bessel numeric integration
static std::complex<double> complexBesselJ(int n, std::complex<double> z) {
    const int steps = 200;
    std::complex<double> sum(0.0, 0.0);
    double dtau = M_PI / steps;
    for (int i = 0; i <= steps; ++i) {
        double tau = i * dtau;
        double weight = (i == 0 || i == steps) ? 0.5 : 1.0;
        sum += weight * std::cos(n * tau - z * std::sin(tau));
    }
    return sum * (dtau / M_PI);
}

// Helper: complex derivative
static std::complex<double> complexBesselJPrime(int n, std::complex<double> z) {
    return 0.5 * (complexBesselJ(n - 1, z) - complexBesselJ(n + 1, z));
}

// Hankel functions of the first kind, real argument >= 0.
//   H_0^(1)(z) = J_0(z) + i Y_0(z),  H_1^(1)(z) = J_1(z) + i Y_1(z).
// Logarithmic singularity at z = 0 is suppressed by a tiny floor — the
// diagonal element of the VIE matrix is computed analytically (Richmond
// regularisation), so this fallback is only a guard against accidental zero
// argument.
static std::complex<double> hankel0_real(double z) {
    if (z < 1e-15) z = 1e-15;
    return std::complex<double>(std::cyl_bessel_j(0, z),
                                std::cyl_neumann(0, z));
}
static std::complex<double> hankel1_real(double z) {
    if (z < 1e-15) z = 1e-15;
    return std::complex<double>(std::cyl_bessel_j(1, z),
                                std::cyl_neumann(1, z));
}

// Dense Gaussian elimination with partial pivoting for a complex linear
// system (I - K) u = u0. The trailing-update loop (the inner triple) is
// parallelised across rows via OpenMP — that's where ~95% of the O(N^3)
// work lives, and the rows are independent within a single column-step.
static std::vector<std::complex<double>>
solveGaussDense(std::vector<std::vector<std::complex<double>>> A,
                std::vector<std::complex<double>> b) {
    const long long n = static_cast<long long>(A.size());
    if (n == 0) return {};
    for (long long col = 0; col < n; ++col) {
        long long piv = col;
        double maxv = std::abs(A[col][col]);
        for (long long row = col + 1; row < n; ++row) {
            double v = std::abs(A[row][col]);
            if (v > maxv) { maxv = v; piv = row; }
        }
        if (maxv < 1e-14)
            throw std::runtime_error("VIE matrix is singular");
        if (piv != col) { std::swap(A[col], A[piv]); std::swap(b[col], b[piv]); }
        const std::complex<double> diag = A[col][col];
        #pragma omp parallel for schedule(static)
        for (long long row = col + 1; row < n; ++row) {
            std::complex<double> f = A[row][col] / diag;
            b[row] -= f * b[col];
            std::complex<double> *Arow = A[row].data();
            const std::complex<double> *Acol = A[col].data();
            for (long long j = col; j < n; ++j) Arow[j] -= f * Acol[j];
        }
    }
    std::vector<std::complex<double>> x(n);
    for (long long i = n - 1; i >= 0; --i) {
        std::complex<double> s = b[i];
        const std::complex<double> *Ai = A[i].data();
        for (long long j = i + 1; j < n; ++j) s -= Ai[j] * x[j];
        x[i] = s / A[i][i];
    }
    return x;
}

// Colormap mapping (Jet-like)
static QRgb valueToJetRgb(double val, double min, double max) {
    double v = (val - min) / (max - min + 1e-12);
    if (v < 0.0) v = 0.0;
    if (v > 1.0) v = 1.0;
    
    double r = 0, g = 0, b = 0;
    if (v < 0.25) { r=0; g=4*v; b=1; }
    else if (v < 0.5) { r=0; g=1; b=1-4*(v-0.25); }
    else if (v < 0.75) { r=4*(v-0.5); g=1; b=0; }
    else { r=1; g=1-4*(v-0.75); b=0; }
    
    return qRgb((int)(r*255), (int)(g*255), (int)(b*255));
}

// Helper: check if point is inside shape
bool TwoDimensionalDiffractionSolver::isInShape(double x, double y) const {
    // Apply rotation
    double rad = m_rotationAngle * M_PI / 180.0;
    double xr = x * std::cos(rad) + y * std::sin(rad);
    double yr = -x * std::sin(rad) + y * std::cos(rad);

    if (m_shapeType == Circle) {
        return (x*x + y*y) <= m_radius * m_radius;
    } else if (m_shapeType == Oval) {
        double a = m_shapeWidth / 2.0;
        double b = m_shapeHeight / 2.0;
        return (xr*xr)/(a*a) + (yr*yr)/(b*b) <= 1.0;
    } else if (m_shapeType == Square) {
        double a = m_shapeWidth / 2.0;
        double b = m_shapeHeight / 2.0;
        return std::abs(xr) <= a && std::abs(yr) <= b;
    }
    return false;
}

void TwoDimensionalDiffractionSolver::updateProfilePreview() {
    int nx = 200, ny = 200;
    std::vector<double> prof(nx * ny);
    double dx = 2.0 * m_boundX / nx;
    double dy = 2.0 * m_boundY / ny;
    double minP = 1e9, maxP = -1e9;

    for (int iy=0; iy<ny; ++iy) {
        for (int ix=0; ix<nx; ++ix) {
            double x = -m_boundX + (ix + 0.5) * dx;
            double y = -m_boundY + (iy + 0.5) * dy;
            double cur_eps = m_epsOuter;

            if (m_inputMode == CsvContour) {
                if (isInContour(x, y)) cur_eps = m_epsInner;
            } else if (m_inputMode == CsvPointCloud) {
                cur_eps = interpolateCloudEps(x, y);
            } else {
                // Manual mode
                if (isInShape(x, y)) {
                    if (m_kFunction == ByShape) {
                        cur_eps = m_epsInner;
                    } else if (m_kFunction == LinearGradient) {
                        double norm_x = (x + m_boundX) / (2.0 * m_boundX);
                        cur_eps = m_epsOuter + (m_epsInner - m_epsOuter) * norm_x;
                    } else if (m_kFunction == GaussianSpot) {
                        double scale = (m_shapeType == Circle) ? m_radius : m_shapeWidth / 2.0;
                        double g = std::exp(-(x*x + y*y) / (scale * scale));
                        cur_eps = m_epsOuter + (m_epsInner - m_epsOuter) * g;
                    } else if (m_kFunction == PeriodicGrating) {
                        double val = std::sin(2.0 * M_PI * x / (m_shapeWidth / 4.0));
                        if (val > 0) cur_eps = m_epsInner;
                    }
                }
            }
            prof[iy*nx + ix] = cur_eps;
            if (cur_eps < minP) minP = cur_eps;
            if (cur_eps > maxP) maxP = cur_eps;
        }
    }
    
    if (minP == maxP) { minP = 1.0; maxP = std::max(1.1, maxP); }
    
    QImage imgProf(nx, ny, QImage::Format_RGB32);
    for (int iy=0; iy<ny; ++iy) {
        QRgb *line = (QRgb*)imgProf.scanLine(iy);
        for (int ix=0; ix<nx; ++ix) {
            line[ix] = valueToJetRgb(prof[iy*nx + ix], minP, maxP);
        }
    }
    
    {
        QMutexLocker locker(&getGlobalImageMutex());
        getGlobalImages()["profile_preview"] = imgProf;
    }
    emit profilePreviewUpdated();
}

void TwoDimensionalDiffractionSolver::calculate()
{
    try {
        // Reset per-call output flags. Anything set inside the try body will
        // remain false if we throw before that point — important for the
        // convergence loop, which treats m_hasErrorData as success indicator.
        m_hasErrorData = false;
        // ====================================================================
        // 2D scattering by an inhomogeneous penetrable body solved via the
        // Volume Integral Equation (Lippmann-Schwinger / Fredholm of 2nd kind):
        //
        //     u(r) = u0(r) + (i k0^2 / 4) ∫∫_V χ(r') H_0^(1)(k0 |r-r'|) u(r') dr'
        //
        // where χ(r) = n^2(r) - 1 is the contrast referred to the background
        // medium (n = sqrt(eps_eff/eps_outer)). Discretisation uses square
        // pulse-basis cells with the diagonal element regularised by
        // Richmond's equal-area-disk trick (J.H.Richmond, IEEE TAP 13(3),1965).
        // The dense (I-K) matrix is assembled over body cells only and solved
        // by Gaussian elimination with partial pivoting.
        // ====================================================================

        const double omega = 2.0 * M_PI * m_frequency;
        const double k0_vac = omega / C_LIGHT;
        // Background wavenumber (vacuum if epsOuter == 1).
        const double k0 = k0_vac * std::sqrt(m_epsOuter);
        const std::complex<double> i_unit(0.0, 1.0);
        const double W1_A0 = m_amplitude;

        const double dx = 2.0 * m_boundX / m_nX;
        const double dy = 2.0 * m_boundY / m_nY;
        const double dS = dx * dy;
        const double a_eq = std::sqrt(dS / M_PI);
        const int N_total = m_nX * m_nY;

        std::vector<double> fieldData(N_total, 0.0);
        std::vector<double> energyData(N_total, 0.0);
        std::vector<double> absorptionData(N_total, 0.0);
        std::vector<double> profileData(N_total, 0.0);

        // ---- Step 1. Per-cell eps, sigma, contrast chi; locate body cells.
        std::vector<double> eps_cell(N_total, m_epsOuter);
        std::vector<double> sig_cell(N_total, 0.0);
        std::vector<std::complex<double>> chi(N_total);
        std::vector<int> inside_idx; inside_idx.reserve(N_total / 4);

        auto cellEpsSig = [&](double x, double y, double &out_eps, double &out_sig) {
            out_eps = m_epsOuter; out_sig = 0.0;
            if (m_inputMode == CsvPointCloud) {
                out_eps = interpolateCloudEps(x, y);
                out_sig = interpolateCloudSigma(x, y);
                return;
            }
            if (m_inputMode == CsvContour) {
                if (isInContour(x, y)) { out_eps = m_epsInner; out_sig = m_sigma; }
                return;
            }
            if (!isInShape(x, y)) return;
            switch (m_kFunction) {
            case ByShape:
                out_eps = m_epsInner; out_sig = m_sigma; break;
            case LinearGradient: {
                double nx = (x + m_boundX) / (2.0 * m_boundX);
                out_eps = m_epsOuter + (m_epsInner - m_epsOuter) * nx;
                out_sig = m_sigma * nx;
                break;
            }
            case GaussianSpot: {
                double scale = (m_shapeType == Circle) ? m_radius : m_shapeWidth / 2.0;
                double g = std::exp(-(x * x + y * y) / (scale * scale));
                out_eps = m_epsOuter + (m_epsInner - m_epsOuter) * g;
                out_sig = m_sigma * g;
                break;
            }
            case PeriodicGrating: {
                double v = std::sin(2.0 * M_PI * x / (m_shapeWidth / 4.0));
                if (v > 0) { out_eps = m_epsInner; out_sig = m_sigma; }
                break;
            }
            }
        };

        for (int i = 0; i < N_total; ++i) {
            int ix = i % m_nX, iy = i / m_nX;
            double x = -m_boundX + (ix + 0.5) * dx;
            double y = -m_boundY + (iy + 0.5) * dy;
            double el, sl;
            cellEpsSig(x, y, el, sl);
            eps_cell[i] = el; sig_cell[i] = sl;
            std::complex<double> n2(el / m_epsOuter,
                                    sl / (omega * EPS_0 * m_epsOuter));
            chi[i] = n2 - 1.0;
            profileData[i] = el;
            if (std::abs(chi[i]) > 1e-12) inside_idx.push_back(i);
        }
        const int N = static_cast<int>(inside_idx.size());

        // ---- Memory guard. The (I − K) matrix is N×N complex doubles. For
        // a fine grid it can blow past available RAM and trigger page-thrash
        // (one user reported "frozen all night" with an 800×800 grid →
        // ~250 GB matrix). Refuse early with a clear message instead.
        constexpr double kMaxMatrixGB = 4.0;
        const double matrixGB = double(N) * double(N)
                                * double(sizeof(std::complex<double>))
                                / (1024.0 * 1024.0 * 1024.0);
        if (N > 0 && matrixGB > kMaxMatrixGB) {
            char buf[512];
            std::snprintf(buf, sizeof(buf),
                "Сетка %d x %d даёт %d ячеек внутри тела; матрица VIE заняла бы "
                "%.1f ГБ (лимит %.1f ГБ). Уменьшите nX/nY либо размер расчётной "
                "области.",
                m_nX, m_nY, N, matrixGB, kMaxMatrixGB);
            throw std::runtime_error(buf);
        }

        // ---- Step 2. Incident field (plane wave from the left, e^{-i ω t}).
        std::vector<std::complex<double>> u0_full(N_total);
        for (int i = 0; i < N_total; ++i) {
            int ix = i % m_nX;
            double x = -m_boundX + (ix + 0.5) * dx;
            u0_full[i] = W1_A0 * std::exp(i_unit * (k0 * x));
        }

        // ---- Step 3. Pre-collect coordinates / chi / u0 over body cells.
        std::vector<double> x_in(N), y_in(N);
        std::vector<std::complex<double>> chi_in(N), u0_in(N);
        for (int p = 0; p < N; ++p) {
            int g = inside_idx[p];
            int ix = g % m_nX, iy = g / m_nX;
            x_in[p] = -m_boundX + (ix + 0.5) * dx;
            y_in[p] = -m_boundY + (iy + 0.5) * dy;
            chi_in[p] = chi[g];
            u0_in[p] = u0_full[g];
        }

        // Self-term (Richmond regularisation): replace square cell by an
        // equal-area disk of radius a_eq and integrate H_0^(1) in polar
        // coordinates using d/dz [z H_1^(1)(z)] = z H_0^(1)(z):
        //   M_self = (2 π a / k0) H_1^(1)(k0 a) + 4 i / k0^2.
        const std::complex<double> M_self =
            std::complex<double>(2.0 * M_PI * a_eq / k0, 0.0)
                * hankel1_real(k0 * a_eq)
            + std::complex<double>(0.0, 4.0 / (k0 * k0));
        const std::complex<double> coef =
            std::complex<double>(0.0, k0 * k0 / 4.0);

        // ---- Step 4. Assemble (I - K) and solve the dense system.
        std::vector<std::complex<double>> u_in;
        if (N > 0) {
            std::vector<std::vector<std::complex<double>>> A(
                N, std::vector<std::complex<double>>(N));
            std::vector<std::complex<double>> rhs(N);
            #pragma omp parallel for schedule(static)
            for (int p = 0; p < N; ++p) {
                rhs[p] = u0_in[p];
                double xp = x_in[p], yp = y_in[p];
                for (int q = 0; q < N; ++q) {
                    std::complex<double> Kpq;
                    if (p == q) {
                        Kpq = coef * chi_in[q] * M_self;
                    } else {
                        double rho = std::hypot(xp - x_in[q], yp - y_in[q]);
                        Kpq = coef * chi_in[q] * hankel0_real(k0 * rho) * dS;
                    }
                    A[p][q] = (p == q ? std::complex<double>(1.0, 0.0)
                                      : std::complex<double>(0.0, 0.0))
                              - Kpq;
                }
            }
            u_in = solveGaussDense(std::move(A), std::move(rhs));
        }

        // ---- Step 5. Reconstruct the full field on every grid cell.
        std::vector<int> inside_of(N_total, -1);
        for (int p = 0; p < N; ++p) inside_of[inside_idx[p]] = p;
        std::vector<std::complex<double>> u_full(N_total);
        #pragma omp parallel for schedule(static)
        for (int i = 0; i < N_total; ++i) {
            int ix = i % m_nX, iy = i / m_nX;
            double xi = -m_boundX + (ix + 0.5) * dx;
            double yi = -m_boundY + (iy + 0.5) * dy;
            int self_p = inside_of[i];
            std::complex<double> sum(0.0, 0.0);
            for (int q = 0; q < N; ++q) {
                std::complex<double> Kiq;
                if (q == self_p) {
                    Kiq = coef * chi_in[q] * M_self;
                } else {
                    double rho = std::hypot(xi - x_in[q], yi - y_in[q]);
                    Kiq = coef * chi_in[q] * hankel0_real(k0 * rho) * dS;
                }
                sum += Kiq * u_in[q];
            }
            u_full[i] = u0_full[i] + sum;
        }

        // ---- Step 6. Energy density and dissipation maps.
        //   w(r) = 0.5 (|u|^2 + |∇u|^2 / |k|^2)   [normalised]
        //   Q(r) = Im(n^2(r)) |u(r)|^2            [normalised dissipation]
        // Gradient is computed by central differences (one-sided at borders).
        auto idx2 = [&](int ix, int iy) { return iy * m_nX + ix; };
        #pragma omp parallel for schedule(static)
        for (int iy = 0; iy < m_nY; ++iy) {
            for (int ix = 0; ix < m_nX; ++ix) {
                int i = idx2(ix, iy);
                int ixp = std::min(ix + 1, m_nX - 1);
                int ixm = std::max(ix - 1, 0);
                int iyp = std::min(iy + 1, m_nY - 1);
                int iym = std::max(iy - 1, 0);
                std::complex<double> ux =
                    (u_full[idx2(ixp, iy)] - u_full[idx2(ixm, iy)])
                    / std::complex<double>((ixp - ixm) * dx, 0.0);
                std::complex<double> uy =
                    (u_full[idx2(ix, iyp)] - u_full[idx2(ix, iym)])
                    / std::complex<double>((iyp - iym) * dy, 0.0);
                std::complex<double> n2(eps_cell[i] / m_epsOuter,
                                        sig_cell[i] / (omega * EPS_0 * m_epsOuter));
                double k2_mag = std::norm(n2) * k0 * k0;
                if (k2_mag < 1e-30) k2_mag = k0 * k0;
                double grad2 = std::norm(ux) + std::norm(uy);
                fieldData[i] = std::abs(u_full[i]);
                energyData[i] = 0.5 * (std::norm(u_full[i]) + grad2 / k2_mag);
                absorptionData[i] = std::imag(n2) * std::norm(u_full[i]);
            }
        }

        // ---- Step 7 (verification, DEBUG ONLY). Manual + Circle + ByShape:
        // compute the analytical Mie series in parallel, write |u_VIE| - |u_Mie|
        // into profileData (error map), and copy |u_Mie| into absorptionData
        // when sigma == 0 so the user can directly inspect the analytical
        // reference field. The Mie pass is expensive — skipped in release.
#ifndef NDEBUG
        if (m_inputMode == Manual && m_shapeType == Circle && m_kFunction == ByShape) {
            const double k1_real = k0;
            const std::complex<double> k1(k1_real, 0.0);
            const std::complex<double> k2_sq(k0_vac * k0_vac * m_epsInner,
                                             omega * MU_0 * m_sigma);
            const std::complex<double> k2 = std::sqrt(k2_sq);

            const int N_terms = std::max(50, (int)(k0 * m_radius) + 30);
            std::vector<std::complex<double>> Bn(N_terms + 1), Cn(N_terms + 1);
            for (int n = 0; n <= N_terms; ++n) {
                double jn  = std::cyl_bessel_j(n, k1_real * m_radius);
                double jnp = 0.5 * (std::cyl_bessel_j(n - 1, k1_real * m_radius)
                                    - std::cyl_bessel_j(n + 1, k1_real * m_radius));
                double yn  = std::cyl_neumann(n, k1_real * m_radius);
                double ynp = 0.5 * (std::cyl_neumann(n - 1, k1_real * m_radius)
                                    - std::cyl_neumann(n + 1, k1_real * m_radius));
                std::complex<double> hn(jn, yn);
                std::complex<double> hnp(jnp, ynp);
                std::complex<double> jnk2  = complexBesselJ(n, k2 * m_radius);
                std::complex<double> jnpk2 = complexBesselJPrime(n, k2 * m_radius);

                std::complex<double> num_B = k2 * jnpk2 * jn - k1 * jnk2 * jnp;
                std::complex<double> den   = k1 * jnk2 * hnp - k2 * jnpk2 * hn;
                Bn[n] = W1_A0 * num_B / den;
                std::complex<double> num_C = k1 * (jn * hnp - jnp * hn);
                Cn[n] = W1_A0 * num_C / den;
            }

            std::vector<double> mieAbs(N_total, 0.0);
            #pragma omp parallel for schedule(static)
            for (int iy = 0; iy < m_nY; ++iy) {
                double y = -m_boundY + (iy + 0.5) * dy;
                for (int ix = 0; ix < m_nX; ++ix) {
                    double x = -m_boundX + (ix + 0.5) * dx;
                    double r = std::hypot(x, y);
                    double alpha = std::atan2(y, x);
                    bool inside = (r <= m_radius);
                    std::complex<double> u_mie(0.0, 0.0);
                    for (int n = 0; n <= N_terms; ++n) {
                        std::complex<double> ipow = std::pow(i_unit, n);
                        std::complex<double> term;
                        if (inside) {
                            std::complex<double> jr = complexBesselJ(n, k2 * r);
                            term = Cn[n] * ipow * jr;
                        } else {
                            double jnr = std::cyl_bessel_j(n, k1_real * r);
                            double ynr = std::cyl_neumann(n, k1_real * r);
                            std::complex<double> hnr(jnr, ynr);
                            term = ipow * (W1_A0 * jnr + Bn[n] * hnr);
                        }
                        double f = (n == 0) ? 1.0 : 2.0 * std::cos(n * alpha);
                        u_mie += term * f;
                    }
                    mieAbs[idx2(ix, iy)] = std::abs(u_mie);
                }
            }
            // Verification metrics — collected over the entire simulation grid.
            double sumAbs = 0.0, sumAbsSq = 0.0, maxAbsErr = 0.0, sumMieSq = 0.0;
            for (int i = 0; i < N_total; ++i) {
                double e = std::abs(mieAbs[i] - fieldData[i]);
                profileData[i] = e;
                sumAbs   += e;
                sumAbsSq += e * e;
                maxAbsErr = std::max(maxAbsErr, e);
                sumMieSq += mieAbs[i] * mieAbs[i];
            }
            const double cellArea = dS;
            m_l2Error      = std::sqrt(sumAbsSq * cellArea);
            m_maxError     = maxAbsErr;
            m_meanError    = sumAbs / std::max(1, N_total);
            m_relativeError = (sumMieSq > 0.0)
                              ? std::sqrt(sumAbsSq / sumMieSq) : 0.0;
            m_hasErrorData = true;

            // For lossless verification (sigma == 0), Q == 0 everywhere — replace
            // the absorption pane with the analytical |u_Mie| reference.
            if (m_sigma == 0.0) {
                for (int i = 0; i < N_total; ++i) {
                    absorptionData[i] = mieAbs[i];
                }
            }
        } else {
            m_hasErrorData = false;
            m_l2Error = m_maxError = m_meanError = m_relativeError = 0.0;
        }
#else
        m_hasErrorData = false;
        m_l2Error = m_maxError = m_meanError = m_relativeError = 0.0;
#endif // NDEBUG

        // ---- Step 8. Energy conservation diagnostics (skipped in quiet mode).
        // Form factor F(theta) = sum_q chi_q u_q exp(-i k0 (cos t * x_q + sin t * y_q)) dS
        // Optical theorem (under e^{-iωt}):  sigma_ext = k0 * Im[F(0)]
        // Absorption:                         sigma_abs = k0 * sum_q Im(n^2_q) |u_q|^2 dS
        // Far-field scat:                     sigma_scat = (k0^3/(8 pi)) * integral |F(theta)|^2 d theta
        // Balance check:                      residual = |sigma_ext - sigma_scat - sigma_abs| / sigma_ext
        if (!m_quietMode && N > 0) {
            constexpr int N_ang = 360;
            std::vector<std::complex<double>> Ftheta(N_ang);
            const double dtheta = 2.0 * M_PI / N_ang;
            #pragma omp parallel for schedule(static)
            for (int a = 0; a < N_ang; ++a) {
                double th = a * dtheta;
                double cx = std::cos(th), cy = std::sin(th);
                std::complex<double> sum(0.0, 0.0);
                for (int q = 0; q < N; ++q) {
                    sum += chi_in[q] * u_in[q]
                           * std::exp(-i_unit * k0 * (cx * x_in[q] + cy * y_in[q]));
                }
                Ftheta[a] = sum * dS;
            }
            // Optical theorem in 2D under e^{-iωt} convention:
            //   σ_ext = (4/k0) Im[f(0)] = k0 · Im[F(0)]
            // (after substituting f(θ) = (i k0²/4)·√(2/(πk0))·e^{-iπ/4}·F(θ)).
            m_sigmaExt = k0 * std::imag(Ftheta[0]);
            double scatSum = 0.0;
            for (int a = 0; a < N_ang; ++a) scatSum += std::norm(Ftheta[a]);
            m_sigmaScat = (k0 * k0 * k0 / (8.0 * M_PI)) * scatSum * dtheta;
            double absSum = 0.0;
            for (int q = 0; q < N; ++q) {
                int g = inside_idx[q];
                std::complex<double> n2(eps_cell[g] / m_epsOuter,
                                        sig_cell[g] / (omega * EPS_0 * m_epsOuter));
                absSum += std::imag(n2) * std::norm(u_in[q]);
            }
            m_sigmaAbs = k0 * absSum * dS;
            const double denom = std::max(std::abs(m_sigmaExt), 1e-30);
            m_energyResidual = std::abs(m_sigmaExt - m_sigmaScat - m_sigmaAbs) / denom;
            m_energyConserved = (m_energyResidual < 0.05);
        } else if (!m_quietMode) {
            m_sigmaExt = m_sigmaScat = m_sigmaAbs = 0.0;
            m_energyResidual = 0.0;
            m_energyConserved = true;
        }

        if (m_quietMode) {
            // Skip image generation, min/max scanning and the resultsComputed
            // signal — caller (convergence loop) will trigger one final
            // ordinary calculate() to refresh the UI.
            m_isCalculating = false;
            return;
        }

        // --- Common Min/Max and Image Generation ---
        double maxField = fieldData[0], minField = fieldData[0];
        double maxEnergy = energyData[0], minEnergy = energyData[0];
        double maxAbs = absorptionData[0], minAbs = absorptionData[0];
        double maxProf = profileData[0], minProf = profileData[0];
        int totalElements = m_nX * m_nY;
        #pragma omp parallel
        {
            double lMaxF = maxField, lMinF = minField, lMaxE = maxEnergy, lMinE = minEnergy, lMaxA = maxAbs, lMinA = minAbs, lMaxP = maxProf, lMinP = minProf;
            #pragma omp for
            for (int i = 0; i < totalElements; ++i) {
                lMaxF = std::max(lMaxF, fieldData[i]); lMinF = std::min(lMinF, fieldData[i]);
                lMaxE = std::max(lMaxE, energyData[i]); lMinE = std::min(lMinE, energyData[i]);
                lMaxA = std::max(lMaxA, absorptionData[i]); lMinA = std::min(lMinA, absorptionData[i]);
                lMaxP = std::max(lMaxP, profileData[i]); lMinP = std::min(lMinP, profileData[i]);
            }
            #pragma omp critical
            {
                maxField = std::max(maxField, lMaxF); minField = std::min(minField, lMinF);
                maxEnergy = std::max(maxEnergy, lMaxE); minEnergy = std::min(minEnergy, lMinE);
                maxAbs = std::max(maxAbs, lMaxA); minAbs = std::min(minAbs, lMinA);
                maxProf = std::max(maxProf, lMaxP); minProf = std::min(minProf, lMinP);
            }
        }
        // Lock minimum values to 0.0 for amplitude/energy charts to prevent
        // floating-point noise from being blown up by the colormap when the field is uniform.
        minField = 0.0;
        minEnergy = 0.0;
        minAbs = 0.0;
        minProf = 0.0;
        
        // Prevent division by zero or tiny ranges
        if (maxField < 1e-12) maxField = 1e-12;
        if (maxEnergy < 1e-12) maxEnergy = 1e-12;
        if (maxAbs < 1e-12) maxAbs = 1e-12;
        if (maxProf < 1e-12) maxProf = 1e-12;

        m_minField = minField; m_maxField = maxField; m_minEnergy = minEnergy; m_maxEnergy = maxEnergy;
        m_minAbsorption = minAbs; m_maxAbsorption = maxAbs; m_minProfile = minProf; m_maxProfile = maxProf;

        QImage imgF(m_nX, m_nY, QImage::Format_RGB32), imgE(m_nX, m_nY, QImage::Format_RGB32), imgA(m_nX, m_nY, QImage::Format_RGB32), imgP(m_nX, m_nY, QImage::Format_RGB32);
        #pragma omp parallel for
        for (int iy = 0; iy < m_nY; ++iy) {
            QRgb *lF = (QRgb*)imgF.scanLine(iy), *lE = (QRgb*)imgE.scanLine(iy), *lA = (QRgb*)imgA.scanLine(iy), *lP = (QRgb*)imgP.scanLine(iy);
            for (int ix = 0; ix < m_nX; ++ix) {
                int idx = iy * m_nX + ix;
                lF[ix] = valueToJetRgb(fieldData[idx], minField, maxField);
                lE[ix] = valueToJetRgb(energyData[idx], minEnergy, maxEnergy);
                lA[ix] = valueToJetRgb(absorptionData[idx], minAbs, maxAbs);
                lP[ix] = valueToJetRgb(profileData[idx], minProf, maxProf);
            }
        }
        { QMutexLocker locker(&getGlobalImageMutex()); getGlobalImages()["field"] = imgF; getGlobalImages()["energy"] = imgE; getGlobalImages()["absorption"] = imgA; getGlobalImages()["profile"] = imgP; }
        emit resultsComputed();
    } catch (const std::exception &e) { emit calculationError(QString::fromStdString(e.what())); }
    m_isCalculating = false; emit isCalculatingChanged();
}

// Convergence study (debug only): for several grid sizes from n_min to n_max,
// run the VIE + analytical Mie pair and return [(n, L2_error), ...]. Restores
// the original grid size on exit.
QVariantList TwoDimensionalDiffractionSolver::computeConvergenceData(int n_min, int n_max, int n_points)
{
    QVariantList result;
#ifdef NDEBUG
    Q_UNUSED(n_min); Q_UNUSED(n_max); Q_UNUSED(n_points);
    return result;
#else
    if (n_points < 2 || n_min < 8 || n_max <= n_min) return result;

    const int savedNX = m_nX;
    const int savedNY = m_nY;
    const bool savedHasErr = m_hasErrorData;
    const double savedL2 = m_l2Error;

    // Enable quiet mode — calculate() will skip image generation, energy
    // balance and the resultsComputed signal during the loop. This typically
    // gives a 1.5–3× speedup per iteration.
    m_quietMode = true;

    int skipped = 0;

    // Logarithmic spacing
    const double lo = std::log(static_cast<double>(n_min));
    const double hi = std::log(static_cast<double>(n_max));
    for (int p = 0; p < n_points; ++p) {
        double t = (n_points > 1) ? double(p) / (n_points - 1) : 0.0;
        int n = static_cast<int>(std::round(std::exp(lo + t * (hi - lo))));
        n = std::max(8, n);
        m_nX = m_nY = n;
        calculate();             // may emit calculationError on memory overflow
        if (m_hasErrorData) {
            QVariantMap pt;
            pt["n"] = n;
            pt["error"] = m_l2Error;
            pt["maxError"] = m_maxError;
            pt["relative"] = m_relativeError;
            result.append(pt);
        } else {
            ++skipped;           // memory cap hit or geometry mismatch
        }
    }

    if (skipped > 0) {
        QVariantMap meta;
        meta["__meta__"] = true;
        meta["attempted"] = n_points;
        meta["skipped"] = skipped;
        result.append(meta);
    }

    // Restore previous state and trigger one last full redraw at the user's grid.
    m_quietMode = false;
    m_nX = savedNX;
    m_nY = savedNY;
    m_hasErrorData = savedHasErr;
    m_l2Error = savedL2;
    calculate();
    return result;
#endif
}
