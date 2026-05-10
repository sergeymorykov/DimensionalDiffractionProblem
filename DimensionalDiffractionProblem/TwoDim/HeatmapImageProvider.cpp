#include "HeatmapImageProvider.h"
#include <map>
#include <QString>
#include <QMutex>
#include <QMutexLocker>

extern std::map<QString, QImage>& getGlobalImages();
extern QMutex &getGlobalImageMutex();

HeatmapImageProvider::HeatmapImageProvider()
    : QQuickImageProvider(QQuickImageProvider::Image)
{
}

QImage HeatmapImageProvider::requestImage(const QString &id, QSize *size, const QSize &requestedSize)
{
    QString actualId = id.split('?').first();
    QImage image;
    {
        QMutexLocker locker(&getGlobalImageMutex());
        auto &images = getGlobalImages();
        if (images.find(actualId) != images.end()) {
            image = images[actualId];
        }
    }

    if (image.isNull()) {
        // Return a dummy image if not found
        image = QImage(400, 400, QImage::Format_RGB32);
        image.fill(Qt::black);
    }
    
    if (size) {
        *size = image.size();
    }
    
    if (requestedSize.width() > 0 && requestedSize.height() > 0) {
        image = image.scaled(requestedSize.width(), requestedSize.height(), Qt::KeepAspectRatio);
    }
    
    return image;
}
