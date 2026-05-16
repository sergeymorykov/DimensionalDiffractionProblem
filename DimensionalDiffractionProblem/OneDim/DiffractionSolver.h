#pragma once

#include <QObject>
#include <QtCharts/QAbstractSeries>
#include <QtCharts/QXYSeries>
#include <vector>
#include <complex>
class DiffractionSolver : public QObject
{
    Q_OBJECT

public:
    enum KProfile {
        Constant = 0,
        Linear,
        Gaussian,
        Stepwise
    };
    Q_ENUM(KProfile)

    enum DisplayMode {
        Modulus = 0,
        RealPart,
        ImaginaryPart
    };
    Q_ENUM(DisplayMode)

    // Properties
    Q_PROPERTY(KProfile profile READ profile WRITE setProfile NOTIFY profileChanged)
    Q_PROPERTY(DisplayMode displayMode READ displayMode WRITE setDisplayMode NOTIFY displayModeChanged)
    Q_PROPERTY(DisplayMode displayModeW READ displayModeW WRITE setDisplayModeW NOTIFY displayModeWChanged)
    Q_PROPERTY(DisplayMode displayModeK READ displayModeK WRITE setDisplayModeK NOTIFY displayModeKChanged)
    Q_PROPERTY(DisplayMode displayModeP READ displayModeP WRITE setDisplayModeP NOTIFY displayModePChanged)
    
    Q_PROPERTY(double paramA READ paramA WRITE setParamA NOTIFY parametersChanged)
    Q_PROPERTY(double paramB READ paramB WRITE setParamB NOTIFY parametersChanged)
    Q_PROPERTY(double paramC READ paramC WRITE setParamC NOTIFY parametersChanged)
    Q_PROPERTY(int nInner READ nInner WRITE setNInner NOTIFY parametersChanged)
    Q_PROPERTY(int nLeft READ nLeft WRITE setNLeft NOTIFY parametersChanged)
    Q_PROPERTY(int nRight READ nRight WRITE setNRight NOTIFY parametersChanged)
    Q_PROPERTY(double boundLeft READ boundLeft WRITE setBoundLeft NOTIFY parametersChanged)
    Q_PROPERTY(double boundRight READ boundRight WRITE setBoundRight NOTIFY parametersChanged)

    Q_PROPERTY(double omega READ omega WRITE setOmega NOTIFY parametersChanged)
    Q_PROPERTY(double eps READ eps WRITE setEps NOTIFY parametersChanged)
    Q_PROPERTY(QVariantList stepwiseSegments READ stepwiseSegments WRITE setStepwiseSegments NOTIFY parametersChanged)
    
    Q_PROPERTY(double alpha READ alpha WRITE setAlpha NOTIFY parametersChanged)
    Q_PROPERTY(double beta READ beta WRITE setBeta NOTIFY parametersChanged)
    Q_PROPERTY(double gamma READ gamma WRITE setGamma NOTIFY parametersChanged)
    Q_PROPERTY(double sigma READ sigma WRITE setSigma NOTIFY parametersChanged)

    Q_PROPERTY(bool hasAnalytic READ hasAnalytic NOTIFY hasAnalyticChanged)
    Q_PROPERTY(double maxErrorU READ maxErrorU NOTIFY resultsComputed)
    Q_PROPERTY(double maxErrorW READ maxErrorW NOTIFY resultsComputed)
    Q_PROPERTY(double averageErrorU READ averageErrorU NOTIFY resultsComputed)
    Q_PROPERTY(double averageErrorW READ averageErrorW NOTIFY resultsComputed)
    Q_PROPERTY(double l2ErrorU READ l2ErrorU NOTIFY resultsComputed)
    Q_PROPERTY(double l2ErrorW READ l2ErrorW NOTIFY resultsComputed)
    Q_PROPERTY(double relativeErrorU READ relativeErrorU NOTIFY resultsComputed)
    Q_PROPERTY(double relativeErrorW READ relativeErrorW NOTIFY resultsComputed)
    Q_PROPERTY(bool isDebugBuild READ isDebugBuild CONSTANT)

    Q_PROPERTY(double reflection READ reflection NOTIFY resultsComputed)
    Q_PROPERTY(double transmission READ transmission NOTIFY resultsComputed)
    Q_PROPERTY(double powerLoss READ powerLoss NOTIFY resultsComputed)
    Q_PROPERTY(double residual READ residual NOTIFY resultsComputed)
    Q_PROPERTY(bool energyConserved READ energyConserved NOTIFY resultsComputed)

public:

