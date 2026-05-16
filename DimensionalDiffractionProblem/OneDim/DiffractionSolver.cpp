#include "DiffractionSolver.h"
#define _USE_MATH_DEFINES
#include <cmath>
#include <iostream>
#include <stdexcept>

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif

#include <QVariantMap>
#include <QVariantList>

const double C_LIGHT = 3e+8;
const double MU_0 = 4.0 * M_PI * 1e-7;
const double EPS_0 = 8.8541878128e-12;

// Re-using the logic from the old code

DiffractionSolver::DiffractionSolver(QObject *parent)
    : QObject(parent), m_profile(KProfile::Constant),
      m_displayMode(DisplayMode::Modulus), m_displayModeW(DisplayMode::Modulus),
      m_displayModeK(DisplayMode::Modulus),
      m_displayModeP(DisplayMode::Modulus), m_a(-0.01), m_b(0.01), m_c(-0.05),
      m_boundLeft(-0.05), m_boundRight(0.05),
      m_nInner(160), m_nLeft(160), m_nRight(160), m_omega(2.0 * M_PI * C_LIGHT),
      m_eps(75.0), m_alpha(0.8), m_beta(3.0), m_gamma(20.0), m_sigma(8e+2),
      m_hasAnalytic(true), m_maxErrorU(0.0), m_maxErrorW(0.0),
      m_averageErrorU(0.0), m_averageErrorW(0.0), m_reflection(0.0),
      m_transmission(0.0), m_powerLoss(0.0), m_residual(0.0) {}

DiffractionSolver::KProfile DiffractionSolver::profile() const {
  return m_profile;
}
void DiffractionSolver::setProfile(KProfile newProfile) {
  if (m_profile != newProfile) {
    m_profile = newProfile;
    emit profileChanged();
  }
}

DiffractionSolver::DisplayMode DiffractionSolver::displayMode() const {
  return m_displayMode;
}
void DiffractionSolver::setDisplayMode(DisplayMode newMode) {
  if (m_displayMode != newMode) {
    m_displayMode = newMode;
    emit displayModeChanged();
  }
}

DiffractionSolver::DisplayMode DiffractionSolver::displayModeW() const {
  return m_displayModeW;
}
void DiffractionSolver::setDisplayModeW(DisplayMode newMode) {
  if (m_displayModeW != newMode) {
    m_displayModeW = newMode;
    emit displayModeWChanged();
  }
}

DiffractionSolver::DisplayMode DiffractionSolver::displayModeK() const {
  return m_displayModeK;
}
void DiffractionSolver::setDisplayModeK(DisplayMode newMode) {
  if (m_displayModeK != newMode) {
    m_displayModeK = newMode;
    emit displayModeKChanged();
  }
}

DiffractionSolver::DisplayMode DiffractionSolver::displayModeP() const {
  return m_displayModeP;
}
void DiffractionSolver::setDisplayModeP(DisplayMode newMode) {
  if (m_displayModeP != newMode) {
    m_displayModeP = newMode;
    emit displayModePChanged();
  }
}

double DiffractionSolver::paramA() const { return m_a; }
void DiffractionSolver::setParamA(double val) {
  if (m_a != val) {
    m_a = val;
    emit parametersChanged();
  }
}

double DiffractionSolver::paramB() const { return m_b; }
void DiffractionSolver::setParamB(double val) {
  if (m_b != val) {
    m_b = val;
    emit parametersChanged();
  }
}

double DiffractionSolver::paramC() const { return m_c; }
void DiffractionSolver::setParamC(double val) {
  if (m_c != val) {
    m_c = val;
    emit parametersChanged();
  }
}

int DiffractionSolver::nInner() const { return m_nInner; }
void DiffractionSolver::setNInner(int val) {
  if (m_nInner != val) {
    m_nInner = val;
    emit parametersChanged();
  }
}

int DiffractionSolver::nLeft() const { return m_nLeft; }
void DiffractionSolver::setNLeft(int val) {
  if (m_nLeft != val) {
    m_nLeft = val;
    emit parametersChanged();
  }
}

int DiffractionSolver::nRight() const { return m_nRight; }
void DiffractionSolver::setNRight(int val) {
  if (m_nRight != val) {
    m_nRight = val;
    emit parametersChanged();
  }
}

double DiffractionSolver::boundLeft() const { return m_boundLeft; }
void DiffractionSolver::setBoundLeft(double val) {
  if (m_boundLeft != val) {
    m_boundLeft = val;
    emit parametersChanged();
  }
}

