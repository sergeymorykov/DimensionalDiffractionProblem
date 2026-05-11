#ifndef TWODIMENSIONALDIFFRACTIONSOLVER_H
#define TWODIMENSIONALDIFFRACTIONSOLVER_H

#include <QObject>
#include <QString>
#include <QPointF>
#include <QVector>
#include <vector>

class TwoDimensionalDiffractionSolver : public QObject
{
    Q_OBJECT
    
    enum ShapeType { Circle, Oval, Square };
    Q_ENUM(ShapeType)

    enum KFunctionType { ByShape, LinearGradient, GaussianSpot, PeriodicGrating };
    Q_ENUM(KFunctionType)

    enum InputMode { Manual, CsvContour, CsvPointCloud };
    Q_ENUM(InputMode)

    Q_PROPERTY(ShapeType shapeType READ shapeType WRITE setShapeType NOTIFY shapeChanged)
    Q_PROPERTY(KFunctionType kFunction READ kFunction WRITE setKFunction NOTIFY shapeChanged)
    Q_PROPERTY(double shapeWidth READ shapeWidth WRITE setShapeWidth NOTIFY shapeChanged)
    Q_PROPERTY(double shapeHeight READ shapeHeight WRITE setShapeHeight NOTIFY shapeChanged)
    Q_PROPERTY(double rotationAngle READ rotationAngle WRITE setRotationAngle NOTIFY shapeChanged)
    
    Q_PROPERTY(double radius READ radius WRITE setRadius NOTIFY parametersChanged)
    Q_PROPERTY(double epsInner READ epsInner WRITE setEpsInner NOTIFY parametersChanged)
    Q_PROPERTY(double epsOuter READ epsOuter WRITE setEpsOuter NOTIFY parametersChanged)
    Q_PROPERTY(double sigma READ sigma WRITE setSigma NOTIFY parametersChanged)
    Q_PROPERTY(double frequency READ frequency WRITE setFrequency NOTIFY parametersChanged)
    Q_PROPERTY(double boundX READ boundX WRITE setBoundX NOTIFY parametersChanged)
    Q_PROPERTY(double boundY READ boundY WRITE setBoundY NOTIFY parametersChanged)
    Q_PROPERTY(int nX READ nX WRITE setNX NOTIFY parametersChanged)
    Q_PROPERTY(int nY READ nY WRITE setNY NOTIFY parametersChanged)
    Q_PROPERTY(double amplitude READ amplitude WRITE setAmplitude NOTIFY parametersChanged)
    Q_PROPERTY(bool isCalculating READ isCalculating NOTIFY isCalculatingChanged)
    Q_PROPERTY(double minField READ minField NOTIFY resultsComputed)
    Q_PROPERTY(double maxField READ maxField NOTIFY resultsComputed)
    Q_PROPERTY(double minEnergy READ minEnergy NOTIFY resultsComputed)
    Q_PROPERTY(double maxEnergy READ maxEnergy NOTIFY resultsComputed)
    Q_PROPERTY(double minAbsorption READ minAbsorption NOTIFY resultsComputed)
    Q_PROPERTY(double maxAbsorption READ maxAbsorption NOTIFY resultsComputed)
    Q_PROPERTY(double minProfile READ minProfile NOTIFY resultsComputed)
    Q_PROPERTY(double maxProfile READ maxProfile NOTIFY resultsComputed)
    Q_PROPERTY(QString profileTitle READ profileTitle NOTIFY resultsComputed)
    Q_PROPERTY(QString absorptionTitle READ absorptionTitle NOTIFY resultsComputed)

    Q_PROPERTY(int inputMode READ inputMode WRITE setInputMode NOTIFY inputModeChanged)
    Q_PROPERTY(QString csvFileName READ csvFileName NOTIFY csvDataLoaded)

public:
    explicit TwoDimensionalDiffractionSolver(QObject *parent = nullptr);

    ShapeType shapeType() const;
    void setShapeType(ShapeType type);

    KFunctionType kFunction() const;
    void setKFunction(KFunctionType type);

    double shapeWidth() const;
    void setShapeWidth(double val);

    double shapeHeight() const;
    void setShapeHeight(double val);

    double rotationAngle() const;
    void setRotationAngle(double val);

    double radius() const;
    void setRadius(double val);

    double epsInner() const;
    void setEpsInner(double val);

    double epsOuter() const;
    void setEpsOuter(double val);

    double sigma() const;
    void setSigma(double val);

    double frequency() const;
    void setFrequency(double val);

    double boundX() const;
    void setBoundX(double val);

    double boundY() const;
    void setBoundY(double val);

    int nX() const;
    void setNX(int val);

    int nY() const;
    void setNY(int val);

    double amplitude() const;
    void setAmplitude(double val);

    bool isCalculating() const;

    double minField() const;
    double maxField() const;
    double minEnergy() const;
    double maxEnergy() const;
    double minAbsorption() const;
    double maxAbsorption() const;
    double minProfile() const;
    double maxProfile() const;
    QString profileTitle() const;
    QString absorptionTitle() const;

    int inputMode() const;
    void setInputMode(int mode);
    QString csvFileName() const;

    Q_INVOKABLE bool loadCsvContour(const QString &fileUrl);
    Q_INVOKABLE bool loadCsvPointCloud(const QString &fileUrl);
    Q_INVOKABLE void clearCsvData();

public slots:
    void calculate();
    void calculateAsync();
    void updateProfilePreview();

private:
    bool isInShape(double x, double y) const;
    bool isInContour(double x, double y) const;
    double interpolateCloudEps(double x, double y) const;
    double interpolateCloudSigma(double x, double y) const;

signals:
    void parametersChanged();
    void resultsComputed();
    void calculationError(const QString &message);
    void isCalculatingChanged();
    void shapeChanged();
    void profilePreviewUpdated();
    void inputModeChanged();
    void csvDataLoaded();

private:
    double m_radius;
    double m_epsInner;
    double m_epsOuter;
    double m_sigma;
    double m_frequency;
    double m_boundX;
    double m_boundY;
    int m_nX;
    int m_nY;
    double m_amplitude;
    bool m_isCalculating;

    double m_minField, m_maxField;
    double m_minEnergy, m_maxEnergy;
    double m_minAbsorption, m_maxAbsorption;
    double m_minProfile, m_maxProfile;

    ShapeType m_shapeType;
    KFunctionType m_kFunction;
    double m_shapeWidth;
    double m_shapeHeight;
    double m_rotationAngle;

    // CSV support
    InputMode m_inputMode;
    QString m_csvFileName;
    QVector<QPointF> m_contourPoints;

    // Point cloud data (regular grid)
    struct PointCloudData {
        std::vector<double> eps;
        std::vector<double> sigma;
        double xMin = 0.0, xMax = 0.0, yMin = 0.0, yMax = 0.0;
        double dx = 1.0, dy = 1.0;
        int gridNx = 0, gridNy = 0;
        bool valid = false;
    };
    PointCloudData m_cloudData;
};

#endif // TWODIMENSIONALDIFFRACTIONSOLVER_H
