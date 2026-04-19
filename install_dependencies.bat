@echo off
echo =======================================================
echo TechVista SAP BTP Project - Dependency Installer
echo =======================================================

echo.
echo [1/3] Installing global SAP development tools (@sap/cds-dk, @ui5/cli)...
call npm install -g @sap/cds-dk @ui5/cli

echo.
echo [2/3] Installing Vendor Portal (CAP Service) dependencies...
if exist vendor-portal\ (
    cd vendor-portal
    call npm install
    cd ..
) else (
    echo Directory 'vendor-portal' not found. Skipping.
)

echo.
echo [3/3] Installing Vendor Payment Fiori App dependencies...
if exist vendor-payment-app\ (
    cd vendor-payment-app
    call npm install
    cd ..
) else (
    echo Directory 'vendor-payment-app' not found. Skipping.
)

echo.
echo =======================================================
echo Installation Complete!
echo =======================================================
pause