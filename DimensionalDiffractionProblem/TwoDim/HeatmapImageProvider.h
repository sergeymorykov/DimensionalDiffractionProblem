#ifndef HEATMAPIMAGEPROVIDER_H
#define HEATMAPIMAGEPROVIDER_H

#include <QQuickImageProvider>
#include <QImage>

class HeatmapImageProvider : public QQuickImageProvider
{
public:
    HeatmapImageProvider();
    QImage requestImage(const QString &id, QSize *size, const QSize &requestedSize) override;
};

#endif // HEATMAPIMAGEPROVIDER_H
