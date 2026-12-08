#include "VEGAVehicleConfigUITest.h"

#include <QtCore/QPointer>
#include <QtCore/QRegularExpression>
#include <QtQuick/QQuickItem>
#include <QtQuick/QQuickWindow>
#include <QtTest/QTest>

#include "AutoPilotPlugin.h"
#include "MockLink.h"
#include "VEGAAutoPilotPlugin.h"
#include "VEGAParameterController.h"
#include "Vehicle.h"

UT_REGISTER_TEST(VEGAVehicleConfigUITest, TestLabel::Integration)

namespace {

void typeTextIntoWindow(QQuickWindow* window, const QString& text)
{
    for (const QChar c : text) {
        QTest::keyClick(window, c.toLatin1());
    }
}

}  // namespace

void VEGAVehicleConfigUITest::_testVegaConfigAllElevenSections()
{
    runWithMockLink(
        [] { return MockLink::startVegaAriesMockLink(); },
        [&](QPointer<MockLink> /*mockLink*/, Vehicle* vehicle) {
            QVERIFY(vehicle);
            QVERIFY2(vehicle->vegaFirmware(), "VEGA ARIES MockLink was not identified as VEGA");

            navigateToConfigureView();
            if (QTest::currentTestFailed()) {
                return;
            }

            QVERIFY2(findVisibleItem(_rootItem, QStringLiteral("vegaConfig_root"), 3000),
                     "vegaConfig_root not visible for confirmed VEGA ARIES vehicle");

            QQuickItem* const stockSummary = findItem(_rootItem, QStringLiteral("vehicleConfig_summary"));
            QVERIFY2(!stockSummary || !stockSummary->isVisible(),
                     "Stock vehicleConfig_summary should be hidden when VEGA Vehicle Setup is active");

            QQuickItem* const pageLoader = findVisibleItem(_rootItem, QStringLiteral("vegaConfig_pageLoader"), 3000);
            QVERIFY2(pageLoader, "vegaConfig_pageLoader not found");

            static const QStringList kAllSectionIds = {
                QStringLiteral("summary"),     QStringLiteral("frame"),    QStringLiteral("radio"),
                QStringLiteral("flightModes"), QStringLiteral("sensors"),  QStringLiteral("power"),
                QStringLiteral("motors"),      QStringLiteral("safety"),   QStringLiteral("tuning"),
                QStringLiteral("parameters"),  QStringLiteral("firmware"),
            };

            for (const QString& sectionId : kAllSectionIds) {
                const QString navObjName = QStringLiteral("vegaConfig_nav_") + sectionId;
                QQuickItem* const navBtn = findVisibleItem(_rootItem, navObjName, 3000);
                QVERIFY2(navBtn, qPrintable(QStringLiteral("Missing VEGA nav button: %1").arg(navObjName)));

                QVERIFY2(scrollIntoView(navBtn, QStringLiteral("vegaConfig_navFlickable")),
                         qPrintable(QStringLiteral("Failed to scroll VEGA nav button into view: %1").arg(navObjName)));
                QVERIFY2(clickButton(navObjName),
                         qPrintable(QStringLiteral("Failed to click VEGA nav button: %1").arg(navObjName)));

                QTRY_VERIFY2_WITH_TIMEOUT(
                    pageLoader->property("status").toInt() == 1 &&
                        pageLoader->property("item").value<QQuickItem*>() != nullptr,
                    qPrintable(QStringLiteral("VEGA page did not finish loading for section: %1").arg(sectionId)),
                    3000);

                QQuickItem* const pageItem = pageLoader->property("item").value<QQuickItem*>();
                QVERIFY2(pageItem->isVisible() && (pageItem->width() > 0.0) && (pageItem->height() > 0.0),
                         qPrintable(QStringLiteral("VEGA page item is hidden or zero-sized: %1").arg(sectionId)));

                if (sectionId == QLatin1String("parameters")) {
                    QVERIFY2(findVisibleItem(_rootItem, QStringLiteral("vegaParams_row_GYRO_BIAS_X_MDPS"), 3000),
                             "VEGA Parameters ListView initial row did not finish incubating");
                }
            }
        });
}