double DiffractionSolver::boundRight() const { return m_boundRight; }
void DiffractionSolver::setBoundRight(double val) {
  if (m_boundRight != val) {
    m_boundRight = val;
    emit parametersChanged();
  }
}

double DiffractionSolver::omega() const { return m_omega; }
void DiffractionSolver::setOmega(double val) {
  if (m_omega != val) {
    m_omega = val;
    emit parametersChanged();
  }
}

double DiffractionSolver::eps() const { return m_eps; }
void DiffractionSolver::setEps(double val) {
  if (m_eps != val) {
    m_eps = val;
    emit parametersChanged();
  }
}

QVariantList DiffractionSolver::stepwiseSegments() const {
  return m_stepwiseSegments;
}
void DiffractionSolver::setStepwiseSegments(const QVariantList &val) {
  m_stepwiseSegments = val;
  emit parametersChanged();
}

double DiffractionSolver::alpha() const { return m_alpha; }
void DiffractionSolver::setAlpha(double val) {
  if (m_alpha != val) {
    m_alpha = val;
    emit parametersChanged();
  }
}

double DiffractionSolver::beta() const { return m_beta; }
void DiffractionSolver::setBeta(double val) {
  if (m_beta != val) {
    m_beta = val;
    emit parametersChanged();
  }
}

double DiffractionSolver::gamma() const { return m_gamma; }
void DiffractionSolver::setGamma(double val) {
  if (m_gamma != val) {
    m_gamma = val;
    emit parametersChanged();
  }
}

double DiffractionSolver::sigma() const { return m_sigma; }
void DiffractionSolver::setSigma(double val) {
  if (m_sigma != val) {
    m_sigma = val;
    emit parametersChanged();
  }
}

bool DiffractionSolver::hasAnalytic() const { return m_hasAnalytic; }
double DiffractionSolver::maxErrorU() const { return m_maxErrorU; }
double DiffractionSolver::maxErrorW() const { return m_maxErrorW; }
double DiffractionSolver::averageErrorU() const { return m_averageErrorU; }
double DiffractionSolver::averageErrorW() const { return m_averageErrorW; }
double DiffractionSolver::l2ErrorU() const { return m_l2ErrorU; }
double DiffractionSolver::l2ErrorW() const { return m_l2ErrorW; }
double DiffractionSolver::relativeErrorU() const { return m_relativeErrorU; }
double DiffractionSolver::relativeErrorW() const { return m_relativeErrorW; }
bool DiffractionSolver::isDebugBuild() const {
#ifdef NDEBUG
    return false;
#else
    return true;
#endif
}

double DiffractionSolver::reflection() const { return m_reflection; }
double DiffractionSolver::transmission() const { return m_transmission; }
double DiffractionSolver::powerLoss() const { return m_powerLoss; }
double DiffractionSolver::residual() const { return m_residual; }
bool DiffractionSolver::energyConserved() const { return std::abs(m_residual) < 5e-3; }

double DiffractionSolver::getK0() const { return m_omega / C_LIGHT; }

std::complex<double> DiffractionSolver::k_func(double x) const {
  double eps_val = 1.0;
  double sigma_val = 0.0;

  if (m_profile != KProfile::Stepwise) {
    if (x >= m_a && x <= m_b) {
      eps_val = m_eps;
      sigma_val = m_sigma;
      if (m_profile == KProfile::Linear) {
        eps_val += m_alpha * (x - m_a) / (m_b - m_a);
      } else if (m_profile == KProfile::Gaussian) {
        eps_val += m_beta * std::exp(-m_gamma * x * x);
      }
    }
  } else {
    for (const QVariant &v : m_stepwiseSegments) {
      QVariantMap map = v.toMap();
      double s_start = map["startX"].toDouble();
      double s_end = map["endX"].toDouble();
      if (x >= s_start && x <= s_end) {
        eps_val = map["eps"].toDouble();
        sigma_val = map["sigma"].toDouble();
        break;
      }
    }
  }

  double omega = m_omega;
  double k0 = getK0();

  // Return k where k^2 = k0^2 * eps + i * omega * MU_0 * sigma
  return std::sqrt(
      std::complex<double>(k0 * k0 * eps_val, omega * MU_0 * sigma_val));
}