    explicit DiffractionSolver(QObject* parent = nullptr);

    KProfile profile() const;
    void setProfile(KProfile newProfile);

    DisplayMode displayMode() const;
    void setDisplayMode(DisplayMode newMode);

    DisplayMode displayModeW() const;
    void setDisplayModeW(DisplayMode newMode);

    DisplayMode displayModeK() const;
    void setDisplayModeK(DisplayMode newMode);

    DisplayMode displayModeP() const;
    void setDisplayModeP(DisplayMode newMode);

    double paramA() const; void setParamA(double val);
    double paramB() const; void setParamB(double val);
    double paramC() const; void setParamC(double val);
    int nInner() const; void setNInner(int val);
    int nLeft() const; void setNLeft(int val);
    int nRight() const; void setNRight(int val);
    double boundLeft() const; void setBoundLeft(double val);
    double boundRight() const; void setBoundRight(double val);

    double omega() const; void setOmega(double val);
    double eps() const; void setEps(double val);
    QVariantList stepwiseSegments() const; void setStepwiseSegments(const QVariantList& val);

    double alpha() const; void setAlpha(double val);
    double beta() const; void setBeta(double val);
    double gamma() const; void setGamma(double val);
    double sigma() const; void setSigma(double val);

    bool hasAnalytic() const;
    double maxErrorU() const;
    double maxErrorW() const;
    double averageErrorU() const;
    double averageErrorW() const;
    double l2ErrorU() const;
    double l2ErrorW() const;
    double relativeErrorU() const;
    double relativeErrorW() const;
    bool isDebugBuild() const;

    double reflection() const;
    double transmission() const;
    double powerLoss() const;
    double residual() const;
    bool energyConserved() const;

    // Call from QML passing the series for fast data population
    Q_INVOKABLE void solveAndPlot(QAbstractSeries *seriesNumU, QAbstractSeries *seriesExactU, QAbstractSeries *seriesNumW, QAbstractSeries *seriesExactW, QAbstractSeries *seriesExtremaU, QAbstractSeries *seriesExtremaW, QAbstractSeries *seriesNumP, QAbstractSeries *seriesNumK);

    // Convergence study (debug only): runs the solver for n_points grid sizes
    // (n_inner) spread between n_min and n_max and returns a list
    // [{n, l2ErrorU, maxErrorU, l2ErrorW, maxErrorW, residual}, ...]. Restores
    // the original n_inner on exit.
    Q_INVOKABLE QVariantList computeConvergenceData(int n_min, int n_max, int n_points);

signals:
    void profileChanged();
    void displayModeChanged();
    void displayModeWChanged();
    void displayModeKChanged();
    void displayModePChanged();
    void parametersChanged();
    void hasAnalyticChanged();
    void resultsComputed();
    void calculationError(const QString& errorMessage);

private:
    std::complex<double> k_func(double x) const;
    std::complex<double> u0_func(double x) const;
    std::complex<double> u_num_full(double x, const std::vector<double>& xm_inner,
        const std::vector<std::complex<double>>& u_inner, double h) const;
    double getK0() const;
    std::vector<std::complex<double>> solveGauss(
        std::vector<std::vector<std::complex<double>>> A,
        std::vector<std::complex<double>> b) const;

    KProfile m_profile;
    DisplayMode m_displayMode;
    DisplayMode m_displayModeW;
    DisplayMode m_displayModeK;
    DisplayMode m_displayModeP;
    double m_a, m_b, m_c;
    double m_boundLeft, m_boundRight;
    int m_nInner, m_nLeft, m_nRight;
    double m_omega, m_eps, m_alpha, m_beta, m_gamma, m_sigma;
    QVariantList m_stepwiseSegments;

    bool m_hasAnalytic;
    double m_maxErrorU;
    double m_maxErrorW;
    double m_averageErrorU;
    double m_averageErrorW;
    double m_l2ErrorU = 0.0;
    double m_l2ErrorW = 0.0;
    double m_relativeErrorU = 0.0;
    double m_relativeErrorW = 0.0;

    double m_reflection;
    double m_transmission;
    double m_powerLoss;
    double m_residual;
};
