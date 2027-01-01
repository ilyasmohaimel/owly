#include <KPluginFactory>
#include <Purpose/PluginBase>
#include <QFileInfo>
#include <QProcess>

class AirDropJob final : public Purpose::Job
{
public:
    using Purpose::Job::Job;

    void start() override
    {
        QStringList files;
        for (const auto &value : data().value(QStringLiteral("urls")).toArray()) {
            const QUrl url(value.toString());
            if (!url.isLocalFile() || !QFileInfo(url.toLocalFile()).isFile()) {
                setError(KJob::UserDefinedError);
                setErrorText(tr("AirDrop can send local files only."));
                emitResult();
                return;
            }
            files.append(url.toLocalFile());
        }
        const QString launcher = QStringLiteral("frost-airdrop-ui");
        if (files.isEmpty() || !QProcess::startDetached(launcher, files)) {
            setError(KJob::UserDefinedError);
            setErrorText(tr("Could not open AirDrop for the selected files."));
        }
        emitResult();
    }
};

class FrostAirDropPlugin final : public Purpose::PluginBase
{
    Q_OBJECT
public:
    using Purpose::PluginBase::PluginBase;
    Purpose::Job *createJob() const override { return new AirDropJob; }
};

K_PLUGIN_CLASS_WITH_JSON(FrostAirDropPlugin, "airdrop.json")
#include "airdrop.moc"