void VEGAVehicleConfigUITest::_testGenericVehicleUsesStockConfigView()
{
    ignoreLogMessage("ComponentInformation.RequestMetaDataTypeStateMachine", QtWarningMsg,
                     QRegularExpression(QStringLiteral("COMP_METADATA_TYPE_GENERAL : failed to load metadata")));
    runWithMockLink([] { return MockLink::startGenericMockLink(); },
                    [&](QPointer<MockLink> /*mockLink*/, Vehicle* vehicle) {
                        QVERIFY(vehicle);
                        QVERIFY2(!vehicle->vegaFirmware(), "Generic MockLink must not be identified as VEGA");

                        navigateToConfigureView();
                        if (QTest::currentTestFailed()) {
                            return;
                        }

                        QVERIFY2(findVisibleItem(_rootItem, QStringLiteral("vehicleConfig_summary"), 3000),
                                 "Stock vehicleConfig_summary should be visible for non-VEGA generic vehicle");

                        QQuickItem* const vegaRoot = findItem(_rootItem, QStringLiteral("vegaConfig_root"));
                        QVERIFY2(!vegaRoot || !vegaRoot->isVisible(),
                                 "vegaConfig_root must not be active for non-VEGA generic vehicle");
                    });
}

void VEGAVehicleConfigUITest::_testVegaParameterBrowserAndFiltering()
{
    runWithMockLink(
        [] { return MockLink::startVegaAriesMockLink(); },
        [&](QPointer<MockLink> mockLink, Vehicle* vehicle) {
            QVERIFY(vehicle);
            auto* const autoPilot = qobject_cast<VEGAAutoPilotPlugin*>(vehicle->autopilotPlugin());
            QVERIFY(autoPilot);
            VEGAParameterController* const ctrl = autoPilot->parameterController();
            QVERIFY(ctrl);

            QTRY_COMPARE_WITH_TIMEOUT(ctrl->readState(), VEGAParameterController::ReadState::Loaded,
                                      TestTimeout::mediumMs());

            navigateToConfigureView();
            if (QTest::currentTestFailed()) {
                return;
            }

            QQuickItem* const paramsNavBtn =
                findVisibleItem(_rootItem, QStringLiteral("vegaConfig_nav_parameters"), 3000);
            QVERIFY(paramsNavBtn);
            QVERIFY(scrollIntoView(paramsNavBtn, QStringLiteral("vegaConfig_navFlickable")));
            QVERIFY(clickButton(QStringLiteral("vegaConfig_nav_parameters")));
            QVERIFY(findVisibleItem(_rootItem, QStringLiteral("vegaParams_root"), 3000));
            QVERIFY(findVisibleItem(_rootItem, QStringLiteral("vegaParams_ramWarningBanner"), 3000));

            // Confirm all 52 parameters exposed in filtered list initially
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->parameterModel()->rowCount(), 52, 3000);
            QQuickItem* const countLabel = findVisibleItem(_rootItem, QStringLiteral("vegaParams_countLabel"), 3000);
            QVERIFY(countLabel);
            QVERIFY(countLabel->property("text").toString().contains(QStringLiteral("52 of 52")));

            // Search filtering via search bar
            QVERIFY(clickButton(QStringLiteral("vegaParams_searchField")));
            typeTextIntoWindow(_window, QStringLiteral("BARO_POLL_MS"));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->parameterModel()->rowCount(), 1, 3000);

            // Clear filters restores all 52
            QVERIFY(clickButton(QStringLiteral("vegaParams_clearFiltersButton")));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->parameterModel()->rowCount(), 52, 3000);

            // Category + Editable filter verification
            ctrl->setCategoryFilter(QStringLiteral("Frame"));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->parameterModel()->rowCount(), 2, 3000);
            ctrl->setCategoryFilter(QStringLiteral("All"));
            ctrl->setEditableFilter(QStringLiteral("Read-Only"));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->parameterModel()->rowCount(), 24, 3000);
            QVERIFY(clickButton(QStringLiteral("vegaParams_clearFiltersButton")));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->parameterModel()->rowCount(), 52, 3000);

            // Read-only parameter detail pane disables editing & apply
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_row_SYS_CLK_HZ"),
                                        QStringLiteral("vegaParams_listView")));
            QVERIFY(verifyText(QStringLiteral("vegaParams_detailName"), QStringLiteral("SYS_CLK_HZ"),
                               QStringLiteral("Detail pane after selecting SYS_CLK_HZ")));
            QVERIFY(verifyEnabled(QStringLiteral("vegaParams_draftInput"), false, QStringLiteral("SYS_CLK_HZ input")));
            QVERIFY(verifyEnabled(QStringLiteral("vegaParams_applyButton"), false, QStringLiteral("SYS_CLK_HZ apply")));

            // Writable parameter selection -> local invalid input rejected before Apply
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_row_IMU_WARMUP"),
                                        QStringLiteral("vegaParams_listView")));
            QVERIFY(verifyText(QStringLiteral("vegaParams_detailName"), QStringLiteral("IMU_WARMUP"),
                               QStringLiteral("Detail pane after selecting IMU_WARMUP")));
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_draftInput"),
                                        QStringLiteral("vegaParams_detailFlickable")));
            QTest::keyClick(_window, Qt::Key_A, Qt::ControlModifier);
            typeTextIntoWindow(_window, QStringLiteral("abc"));
            QVERIFY(
                verifyEnabled(QStringLiteral("vegaParams_applyButton"), false, QStringLiteral("Invalid text input")));

            // Valid value -> Apply to RAM -> confirmed banner and confirmedDisplayValue update
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_draftInput"),
                                        QStringLiteral("vegaParams_detailFlickable")));
            QTest::keyClick(_window, Qt::Key_A, Qt::ControlModifier);
            typeTextIntoWindow(_window, QStringLiteral("12"));
            QVERIFY(verifyEnabled(QStringLiteral("vegaParams_applyButton"), true,
                                  QStringLiteral("Valid IMU_WARMUP draft")));
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_applyButton"),
                                        QStringLiteral("vegaParams_detailFlickable")));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("IMU_WARMUP"))->confirmedValue(), 12,
                                      TestTimeout::mediumMs());
            QVERIFY(
                verifyText(QStringLiteral("vegaParams_statusBannerText"),
                           QStringLiteral("Parameter updated in firmware RAM. This change will not survive a reboot."),
                           QStringLiteral("Post-write RAM notice")));
            QTRY_VERIFY_WITH_TIMEOUT(!ctrl->writeInProgress(), TestTimeout::mediumMs());

            // Simulated timeout followed by Retry button click
            mockLink->setParamSetFailureMode(MockLink::FailParamSetNoAck);
            ignoreLogMessage(
                "Utilities.StateMachine.QGCStateMachine", QtWarningMsg,
                QRegularExpression(QStringLiteral("Timeout \"ParameterManager PARAM_SET:WaitForParamResponseState\"")));
            expectAppMessage(QRegularExpression(QStringLiteral("Parameter write failed")));
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_draftInput"),
                                        QStringLiteral("vegaParams_detailFlickable")));
            QTest::keyClick(_window, Qt::Key_A, Qt::ControlModifier);
            typeTextIntoWindow(_window, QStringLiteral("16"));
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_applyButton"),
                                        QStringLiteral("vegaParams_detailFlickable")));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("IMU_WARMUP"))->writeState(),
                                      static_cast<int>(VEGAParameterController::WriteState::WriteTimedOut),
                                      TestTimeout::mediumMs());
            QCOMPARE(ctrl->entryForName(QStringLiteral("IMU_WARMUP"))->confirmedValue(), 12);
            QVERIFY2(acceptDialog(TestTimeout::shortMs()), "Failed to accept Parameter write failed dialog");
            QTRY_VERIFY_WITH_TIMEOUT(!findVisibleItem(_rootItem, QStringLiteral("popupDialog_acceptButton"), 0),
                                     TestTimeout::shortMs());
            verifyExpectedLogMessage();
            QTRY_VERIFY_WITH_TIMEOUT(!ctrl->writeInProgress(), TestTimeout::mediumMs());
            QVERIFY(findVisibleItemScrolled(QStringLiteral("vegaParams_retryButton"),
                                            QStringLiteral("vegaParams_detailFlickable")));

            mockLink->setParamSetFailureMode(MockLink::FailParamSetNone);
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_retryButton"),
                                        QStringLiteral("vegaParams_detailFlickable")));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("IMU_WARMUP"))->confirmedValue(), 16,
                                      TestTimeout::mediumMs());
            QTRY_VERIFY_WITH_TIMEOUT(!ctrl->writeInProgress(), TestTimeout::mediumMs());

            // Enum parameter selection exercises vegaParams_enumCombo visibility, model, and draft/apply flow
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_row_FRAME_TYPE"),
                                        QStringLiteral("vegaParams_listView")));
            QVERIFY(verifyText(QStringLiteral("vegaParams_detailName"), QStringLiteral("FRAME_TYPE"),
                               QStringLiteral("Detail pane after selecting FRAME_TYPE")));
            QQuickItem* const enumCombo = findVisibleItemScrolled(QStringLiteral("vegaParams_enumCombo"),
                                                                  QStringLiteral("vegaParams_detailFlickable"));
            QVERIFY2(enumCombo, "vegaParams_enumCombo must be visible for FRAME_TYPE");
            QVERIFY(
                verifyEnabled(QStringLiteral("vegaParams_enumCombo"), true, QStringLiteral("FRAME_TYPE enum combo")));
            QCOMPARE(enumCombo->property("currentIndex").toInt(), 1);
            QVERIFY(QMetaObject::invokeMethod(enumCombo, "activated", Q_ARG(int, 0)));
            QCOMPARE(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->draftText(), QStringLiteral("0"));
            QVERIFY(
                verifyEnabled(QStringLiteral("vegaParams_applyButton"), true, QStringLiteral("FRAME_TYPE enum draft")));
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_applyButton"),
                                        QStringLiteral("vegaParams_detailFlickable")));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedDisplayValue(),
                                      QStringLiteral("Plus (0)"), TestTimeout::mediumMs());
            QTRY_VERIFY_WITH_TIMEOUT(!ctrl->writeInProgress(), TestTimeout::mediumMs());

            QVERIFY(QMetaObject::invokeMethod(enumCombo, "activated", Q_ARG(int, 1)));
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaParams_applyButton"),
                                        QStringLiteral("vegaParams_detailFlickable")));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedDisplayValue(),
                                      QStringLiteral("X (1)"), TestTimeout::mediumMs());
            QTRY_VERIFY_WITH_TIMEOUT(!ctrl->writeInProgress(), TestTimeout::mediumMs());
        });
}

