@echo off

echo TechVista SAP BTP Project - Local Development Runner

echo.

echo Starting Vendor Portal (CAP Service) in a new window...
if exist vendor-portal\ (
    start "Vendor Portal CAP Service" cmd /k "cd vendor-portal && npx cds watch"
) else (
    echo [WARNING] Directory 'vendor-portal' not found. Make sure the folder exists.
)

echo Starting Vendor Payment Fiori App in a new window...
if exist vendor-payment-app\ (
    start "Vendor Payment Fiori App" cmd /k "cd vendor-payment-app && npm start"
) else (
    echo [WARNING] Directory 'vendor-payment-app' not found. Make sure the folder exists.
)

echo.
echo Local servers are starting! Please check the new windows.
pause