std::complex<double> DiffractionSolver::u0_func(double x) const {
  double m_k0 = getK0();
  return std::exp(std::complex<double>(0.0, m_k0 * (x - m_c))) /
         std::complex<double>(0.0, 2.0 * m_k0);
}

std::complex<double>
DiffractionSolver::u_num_full(double x, const std::vector<double> &xm_inner,
                              const std::vector<std::complex<double>> &u_inner,
                              double h) const {
  double m_k0 = getK0();
  std::complex<double> result = u0_func(x);
  std::complex<double> integral(0.0, 0.0);
  size_t N = xm_inner.size();
  for (size_t j = 0; j < N; ++j) {
    double t0 = m_a + j * h;
    double t1 = m_a + (j + 1) * h;
    double xj = xm_inner[j];
    std::complex<double> k_val = k_func(xj);
    std::complex<double> I;
    if (x < t0) {
      I = (exp(std::complex<double>(0.0, m_k0 * (t1 - x))) -
           exp(std::complex<double>(0.0, m_k0 * (t0 - x)))) /
          std::complex<double>(0.0, m_k0);
    } else if (x > t1) {
      I = (exp(std::complex<double>(0.0, m_k0 * (x - t0))) -
           exp(std::complex<double>(0.0, m_k0 * (x - t1)))) /
          std::complex<double>(0.0, m_k0);
    } else {
      I = (exp(std::complex<double>(0.0, m_k0 * (x - t0))) -
           exp(std::complex<double>(0.0, m_k0 * (t1 - x))) - 2.0) /
          std::complex<double>(0.0, m_k0);
      ;
    }
    integral += (m_k0 * m_k0 - k_val * k_val) * u_inner[j] * I;
  }
  result += integral / std::complex<double>(0.0, 2.0 * m_k0);
  return result;
}

std::vector<std::complex<double>>
DiffractionSolver::solveGauss(std::vector<std::vector<std::complex<double>>> A,
                              std::vector<std::complex<double>> b) const {

  const size_t n = A.size();

  if (b.size() != n) {
    throw std::invalid_argument("Size mismatch between matrix and vector");
  }

  for (size_t i = 0; i < n; i++) {
    if (A[i].size() != n) {
      throw std::invalid_argument("Matrix A is not square");
    }
  }

  // The trailing-update loop dominates O(N^3) cost — parallelise it.
  const long long N = static_cast<long long>(n);
  for (long long col = 0; col < N; col++) {
    long long selected_row = col;
    double max_val = std::abs(A[col][col]);
    for (long long row = col + 1; row < N; row++) {
      double abs_val = std::abs(A[row][col]);
      if (abs_val > max_val) {
        max_val = abs_val;
        selected_row = row;
      }
    }

    if (max_val < 1e-14) {
      throw std::runtime_error("Matrix is singular");
    }

    if (selected_row != col) {
      std::swap(A[col], A[selected_row]);
      std::swap(b[col], b[selected_row]);
    }

    const std::complex<double> diag = A[col][col];
    #pragma omp parallel for schedule(static)
    for (long long row = col + 1; row < N; row++) {
      std::complex<double> factor = A[row][col] / diag;
      b[row] -= factor * b[col];
      std::complex<double> *Arow = A[row].data();
      const std::complex<double> *Acol = A[col].data();
      for (long long j = col; j < N; j++) {
        Arow[j] -= factor * Acol[j];
      }
    }
  }

  std::vector<std::complex<double>> x(n);
  for (size_t i = n; i-- > 0;) {
    std::complex<double> sum = b[i];
    for (size_t j = i + 1; j < n; j++) {
      sum -= A[i][j] * x[j];
    }
    x[i] = sum / A[i][i];
  }

  return x;
}