void VEGAVehicleConfigUITest::_testVegaFrameConfigurationUI()
{
    runWithMockLink(
        [] { return MockLink::startVegaAriesMockLink(); },
        [&](QPointer<MockLink> mockLink, Vehicle* vehicle) {
            QVERIFY(vehicle);
            auto* const autoPilot = qobject_cast<VEGAAutoPilotPlugin*>(vehicle->autopilotPlugin());
            QVERIFY(autoPilot);
            VEGAParameterController* const ctrl = autoPilot->parameterController();
            QVERIFY(ctrl);

            QTRY_COMPARE_WITH_TIMEOUT(ctrl->readState(), VEGAParameterController::ReadState::Loaded,
                                      TestTimeout::mediumMs());

            navigateToConfigureView();
            if (QTest::currentTestFailed()) {
                return;
            }

            QQuickItem* const frameNavBtn = findVisibleItem(_rootItem, QStringLiteral("vegaConfig_nav_frame"), 3000);
            QVERIFY(frameNavBtn);
            QVERIFY(scrollIntoView(frameNavBtn, QStringLiteral("vegaConfig_navFlickable")));
            QVERIFY(clickButton(QStringLiteral("vegaConfig_nav_frame")));
            QVERIFY(findVisibleItem(_rootItem, QStringLiteral("vegaFrame_root"), 3000));
            QVERIFY(findVisibleItem(_rootItem, QStringLiteral("vegaFrame_ramBanner"), 3000));

            QQuickItem* const frameSvg = findVisibleItem(_rootItem, QStringLiteral("vegaFrame_airframeSvg"), 3000);
            QVERIFY(frameSvg);
            QCOMPARE(frameSvg->property("source").toString(), QStringLiteral("/qmlimages/Airframe/QuadRotorX.svg"));

            // Selecting Quad Plus updates only local draft; confirmed value & icon must stay X until ACK
            QVERIFY(clickButton(QStringLiteral("vegaFrame_selectPlus")));
            QCOMPARE(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedValue(), 1);
            QCOMPARE(frameSvg->property("source").toString(), QStringLiteral("/qmlimages/Airframe/QuadRotorX.svg"));

            // Apply -> wait for confirmed firmware RAM ACK -> icon & confirmed label update to Plus
            QVERIFY(clickButtonScrolled(QStringLiteral("vegaFrame_applyButton"), QStringLiteral("vegaFrame_root")));
            QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedValue(), 0,
                                      TestTimeout::mediumMs());
            QTRY_COMPARE_WITH_TIMEOUT(frameSvg->property("source").toString(),
                                      QStringLiteral("/qmlimages/Airframe/QuadRotorPlus.svg"), 3000);
            QTRY_VERIFY_WITH_TIMEOUT(!ctrl->writeInProgress(), TestTimeout::mediumMs());

            // Simulate reboot + refresh restores X (1) in UI
            mockLink->simulateVegaReboot();
            ctrl->refreshParameters();
            QTRY_COMPARE_WITH_TIMEOUT(frameSvg->property("source").toString(),
                                      QStringLiteral("/qmlimages/Airframe/QuadRotorX.svg"), TestTimeout::mediumMs());
        });
}
