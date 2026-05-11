#include "TwoDimensionalDiffractionSolver.h"
#include <cmath>
#include <iostream>
#include <vector>
#include <complex>
#include <algorithm>
#include <QImage>
#include <omp.h>
#include <QtConcurrent>
#include <QFutureWatcher>
#include <QFile>
#include <QTextStream>
#include <QUrl>
#include <QFileInfo>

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
      m_boundX(2.0), m_boundY(2.0), m_nX(400), m_nY(400), m_amplitude(1.0), m_isCalculating(false),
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

QString TwoDimensionalDiffractionSolver::profileTitle() const {
    if (m_inputMode == Manual && m_shapeType == Circle && m_kFunction == ByShape) {
        return "Разность |Аналитическое решение - Численное решение|";
    }
    return "Распределение коэффициента k(eps)";
}

QString TwoDimensionalDiffractionSolver::absorptionTitle() const {
    if (m_inputMode == Manual && m_shapeType == Circle && m_kFunction == ByShape && m_sigma == 0.0) {
        return "Аналитическое решение [В/м]";
    }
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
        double omega = 2.0 * M_PI * m_frequency;
        double k0 = omega / C_LIGHT;
        double k1_real = k0 * std::sqrt(m_epsOuter);
        std::complex<double> k1(k1_real, 0.0); 
        std::complex<double> k2_sq_const = std::complex<double>(k0 * k0 * m_epsInner, omega * MU_0 * m_sigma);
        std::complex<double> k2_const = std::sqrt(k2_sq_const);
        std::complex<double> i_unit(0, 1);
        double W1_A0 = m_amplitude;

        std::vector<double> fieldData(m_nX * m_nY);
        std::vector<double> energyData(m_nX * m_nY);
        std::vector<double> absorptionData(m_nX * m_nY);
        std::vector<double> profileData(m_nX * m_nY);

        double dx = 2.0 * m_boundX / m_nX;
        double dy = 2.0 * m_boundY / m_nY;

        if (m_inputMode == Manual && m_shapeType == Circle && m_kFunction == ByShape) {
            // --- Exact Analytical Mie Series with LUT optimization ---
            int N_terms = std::max(50, (int)(k0 * m_radius) + 30);
            std::vector<std::complex<double>> Bn(N_terms + 1);
            std::vector<std::complex<double>> Cn(N_terms + 1);

            for (int n = 0; n <= N_terms; ++n) {
                std::complex<double> jn_k1R = std::cyl_bessel_j(n, k1_real * m_radius);
                std::complex<double> jn_prime_k1R = 0.5 * (std::cyl_bessel_j(n - 1, k1_real * m_radius) - std::cyl_bessel_j(n + 1, k1_real * m_radius));
                std::complex<double> yn_k1R = std::cyl_neumann(n, k1_real * m_radius);
                std::complex<double> yn_prime_k1R = 0.5 * (std::cyl_neumann(n - 1, k1_real * m_radius) - std::cyl_neumann(n + 1, k1_real * m_radius));
                std::complex<double> hn_k1R = jn_k1R - i_unit * yn_k1R;
                std::complex<double> hn_prime_k1R = jn_prime_k1R - i_unit * yn_prime_k1R;
                std::complex<double> jn_k2R = complexBesselJ(n, k2_const * m_radius);
                std::complex<double> jn_prime_k2R = complexBesselJPrime(n, k2_const * m_radius);

                std::complex<double> num_Bn = k2_const * jn_prime_k2R * jn_k1R - k1 * jn_k2R * jn_prime_k1R;
                std::complex<double> den = k1 * jn_k2R * hn_prime_k1R - k2_const * jn_prime_k2R * hn_k1R;
                Bn[n] = W1_A0 * num_Bn / den;
                std::complex<double> num_Cn = k1 * (jn_k1R * hn_prime_k1R - jn_prime_k1R * hn_k1R);
                Cn[n] = W1_A0 * num_Cn / den;
            }

            double max_r = std::hypot(m_boundX, m_boundY);
            const int lut_size = 2000;
            double dr_lut = max_r / (lut_size - 1);
            
            struct RadialLut {
                std::vector<std::complex<double>> u_inner, ur_inner, u_outer, ur_outer;
            };
            std::vector<RadialLut> luts(N_terms + 1);
            std::vector<std::complex<double>> pow_minus_i(N_terms + 1);

            #pragma omp parallel for
            for (int n = 0; n <= N_terms; ++n) {
                pow_minus_i[n] = std::pow(-i_unit, n);
                luts[n].u_inner.resize(lut_size); luts[n].ur_inner.resize(lut_size);
                luts[n].u_outer.resize(lut_size); luts[n].ur_outer.resize(lut_size);
                for (int i = 0; i < lut_size; ++i) {
                    double r = i * dr_lut;
                    if (r <= m_radius + dr_lut) {
                        std::complex<double> jn_k2r = complexBesselJ(n, k2_const * r);
                        std::complex<double> jn_prime_k2r = complexBesselJPrime(n, k2_const * r);
                        luts[n].u_inner[i] = Cn[n] * pow_minus_i[n] * jn_k2r;
                        luts[n].ur_inner[i] = Cn[n] * pow_minus_i[n] * jn_prime_k2r * k2_const;
                    }
                    if (r >= m_radius - dr_lut) {
                        std::complex<double> jn_r = std::cyl_bessel_j(n, k1_real * r);
                        std::complex<double> hn_r = jn_r - i_unit * std::cyl_neumann(n, k1_real * r);
                        std::complex<double> jn_pr = 0.5 * (std::cyl_bessel_j(n - 1, k1_real * r) - std::cyl_bessel_j(n + 1, k1_real * r));
                        std::complex<double> hn_pr = jn_pr - i_unit * 0.5 * (std::cyl_neumann(n - 1, k1_real * r) - std::cyl_neumann(n + 1, k1_real * r));
                        luts[n].u_outer[i] = pow_minus_i[n] * (W1_A0 * jn_r + Bn[n] * hn_r);
                        luts[n].ur_outer[i] = pow_minus_i[n] * (W1_A0 * jn_pr * k1 + Bn[n] * hn_pr * k1);
                    }
                }
            }

            #pragma omp parallel for
            for (int iy = 0; iy < m_nY; ++iy) {
                double y = -m_boundY + (iy + 0.5) * dy;
                for (int ix = 0; ix < m_nX; ++ix) {
                    double x = -m_boundX + (ix + 0.5) * dx;
                    double r = std::hypot(x, y);
                    double alpha = std::atan2(y, x);
                    std::complex<double> u(0, 0), ur(0, 0);
                    double r_idx_f = r / dr_lut;
                    int r_idx = std::min((int)r_idx_f, lut_size - 2);
                    double t = r_idx_f - r_idx;
                    bool inside = (r <= m_radius);
                    for (int n = 0; n <= N_terms; ++n) {
                        std::complex<double> v_u = inside ? (luts[n].u_inner[r_idx]*(1-t)+luts[n].u_inner[r_idx+1]*t) : (luts[n].u_outer[r_idx]*(1-t)+luts[n].u_outer[r_idx+1]*t);
                        std::complex<double> v_ur = inside ? (luts[n].ur_inner[r_idx]*(1-t)+luts[n].ur_inner[r_idx+1]*t) : (luts[n].ur_outer[r_idx]*(1-t)+luts[n].ur_outer[r_idx+1]*t);
                        double factor = (n == 0) ? 1.0 : 2.0 * std::cos(n * alpha);
                        u += v_u * factor; ur += v_ur * factor;
                    }
                    int idx = iy * m_nX + ix;
                    fieldData[idx] = std::abs(u); // Temporarily store analytical field here
                    double sigma_val = inside ? m_sigma : 0.0;
                    absorptionData[idx] = 0.5 * sigma_val * std::norm(u) * 8.0 * k0;
                    energyData[idx] = 0.5 * (std::norm(u) + std::norm(ur) / std::norm(inside ? k2_const : k1));
                    profileData[idx] = inside ? m_epsInner : m_epsOuter;
                }
            }

            // --- Also run FDTD for comparison to show the difference ---
            double dt = 0.99 / (C_LIGHT * std::sqrt(1.0/(dx*dx) + 1.0/(dy*dy)));
            double sim_time = 15.0 * (2.0 * m_boundX) / C_LIGHT; // Increased to 30 periods for steady state
            int max_t = (int)std::ceil(sim_time / dt);
            int period_steps = (int)std::ceil((2.0 * M_PI / omega) / dt);
            std::vector<double> Ez(m_nX * m_nY, 0.0), Ez_old(m_nX * m_nY, 0.0), Ez_amp(m_nX * m_nY, 0.0);
            std::vector<double> Hx(m_nX * m_nY, 0.0), Hy(m_nX * m_nY, 0.0);
            std::vector<double> ca(m_nX * m_nY, 1.0), cb(m_nX * m_nY, dt / EPS_0);
            std::vector<double> temp_sig(m_nX * m_nY, 0.0);
            std::vector<double> temp_eps(m_nX * m_nY, 1.0);
            #pragma omp parallel for
            for (int i = 0; i < m_nX * m_nY; ++i) {
                double x = -m_boundX + (i % m_nX + 0.5) * dx;
                double y = -m_boundY + (i / m_nX + 0.5) * dy;
                
                // ЗАДАНИЕ НАЧАЛЬНЫХ УСЛОВИЙ ДЛЯ МАТЕРИАЛОВ (Эффективная диэлектрическая проницаемость)
                // Для выполнения физического условия: "тангенциальная составляющая напряженности электрического поля 
                // непрерывна на границе раздела сред" (E_z1 = E_z2), необходимо использовать арифметическое среднее 
                // диэлектрической проницаемости в ячейке. Поскольку поле E_z в 2D задаче всегда направлено вдоль оси Z, 
                // оно является тангенциальным к любой границе объекта в плоскости XY. 
                // Ниже реализовано субпиксельное сглаживание, которое вычисляет точное объемное среднее (арифметическое).
                double cur_eps = 0.0, cur_sig = 0.0;
                int sub_n = 10;
                for (int sy = 0; sy < sub_n; ++sy) {
                    for (int sx = 0; sx < sub_n; ++sx) {
                        double sub_x = x - dx/2.0 + (sx + 0.5) * dx / sub_n;
                        double sub_y = y - dy/2.0 + (sy + 0.5) * dy / sub_n;
                        if (isInShape(sub_x, sub_y)) {
                            cur_eps += m_epsInner;
                            cur_sig += m_sigma;
                        } else {
                            cur_eps += m_epsOuter;
                        }
                    }
                }
                cur_eps /= (sub_n * sub_n);
                cur_sig /= (sub_n * sub_n);

                temp_eps[i] = cur_eps;

                temp_sig[i] = cur_sig;
                ca[i] = (1.0 - cur_sig * dt / (2.0 * cur_eps * EPS_0)) / (1.0 + cur_sig * dt / (2.0 * cur_eps * EPS_0));
                cb[i] = (dt / (cur_eps * EPS_0)) / (1.0 + cur_sig * dt / (2.0 * cur_eps * EPS_0));
            }
            double c_outer = C_LIGHT / std::sqrt(m_epsOuter);
            double coeff_mur = (c_outer * dt - dx) / (c_outer * dt + dx);
            for (int t = 0; t < max_t; ++t) {
                #pragma omp parallel for
                for (int iy = 0; iy < m_nY - 1; ++iy) {
                    for (int ix = 0; ix < m_nX - 1; ++ix) {
                        int idx = iy * m_nX + ix;
                        Hx[idx] -= (dt / MU_0) * (Ez[idx + m_nX] - Ez[idx]) / dy;
                        Hy[idx] += (dt / MU_0) * (Ez[idx + 1] - Ez[idx]) / dx;
                    }
                }
                Ez_old = Ez;
                double t_half = (t + 0.5) * dt;
                #pragma omp parallel for
                for (int iy = 1; iy < m_nY - 1; ++iy) {
                    for (int ix = 1; ix < m_nX - 1; ++ix) {
                        int idx = iy * m_nX + ix;
                        double x = -m_boundX + (ix + 0.5) * dx;
                        double phi = omega * t_half - k1_real * x;
                        double e_inc = m_amplitude * std::cos(phi);
                        double dt_e_inc = -m_amplitude * omega * std::sin(phi);
                        double src = (temp_eps[idx] * EPS_0 - m_epsOuter * EPS_0) * dt_e_inc + temp_sig[idx] * e_inc;
                        Ez[idx] = ca[idx] * Ez[idx] + cb[idx] * ((Hy[idx] - Hy[idx - 1]) / dx - (Hx[idx] - Hx[idx - m_nX]) / dy - src);
                    }
                }
                for (int iy = 0; iy < m_nY; ++iy) {
                    Ez[iy * m_nX + 0] = Ez_old[iy * m_nX + 1] + coeff_mur * (Ez[iy * m_nX + 1] - Ez_old[iy * m_nX + 0]);
                    Ez[iy * m_nX + m_nX - 1] = Ez_old[iy * m_nX + m_nX - 2] + coeff_mur * (Ez[iy * m_nX + m_nX - 2] - Ez_old[iy * m_nX + m_nX - 1]);
                }
                for (int ix = 0; ix < m_nX; ++ix) {
                    Ez[0 * m_nX + ix] = Ez_old[1 * m_nX + ix] + coeff_mur * (Ez[1 * m_nX + ix] - Ez_old[0 * m_nX + ix]);
                    Ez[(m_nY - 1) * m_nX + ix] = Ez_old[(m_nY - 2) * m_nX + ix] + coeff_mur * (Ez[(m_nY - 2) * m_nX + ix] - Ez_old[(m_nY - 1) * m_nX + ix]);
                }
                if (t >= max_t - period_steps) {
                    double t_full = (t + 1) * dt;
                    #pragma omp parallel for
                    for (int i = 0; i < m_nX * m_nY; ++i) {
                        double x = -m_boundX + (i % m_nX + 0.5) * dx;
                        double e_tot = Ez[i] + m_amplitude * std::cos(omega * t_full - k1_real * x);
                        Ez_amp[i] = std::max(Ez_amp[i], std::abs(e_tot));
                    }
                }
            }
            // Fill final arrays for Analytical comparison branch
            #pragma omp parallel for
            for (int i = 0; i < m_nX * m_nY; ++i) {
                double analytical_field = fieldData[i];
                fieldData[i] = Ez_amp[i];
                energyData[i] = Ez_amp[i] * Ez_amp[i];
                if (m_sigma == 0.0) {
                    absorptionData[i] = analytical_field;
                } else {
                    absorptionData[i] = m_sigma * energyData[i];
                }
                profileData[i] = std::abs(analytical_field - Ez_amp[i]);
            }
        } else {
            // --- FDTD Numerical Solver for Arbitrary K and Shapes ---
            double dt = 0.99 / (C_LIGHT * std::sqrt(1.0/(dx*dx) + 1.0/(dy*dy)));
            double sim_time = 8.0 * (2.0 * m_boundX) / C_LIGHT; // 16 periods is a good balance for general cases
            int max_t = (int)std::ceil(sim_time / dt);
            int period_steps = (int)std::ceil((2.0 * M_PI / omega) / dt);

            std::vector<double> Ez(m_nX * m_nY, 0.0);
            std::vector<double> Ez_old(m_nX * m_nY, 0.0);
            std::vector<double> Ez_amp(m_nX * m_nY, 0.0);
            std::vector<double> Hx(m_nX * m_nY, 0.0);
            std::vector<double> Hy(m_nX * m_nY, 0.0);

            std::vector<double> ca(m_nX * m_nY, 1.0);
            std::vector<double> cb(m_nX * m_nY, dt / EPS_0);
            std::vector<double> temp_sig(m_nX * m_nY, 0.0);
            std::vector<double> temp_eps(m_nX * m_nY, 1.0);

            #pragma omp parallel for
            for (int i = 0; i < m_nX * m_nY; ++i) {
                int ix = i % m_nX; int iy = i / m_nX;
                double x = -m_boundX + (ix + 0.5) * dx;
                double y = -m_boundY + (iy + 0.5) * dy;

                double cur_eps = 0.0, cur_sig = 0.0;

                if (m_inputMode == CsvPointCloud) {
                    // For point cloud: direct bilinear interpolation (no subpixel averaging needed,
                    // the data already encodes the spatial distribution)
                    cur_eps = interpolateCloudEps(x, y);
                    cur_sig = interpolateCloudSigma(x, y);
                } else {
                    // Manual or CsvContour: subpixel averaging for boundary smoothing
                    // ЗАДАНИЕ НАЧАЛЬНЫХ УСЛОВИЙ ДЛЯ МАТЕРИАЛОВ (Эффективная диэлектрическая проницаемость)
                    // Выполнение условия непрерывности тангенциальной составляющей напряженности электрического поля
                    // (E_z1 = E_z2) достигается за счет вычисления арифметического среднего диэлектрической проницаемости.
                    int sub_n = 10;
                    for (int sy = 0; sy < sub_n; ++sy) {
                        for (int sx = 0; sx < sub_n; ++sx) {
                            double sub_x = x - dx/2.0 + (sx + 0.5) * dx / sub_n;
                            double sub_y = y - dy/2.0 + (sy + 0.5) * dy / sub_n;

                            double p_eps = m_epsOuter;
                            double p_sig = 0.0;

                            if (m_inputMode == CsvContour) {
                                if (isInContour(sub_x, sub_y)) {
                                    p_eps = m_epsInner;
                                    p_sig = m_sigma;
                                }
                            } else {
                                // Manual mode
                                if (isInShape(sub_x, sub_y)) {
                                    if (m_kFunction == ByShape) {
                                        p_eps = m_epsInner; p_sig = m_sigma;
                                    } else if (m_kFunction == LinearGradient) {
                                        double norm_x = (sub_x + m_boundX) / (2.0 * m_boundX);
                                        p_eps = m_epsOuter + (m_epsInner - m_epsOuter) * norm_x;
                                        p_sig = m_sigma * norm_x;
                                    } else if (m_kFunction == GaussianSpot) {
                                        double scale = (m_shapeType == Circle) ? m_radius : m_shapeWidth / 2.0;
                                        double g = std::exp(-(sub_x*sub_x + sub_y*sub_y) / (scale * scale));
                                        p_eps = m_epsOuter + (m_epsInner - m_epsOuter) * g;
                                        p_sig = m_sigma * g;
                                    } else if (m_kFunction == PeriodicGrating) {
                                        double val = std::sin(2.0 * M_PI * sub_x / (m_shapeWidth / 4.0));
                                        if (val > 0) { p_eps = m_epsInner; p_sig = m_sigma; }
                                    }
                                }
                            }
                            cur_eps += p_eps;
                            cur_sig += p_sig;
                        }
                    }
                    cur_eps /= (sub_n * sub_n);
                    cur_sig /= (sub_n * sub_n);
                }

                profileData[i] = cur_eps;
                temp_eps[i] = cur_eps;
                temp_sig[i] = cur_sig;
                double e_val = cur_eps * EPS_0;
                double s_val = cur_sig;
                ca[i] = (1.0 - s_val * dt / (2.0 * e_val)) / (1.0 + s_val * dt / (2.0 * e_val));
                cb[i] = (dt / e_val) / (1.0 + s_val * dt / (2.0 * e_val));
                absorptionData[i] = s_val; // temporary storage for post-processing
            }

            double c_outer = C_LIGHT / std::sqrt(m_epsOuter);
            double coeff_mur = (c_outer * dt - dx) / (c_outer * dt + dx);

            for (int t = 0; t < max_t; ++t) {
                #pragma omp parallel for
                for (int iy = 0; iy < m_nY - 1; ++iy) {
                    for (int ix = 0; ix < m_nX - 1; ++ix) {
                        int idx = iy * m_nX + ix;
                        Hx[idx] -= (dt / MU_0) * (Ez[idx + m_nX] - Ez[idx]) / dy;
                        Hy[idx] += (dt / MU_0) * (Ez[idx + 1] - Ez[idx]) / dx;
                    }
                }

                Ez_old = Ez;
                double t_half = (t + 0.5) * dt;
                #pragma omp parallel for
                for (int iy = 1; iy < m_nY - 1; ++iy) {
                    for (int ix = 1; ix < m_nX - 1; ++ix) {
                        int idx = iy * m_nX + ix;
                        double x = -m_boundX + (ix + 0.5) * dx;
                        double phi = omega * t_half - k1_real * x;
                        double e_inc = m_amplitude * std::cos(phi);
                        double dt_e_inc = -m_amplitude * omega * std::sin(phi);
                        double src = (temp_eps[idx] * EPS_0 - m_epsOuter * EPS_0) * dt_e_inc + temp_sig[idx] * e_inc;
                        Ez[idx] = ca[idx] * Ez[idx] + cb[idx] * ((Hy[idx] - Hy[idx - 1]) / dx - (Hx[idx] - Hx[idx - m_nX]) / dy - src);
                    }
                }

                // ABC (Absorbing Boundary Conditions - 1st order Mur)
                for (int iy = 0; iy < m_nY; ++iy) {
                    Ez[iy * m_nX + 0] = Ez_old[iy * m_nX + 1] + coeff_mur * (Ez[iy * m_nX + 1] - Ez_old[iy * m_nX + 0]);
                    Ez[iy * m_nX + m_nX - 1] = Ez_old[iy * m_nX + m_nX - 2] + coeff_mur * (Ez[iy * m_nX + m_nX - 2] - Ez_old[iy * m_nX + m_nX - 1]);
                }
                for (int ix = 0; ix < m_nX; ++ix) {
                    Ez[0 * m_nX + ix] = Ez_old[1 * m_nX + ix] + coeff_mur * (Ez[1 * m_nX + ix] - Ez_old[0 * m_nX + ix]);
                    Ez[(m_nY - 1) * m_nX + ix] = Ez_old[(m_nY - 2) * m_nX + ix] + coeff_mur * (Ez[(m_nY - 2) * m_nX + ix] - Ez_old[(m_nY - 1) * m_nX + ix]);
                }

                // Amplitude recording
                if (t >= max_t - period_steps) {
                    double t_full = (t + 1) * dt;
                    #pragma omp parallel for
                    for (int i = 0; i < m_nX * m_nY; ++i) {
                        double x = -m_boundX + (i % m_nX + 0.5) * dx;
                        double e_tot = Ez[i] + m_amplitude * std::cos(omega * t_full - k1_real * x);
                        Ez_amp[i] = std::max(Ez_amp[i], std::abs(e_tot));
                    }
                }
            }

            #pragma omp parallel for
            for (int i = 0; i < m_nX * m_nY; ++i) {
                fieldData[i] = Ez_amp[i];
                energyData[i] = 0.5 * EPS_0 * profileData[i] * Ez_amp[i] * Ez_amp[i];
                absorptionData[i] = 0.5 * absorptionData[i] * Ez_amp[i] * Ez_amp[i];
            }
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