void DiffractionSolver::solveAndPlot(
    QAbstractSeries *seriesNumU, QAbstractSeries *seriesExactU,
    QAbstractSeries *seriesNumW, QAbstractSeries *seriesExactW,
    QAbstractSeries *seriesExtremaU, QAbstractSeries *seriesExtremaW,
    QAbstractSeries *seriesNumP, QAbstractSeries *seriesNumK) {
  try {
    double m_k0 = getK0();
    const double h = (m_b - m_a) / m_nInner;
    std::vector<double> xm_inner(m_nInner);
    for (int j = 0; j < m_nInner; ++j) {
      xm_inner[j] = m_a + (j + 0.5) * h;
    }

    // Formation of SLAE
    std::vector<std::vector<std::complex<double>>> A(
        m_nInner, std::vector<std::complex<double>>(m_nInner));
    std::vector<std::complex<double>> rhs(m_nInner);

    for (int i = 0; i < m_nInner; ++i) {
      double xi = xm_inner[i];
      rhs[i] = u0_func(xi);

      for (int j = 0; j < m_nInner; ++j) {
        double xj = xm_inner[j];
        double t0 = m_a + j * h;
        double t1 = m_a + (j + 1) * h;

        std::complex<double> I;
        if (xi < t0) {
          I = (exp(std::complex<double>(0.0, m_k0 * (t1 - xi))) -
               exp(std::complex<double>(0.0, m_k0 * (t0 - xi)))) /
              std::complex<double>(0.0, m_k0);
        } else if (xi > t1) {
          I = (exp(std::complex<double>(0.0, m_k0 * (xi - t0))) -
               exp(std::complex<double>(0.0, m_k0 * (xi - t1)))) /
              std::complex<double>(0.0, m_k0);
        } else {
          auto I1 = (exp(std::complex<double>(0.0, m_k0 * (xi - t0))) - 1.0) /
                    std::complex<double>(0.0, m_k0);
          auto I2 = (exp(std::complex<double>(0.0, m_k0 * (t1 - xi))) - 1.0) /
                    std::complex<double>(0.0, m_k0);
          I = I1 + I2;
        }

        std::complex<double> k_val = k_func(xj);
        std::complex<double> kernel = (m_k0 * m_k0 - k_val * k_val) * I /
                                      std::complex<double>(0.0, 2.0 * m_k0);

        if (i == j) {
          A[i][j] = std::complex<double>(1.0, 0.0) - kernel;
        } else {
          A[i][j] = -kernel;
        }
      }
    }

    std::vector<std::complex<double>> u_inner = solveGauss(A, rhs);

    double x_left_start = m_boundLeft;
    double x_right_end = m_boundRight;
    int N_total = m_nLeft + m_nInner + m_nRight;
    std::vector<double> xm_total(N_total);
    std::vector<std::complex<double>> u_num_total(N_total);
    std::vector<std::complex<double>> u_exact_total(N_total);

    double h_left = (m_a - x_left_start) / m_nLeft;
    for (int j = 0; j < m_nLeft; ++j) {
      xm_total[j] = x_left_start + (j + 0.5) * h_left;
      u_num_total[j] = u_num_full(xm_total[j], xm_inner, u_inner, h);
    }

    for (int j = 0; j < m_nInner; ++j) {
      int idx = m_nLeft + j;
      xm_total[idx] = xm_inner[j];
      u_num_total[idx] = u_inner[j];
    }

    double h_right = (x_right_end - m_b) / m_nRight;
    for (int j = 0; j < m_nRight; ++j) {
      int idx = m_nLeft + m_nInner + j;
      xm_total[idx] = m_b + (j + 0.5) * h_right;
      u_num_total[idx] = u_num_full(xm_total[idx], xm_inner, u_inner, h);
    }

    std::complex<double> A_coeff(0.0, 0.0), B_coeff(0.0, 0.0),
        C_coeff(0.0, 0.0), D_coeff(0.0, 0.0);

    bool currentHasAnalytic = (m_profile == KProfile::Constant);
    if (m_hasAnalytic != currentHasAnalytic) {
      m_hasAnalytic = currentHasAnalytic;
      emit hasAnalyticChanged();
    }

    m_maxErrorU = 0.0;
    m_averageErrorU = 0.0;
    m_averageErrorW = 0.0;
    m_l2ErrorU = 0.0;
    m_l2ErrorW = 0.0;
    m_relativeErrorU = 0.0;
    m_relativeErrorW = 0.0;
    double sumU2 = 0.0, sumExactU2 = 0.0;
    double sumW2 = 0.0, sumExactW2 = 0.0;

    if (m_hasAnalytic) {
      double omega = m_omega;
      std::complex<double> k2(m_k0 * m_k0 * m_eps, omega * MU_0 * m_sigma);
      const std::complex<double> k1 = std::sqrt(k2);
      const std::complex<double> i_unit(0.0, 1.0);

      std::complex<double> numerator_B =
          std::exp(i_unit * m_k0 * (m_a - m_b - m_c));

      B_coeff = numerator_B /
                (2.0 * i_unit * m_k0 * std::cos(k1 * (m_b - m_a)) +
                 ((m_k0 * m_k0 + k1 * k1) / k1) * std::sin(k1 * (m_b - m_a)));

      A_coeff = B_coeff * i_unit * (m_k0 * m_k0 - k1 * k1) / (2.0 * m_k0 * k1) *
                std::exp(i_unit * m_k0 * (m_a + m_b)) *
                std::sin(k1 * (m_a - m_b));

      // (R, T теперь считаются через поток Пойнтинга после if/else —
      // единообразно для всех профилей k(x), независимо от наличия аналитики.)

      std::complex<double> phase_C = std::exp(i_unit * (m_k0 * m_b - k1 * m_b));
      std::complex<double> phase_D = std::exp(i_unit * (m_k0 * m_b + k1 * m_b));
      C_coeff = (B_coeff / 2.0) * phase_C * (1.0 + m_k0 / k1);
      D_coeff = (B_coeff / 2.0) * phase_D * (1.0 - m_k0 / k1);

      for (int i = 0; i < N_total; ++i) {
        double x = xm_total[i];
        if (x < m_a) {
          u_exact_total[i] =
              std::exp(i_unit * m_k0 * (x - m_c)) / (2.0 * i_unit * m_k0) +
              A_coeff * std::exp(-i_unit * m_k0 * x);
        } else if (x > m_b) {
          u_exact_total[i] = B_coeff * std::exp(i_unit * m_k0 * x);
        } else {
          u_exact_total[i] = C_coeff * std::exp(i_unit * k1 * x) +
                             D_coeff * std::exp(-i_unit * k1 * x);
        }

        double err = std::abs(u_num_total[i] - u_exact_total[i]);
        if (err > m_maxErrorU)
          m_maxErrorU = err;
        m_averageErrorU += err;
        sumU2 += err * err;
        sumExactU2 += std::norm(u_exact_total[i]);
      }
      if (N_total > 0)
        m_averageErrorU /= N_total;
      const double mean_dx_total = (N_total > 1)
          ? (xm_total.back() - xm_total.front()) / (N_total - 1)
          : 0.0;
      m_l2ErrorU = std::sqrt(sumU2 * mean_dx_total);
      m_relativeErrorU = (sumExactU2 > 0.0)
          ? std::sqrt(sumU2 / sumExactU2) : 0.0;
    }

    // =====================================================================
    //  Закон сохранения энергии через поток вектора Пойнтинга на границах
    // =====================================================================
    // Время-усреднённая магнитуда вектора Пойнтинга в 1D (TE-поляризация,
    // конвенция e^{-iωt}) для одной компоненты поля u(x) = E_y(x):
    //     S(x) = (1/(2 ω μ₀)) · Im( u*(x) · u'(x) )
    //
    // Знак: S > 0 — поток в направлении +x.
    //
    // Вне поглощающего слоя слева (x < a):
    //   u(x) = u_inc(x) + u_refl(x), где u_refl расходится в −x;
    //   S(x_left) = S_inc − |S_refl|     (нетто-поток ВНУТРЬ слоя слева).
    // Вне слоя справа (x > b):
    //   u(x) = u_trans(x), расходится в +x;
    //   S(x_right) = S_trans             (поток ВОН из слоя справа).
    //
    // Падающая волна u_inc(x) = exp(i k₀ (x − c)) / (2 i k₀) даёт
    //   Im(u_inc* · u_inc') = 1/(4 k₀),  следовательно
    //   S_inc = (1/(2 ω μ₀)) · 1/(4 k₀) = 1/(8 ω μ₀ k₀).
    //
    // Безразмерные отношения (множитель 1/(2 ω μ₀) сокращается):
    //   R = 1 − Im(u_L* · u'_L) / (1/(4 k₀))    — доля отражённого
    //   T =     Im(u_R* · u'_R) / (1/(4 k₀))    — доля прошедшего
    //   P = P_abs / S_inc                        — доля поглощённого
    //
    // Поглощение P_abs = ∫_a^b ½ σ(x) |u(x)|² dx считается ниже
    // (m_powerLoss), что корректно учитывает любые σ(x) ≠ 0 (биоткани,
    // ступенчатые профили, и т. п.).
    //
    // Закон сохранения:  R + T + P = 1.  Невязка |1 − R − T − P| есть
    // ошибка дискретизации квадратурной схемы и численного дифференцирования.
    if (N_total >= 3) {
      // 3-точечные односторонние разности на границах сетки — порядок O(h²).
      const double hL_step = xm_total[1] - xm_total[0];
      const double hR_step = xm_total[N_total - 1] - xm_total[N_total - 2];
      const std::complex<double> uL_val = u_num_total.front();
      const std::complex<double> uR_val = u_num_total.back();
      const std::complex<double> uL_der =
          (-1.5 * u_num_total[0] + 2.0 * u_num_total[1]
           - 0.5 * u_num_total[2]) / hL_step;
      const std::complex<double> uR_der =
          ( 1.5 * u_num_total[N_total - 1]
           - 2.0 * u_num_total[N_total - 2]
           + 0.5 * u_num_total[N_total - 3]) / hR_step;
      const double imL_flux = std::imag(std::conj(uL_val) * uL_der);
      const double imR_flux = std::imag(std::conj(uR_val) * uR_der);
      const double imIncidentFlux = 1.0 / (4.0 * m_k0);
      m_reflection   = 1.0 - imL_flux / imIncidentFlux;
      m_transmission =       imR_flux / imIncidentFlux;
    } else {
      // Деградированная сетка — недостаточно точек для 3-точечной разности.
      m_reflection = 0.0;
      m_transmission = 0.0;
    }

    // Setup QtCharts points arrays
    QList<QPointF> pointsNumU, pointsExactU;
    for (int i = 0; i < N_total; ++i) {
      double valNumU = 0.0, valExactU = 0.0;
      if (m_displayMode == DisplayMode::RealPart) {
        valNumU = std::real(u_num_total[i]);
        if (m_hasAnalytic)
          valExactU = std::real(u_exact_total[i]);
      } else if (m_displayMode == DisplayMode::ImaginaryPart) {
        valNumU = std::imag(u_num_total[i]);
        if (m_hasAnalytic)
          valExactU = std::imag(u_exact_total[i]);
      } else { // Modulus
        valNumU = std::abs(u_num_total[i]);
        if (m_hasAnalytic)
          valExactU = std::abs(u_exact_total[i]);
      }

      pointsNumU.append(QPointF(xm_total[i], valNumU));
      if (m_hasAnalytic) {
        pointsExactU.append(QPointF(xm_total[i], valExactU));
      }
    }

    std::vector<std::complex<double>> u_prime_total(N_total);
    for (int i = 0; i < N_total; ++i) {
      if (i == 0) {
        u_prime_total[i] =
            (u_num_total[1] - u_num_total[0]) / (xm_total[1] - xm_total[0]);
      } else if (i == N_total - 1) {
        u_prime_total[i] =
            (u_num_total[N_total - 1] - u_num_total[N_total - 2]) /
            (xm_total[N_total - 1] - xm_total[N_total - 2]);
      } else {
        u_prime_total[i] = (u_num_total[i + 1] - u_num_total[i - 1]) /
                           (xm_total[i + 1] - xm_total[i - 1]);
      }
    }

    std::vector<double> w_num_total(N_total);
    QList<QPointF> pointsNumW, pointsExactW, pointsNumP, pointsNumK;
    m_powerLoss = 0.0;

    for (int i = 0; i < N_total; ++i) {
      double x = xm_total[i];
      std::complex<double> k_val =
          (x < m_a || x > m_b) ? std::complex<double>(m_k0, 0.0) : k_func(x);

      double P_local = 0.0;
      if (x >= m_a && x <= m_b) {
        double sigma_val = std::imag(k_val * k_val);
        double step_inner = h; // inner grid always has uniform step 'h'

        double u_val2 = 0.0;
        if (m_displayModeP == DisplayMode::RealPart) {
          u_val2 = std::real(u_num_total[i]) * std::real(u_num_total[i]);
        } else if (m_displayModeP == DisplayMode::ImaginaryPart) {
          u_val2 = std::imag(u_num_total[i]) * std::imag(u_num_total[i]);
        } else {
          u_val2 = std::norm(u_num_total[i]);
        }

        m_powerLoss += 0.5 * sigma_val * std::norm(u_num_total[i]) * step_inner;
        P_local = 0.5 * sigma_val * u_val2 * 8.0 * m_k0;
      }
      pointsNumP.append(QPointF(x, P_local));

      double valK = 0.0;
      if (m_displayModeK == DisplayMode::RealPart) {
        valK = std::real(k_val);
      } else if (m_displayModeK == DisplayMode::ImaginaryPart) {
        valK = std::imag(k_val);
      } else { // Modulus
        valK = std::abs(k_val);
      }
      pointsNumK.append(QPointF(x, valK));

      double u_val2 = 0.0, up_val2 = 0.0;
      if (m_displayModeW == DisplayMode::RealPart) {
        u_val2 = std::real(u_num_total[i]) * std::real(u_num_total[i]);
        up_val2 = std::real(u_prime_total[i]) * std::real(u_prime_total[i]);
      } else if (m_displayModeW == DisplayMode::ImaginaryPart) {
        u_val2 = std::imag(u_num_total[i]) * std::imag(u_num_total[i]);
        up_val2 = std::imag(u_prime_total[i]) * std::imag(u_prime_total[i]);
      } else {
        u_val2 = std::norm(u_num_total[i]);
        up_val2 = std::norm(u_prime_total[i]);
      }
      w_num_total[i] = 0.5 * (u_val2 + up_val2 / std::norm(k_val));
      pointsNumW.append(QPointF(x, w_num_total[i]));
    }

    m_powerLoss *= 8.0 * m_k0; // Normalize power loss to incident flux
                               // (1/(4*k0) -> * 8*k0 for 0.5 * P_loss)
    m_residual = std::abs(1.0 - m_reflection - m_transmission - m_powerLoss);

    if (m_hasAnalytic) {
      double omega = m_omega;
      std::complex<double> k2(m_k0 * m_k0 * m_eps, omega * MU_0 * m_sigma);
      const std::complex<double> k1 = std::sqrt(k2);
      const std::complex<double> i_unit(0.0, 1.0);
      std::vector<double> w_exact_total(N_total);

      for (int i = 0; i < N_total; ++i) {
        double x = xm_total[i];
        std::complex<double> u_ex, u_prime_ex;
        if (x < m_a) {
          u_ex = std::exp(i_unit * m_k0 * (x - m_c)) / (2.0 * i_unit * m_k0) +
                 A_coeff * std::exp(-i_unit * m_k0 * x);
          u_prime_ex = std::exp(i_unit * m_k0 * (x - m_c)) / 2.0 -
                       i_unit * m_k0 * A_coeff * std::exp(-i_unit * m_k0 * x);
        } else if (x > m_b) {
          u_ex = B_coeff * std::exp(i_unit * m_k0 * x);
          u_prime_ex = i_unit * m_k0 * B_coeff * std::exp(i_unit * m_k0 * x);
        } else {
          u_ex = C_coeff * std::exp(i_unit * k1 * x) +
                 D_coeff * std::exp(-i_unit * k1 * x);
          u_prime_ex = i_unit * k1 *
                       (C_coeff * std::exp(i_unit * k1 * x) -
                        D_coeff * std::exp(-i_unit * k1 * x));
        }
        std::complex<double> k_val =
            (x < m_a || x > m_b) ? std::complex<double>(m_k0, 0.0) : k1;

        double u_ex_val2 = 0.0, up_ex_val2 = 0.0;
        if (m_displayModeW == DisplayMode::RealPart) {
          u_ex_val2 = std::real(u_ex) * std::real(u_ex);
          up_ex_val2 = std::real(u_prime_ex) * std::real(u_prime_ex);
        } else if (m_displayModeW == DisplayMode::ImaginaryPart) {
          u_ex_val2 = std::imag(u_ex) * std::imag(u_ex);
          up_ex_val2 = std::imag(u_prime_ex) * std::imag(u_prime_ex);
        } else {
          u_ex_val2 = std::norm(u_ex);
          up_ex_val2 = std::norm(u_prime_ex);
        }
        w_exact_total[i] = 0.5 * (u_ex_val2 + up_ex_val2 / std::norm(k_val));
        pointsExactW.append(QPointF(x, w_exact_total[i]));

        double err = std::abs(w_num_total[i] - w_exact_total[i]);
        if (err > m_maxErrorW)
          m_maxErrorW = err;
        m_averageErrorW += err;
        sumW2 += err * err;
        sumExactW2 += w_exact_total[i] * w_exact_total[i];
      }
      if (N_total > 0)
        m_averageErrorW /= N_total;
      const double mean_dx_w = (N_total > 1)
          ? (xm_total.back() - xm_total.front()) / (N_total - 1)
          : 0.0;
      m_l2ErrorW = std::sqrt(sumW2 * mean_dx_w);
      m_relativeErrorW = (sumExactW2 > 0.0)
          ? std::sqrt(sumW2 / sumExactW2) : 0.0;
    }

    // Apply data to the series passed from QML
    if (auto *series = qobject_cast<QXYSeries *>(seriesNumU)) {
      series->replace(pointsNumU);
    }
    if (auto *series = qobject_cast<QXYSeries *>(seriesExactU)) {
      series->replace(pointsExactU);
    }
    if (auto *series = qobject_cast<QXYSeries *>(seriesNumW)) {
      series->replace(pointsNumW);
    }
    if (auto *series = qobject_cast<QXYSeries *>(seriesExactW)) {
      series->replace(pointsExactW);
    }
    if (auto *series = qobject_cast<QXYSeries *>(seriesNumP)) {
      series->replace(pointsNumP);
    }
    if (auto *series = qobject_cast<QXYSeries *>(seriesNumK)) {
      series->replace(pointsNumK);
    }

    // Extrema finding
    auto findLocalExtrema = [](const QList<QPointF> &pts) {
      QList<QPointF> ext;
      if (pts.size() < 3)
        return ext;
      for (int i = 1; i < pts.size() - 1; ++i) {
        double prevY = pts[i - 1].y();
        double currY = pts[i].y();
        double nextY = pts[i + 1].y();
        // Check for local max/min with a small epsilon to avoid noise issues if
        // any, but here data is analytic/smooth enough.
        if ((currY > prevY && currY > nextY) ||
            (currY < prevY && currY < nextY)) {
          ext.append(pts[i]);
        }
      }
      return ext;
    };

    if (auto *series = qobject_cast<QXYSeries *>(seriesExtremaU)) {
      series->replace(findLocalExtrema(pointsNumU));
    }
    if (auto *series = qobject_cast<QXYSeries *>(seriesExtremaW)) {
      series->replace(findLocalExtrema(pointsNumW));
    }

    emit resultsComputed();
  } catch (const std::exception &e) {
    emit calculationError(QString::fromLocal8Bit(e.what()));
  }
}

// Convergence study (debug only): for several values of n_inner from n_min to
// n_max (logarithmic spacing), run solveAndPlot without chart series and
// collect L²/max errors of the field and the energy density. Returns
// [{n, l2ErrorU, maxErrorU, l2ErrorW, maxErrorW, residual}, ...] (plus
// optional meta entry with skipped count). The original n_inner is restored
// before returning, and a final solve is issued to refresh internal state.
QVariantList DiffractionSolver::computeConvergenceData(int n_min, int n_max,
                                                       int n_points) {
  QVariantList result;
#ifdef NDEBUG
  Q_UNUSED(n_min);
  Q_UNUSED(n_max);
  Q_UNUSED(n_points);
  return result;
#else
  if (!m_hasAnalytic) return result;
  if (n_points < 2 || n_min < 4 || n_max <= n_min) return result;

  const int savedNInner = m_nInner;
  int skipped = 0;

  const double lo = std::log(static_cast<double>(n_min));
  const double hi = std::log(static_cast<double>(n_max));
  for (int p = 0; p < n_points; ++p) {
    double t = (n_points > 1) ? double(p) / (n_points - 1) : 0.0;
    int n = static_cast<int>(std::round(std::exp(lo + t * (hi - lo))));
    n = std::max(4, n);
    m_nInner = n;
    try {
      // Run solver without chart series — we only need scalar metrics.
      solveAndPlot(nullptr, nullptr, nullptr, nullptr, nullptr, nullptr,
                   nullptr, nullptr);
      QVariantMap pt;
      pt["n"] = n;
      pt["l2ErrorU"] = m_l2ErrorU;
      pt["maxErrorU"] = m_maxErrorU;
      pt["l2ErrorW"] = m_l2ErrorW;
      pt["maxErrorW"] = m_maxErrorW;
      pt["residual"] = std::abs(m_residual);
      result.append(pt);
    } catch (...) {
      ++skipped;
    }
  }

  if (skipped > 0) {
    QVariantMap meta;
    meta["__meta__"] = true;
    meta["attempted"] = n_points;
    meta["skipped"] = skipped;
    result.append(meta);
  }

  // Restore the user's original n_inner and do one final scalar pass to
  // refresh the displayed metrics. Chart series are owned by QML and were not
  // touched during the loop, so they remain consistent with the user's last
  // explicit calculation.
  m_nInner = savedNInner;
  try {
    solveAndPlot(nullptr, nullptr, nullptr, nullptr, nullptr, nullptr, nullptr,
                 nullptr);
  } catch (...) {
    // ignore — won't happen in practice
  }
  return result;
#endif
}
