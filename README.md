# TechVista Electronics - SAP S/4HANA with BTP Extensions

## Project Overview

This project demonstrates a complete SAP implementation combining traditional S/4HANA modules (FI, MM, SD) with modern SAP Business Technology Platform (BTP) extensions. It represents a realistic enterprise scenario for TechVista Electronics, a fictitious electronics manufacturing company.


## 📄 Document: TechVista_SAP_BTP_Project_Blueprint.docx

**Purpose:** Complete project blueprint covering all aspects of the SAP implementation.

### Contents:
1. **Executive Summary** - Project overview and objectives
2. **Company Profile** - TechVista Electronics business details
3. **SAP Organizational Structure** - Company code, plants, sales organizations
4. **FI Module** - Chart of accounts, GL accounts, tax configuration
5. **MM Module** - Procurement process, material types, vendor master
6. **SD Module** - Order-to-cash cycle, pricing, customer master
7. **BTP Extensions** - Detailed descriptions of all 5 BTP add-ons
8. **Integration Scenarios** - How FI-MM-SD modules integrate
9. **Configuration Steps** - Complete IMG roadmap
10. **BTP Setup** - Account setup and connectivity
11. **Testing Strategy** - Unit, integration, and UAT approaches
12. **Timeline** - Project phases and duration

### How to Use:
- Use as submission document for university project
- Reference for understanding SAP implementation approach
- Guide for configuration steps
- Blueprint for similar real-world projects

---

## 💻 Code Files Explained

### 1. MobileSalesApp.controller.js

**Technology:** SAP UI5 / SAP Build Apps
**Module:** Sales & Distribution (SD)

#### Purpose:
Mobile application for field sales representatives to:
- View customer information and credit status
- Browse product catalog with real-time pricing
- Create quotations and sales orders on-the-go
- Track customer visits via GPS

#### Key Features:
```javascript
_loadCustomers()       // Fetches customer master from S/4HANA SD
_loadProducts()        // Gets product catalog with pricing
_checkATP()            // Available-to-Promise check for inventory
_checkCreditLimit()    // Real-time credit verification
onCreateQuotation()    // Creates quotation in S/4HANA (VA21)
onCreateSalesOrder()   // Creates sales order in S/4HANA (VA01)
_captureLocation()     // GPS tracking for field visits
```

#### Integration Points:
- **S/4HANA SD:** Customer master, Material master, Sales orders, Quotations
- **S/4HANA FI:** Credit limit checks
- **SAP Analytics Cloud:** Sales performance tracking
- **SAP Mobile Services:** Offline capabilities

#### Usage:
```javascript
// Sample OData call to create sales order
oDataModel.create("/SalesOrderSet", {
  SalesDocType: "OR",
  SalesOrg: "SO01",
  SoldToParty: "CUST001",
  Items: [...]
});
```

---

### 2. VendorPortalService.cds

**Technology:** SAP Cloud Application Programming Model (CAP)
**Module:** Materials Management (MM) + Financial Accounting (FI)

#### Purpose:
Self-service portal for vendors to:
- View purchase orders issued to them
- Submit invoices electronically
- Track invoice verification status
- Monitor payment schedules

#### Key Services:
```javascript
entity PurchaseOrders    // Read-only PO access
entity Invoices          // Invoice submission and tracking
entity Payments          // Payment status monitoring

action submitInvoice()   // Submit invoice with PDF
function getPaymentStatus() // Get real-time payment info
```

#### Business Logic:
1. **Invoice Submission:**
   - Validates PO belongs to vendor
   - Stores invoice in BTP database
   - Uploads PDF to Document Management Service
   - Triggers workflow for verification
   - Sends email notification

2. **Payment Tracking:**
   - Queries S/4HANA FI module
   - Returns payment status, scheduled date, and reference number
   - Provides real-time updates

3. **Three-Way Match:**
   - Compares PO → GR → Invoice
   - Automated verification for matching documents
   - Manual review for discrepancies

#### Integration Points:
- **S/4HANA MM:** Purchase orders (ME21N), Goods receipts (MIGO), Invoice verification (MIRO)
- **S/4HANA FI:** Payment runs (F110), Vendor accounts (FK03)
- **Document Management Service:** PDF storage
- **Workflow Management:** Approval processes

---

### 3. PurchaseApprovalWorkflow.json

**Technology:** SAP Build Process Automation
**Module:** Materials Management (MM)

#### Purpose:
Intelligent workflow for purchase requisition approvals with:
- Value-based routing
- Multi-level approvals
- Automated escalation
- Email notifications

#### Approval Logic:

| PR Value | Approval Path | Timeline |
|----------|--------------|----------|
| < ₹50,000 | Auto-approve → Create PO | Immediate |
| ₹50K - ₹5L | Manager → Procurement Head | 48 hours each |
| > ₹5L | Manager → Procurement Head → CFO | 48-72 hours |

#### Workflow Steps:

1. **Start Event:** PR created in S/4HANA
2. **Fetch PR Details:** Read from S/4HANA via OData
3. **Business Rules:** Determine approval path based on value/category
4. **User Tasks:** Approval forms for each level
5. **Service Tasks:** Create PO in S/4HANA upon final approval
6. **Notifications:** Email at each stage
7. **Analytics:** Log workflow metrics to SAP Analytics Cloud

#### Key Features:
- **Escalation:** Auto-escalates after 48 hours
- **Forms:** Dynamic forms with PR details, items table, and comments
- **Decision Points:** Approve, Reject, or Send Back for Revision
- **Audit Trail:** Complete history of approval decisions

#### Usage:
```json
{
  "prNumber": "PR0001234",
  "totalValue": 250000,
  "department": "IT",
  "items": [...]
}
```

The workflow automatically routes to appropriate approvers based on business rules.

---

### 4. VendorPaymentStatusApp.cds

**Technology:** SAP Fiori Elements
**Module:** Financial Accounting (FI)

#### Purpose:
Self-service Fiori app for vendors to track payment status with:
- List report of all invoices
- Detailed object page for each payment
- Export to Excel
- Payment advice download

#### UI Patterns:
- **List Report:** All payments with filters
- **Object Page:** Detailed payment information
- **Header Facets:** KPIs (Amount, Status, Scheduled Date)
- **Sections:** Payment details, Invoice details, PO details, Bank details, Timeline

#### Annotations:
```javascript
SelectionFields: [InvoiceNumber, PurchaseOrderNumber, Status, InvoiceDate]
LineItem: [Invoice details with status criticality]
HeaderInfo: Payment number and PO reference
Facets: Multi-section object page layout
DataPoints: Status with color coding (Red/Yellow/Green)
```

#### Custom Functions:
```javascript
onRefreshPaymentStatus()     // Refresh from S/4HANA
onDownloadPaymentAdvice()    // Download PDF
onExportToExcel()            // Export using SheetJS
onShowOverdue()              // Filter overdue payments
```

#### Status Criticality:
- 🔴 **Red (1):** Overdue (scheduled date passed, not paid)
- 🟡 **Yellow (2):** Pending (scheduled, not yet paid)
- 🟢 **Green (3):** Paid (payment completed)

---

## 🔗 Integration Architecture

### S/4HANA ↔ BTP Communication

```
┌─────────────────┐        ┌──────────────────┐
│   S/4HANA       │◄──────►│  Cloud Connector │
│   On-Premise    │ Secure │  (on-premise)    │
└─────────────────┘ Tunnel └──────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────┐
│          SAP BTP Subaccount                │
│  ┌──────────────────────────────────────┐  │
│  │  Mobile Sales App (Build Apps)       │  │
│  ├──────────────────────────────────────┤  │
│  │  Vendor Portal (CAP Service)         │  │
│  ├──────────────────────────────────────┤  │
│  │  Workflow (Build Process Automation) │  │
│  ├──────────────────────────────────────┤  │
│  │  Fiori App (Payment Status)          │  │
│  ├──────────────────────────────────────┤  │
│  │  Analytics (SAP Analytics Cloud)     │  │
│  └──────────────────────────────────────┘  │
└────────────────────────────────────────────┘
```

### Data Flow Examples:

#### Sales Order Creation:
1. Sales rep creates order in mobile app
2. App calls S/4HANA OData service via Cloud Connector
3. S/4HANA creates sales order (VA01)
4. S/4HANA posts financial entry (FI integration)
5. S/4HANA updates inventory (MM integration)
6. Confirmation sent to mobile app
7. Analytics updated in SAP Analytics Cloud

#### Invoice Submission:
1. Vendor submits invoice in portal
2. CAP service validates and stores in HANA Cloud
3. PDF uploaded to Document Management Service
4. Workflow triggered in Build Process Automation
5. Approvers receive email notifications
6. Upon approval, invoice posted to S/4HANA (MIRO)
7. FI module updates vendor account

---

## 🚀 Deployment Instructions

### Prerequisites:
1. SAP S/4HANA system (on-premise or cloud)
2. SAP BTP account (trial or enterprise)
3. Cloud Foundry space
4. Cloud Connector installed

### Setup Steps:

#### 1. BTP Account Setup
```bash
# Login to BTP
cf login -a https://api.cf.in10.hana.ondemand.com

# Create space
cf create-space techvista-dev

# Target space
cf target -s techvista-dev
```

#### 2. Deploy CAP Service
```bash
# Navigate to vendor portal directory
cd vendor-portal

# Install dependencies
npm install

# Build
cds build

# Deploy to Cloud Foundry
cf push
```

#### 3. Configure Cloud Connector
```
1. Install Cloud Connector on-premise
2. Connect to BTP subaccount
3. Add S/4HANA system as backend
4. Expose required OData services:
   - /sap/opu/odata/sap/API_PURCHASEORDER_PROCESS_SRV
   - /sap/opu/odata/sap/API_SALES_ORDER_SRV
   - /sap/opu/odata/sap/API_SUPPLIERINVOICE_PROCESS_SRV
```

#### 4. Import Workflow
```
1. Open SAP Build Process Automation
2. Import PurchaseApprovalWorkflow.json
3. Configure approvers' email addresses
4. Deploy workflow
5. Test with sample PR
```

#### 5. Deploy Fiori App
```bash
# Build Fiori app
npm run build

# Deploy to BTP
cf push vendor-payment-app
```

---

## 📊 Testing Scenarios

### Scenario 1: Complete Sales Cycle (SD Module)
```
1. Create customer master (XD01)
2. Create material master (MM01)
3. Set pricing conditions (VK11)
4. Create sales order via mobile app
5. Verify ATP check
6. Create delivery (VL01N)
7. Post goods issue (VL02N)
8. Create billing document (VF01)
9. Verify FI posting in GL
10. Post customer payment (F-28)
```

### Scenario 2: Complete Procurement Cycle (MM Module)
```
1. Create vendor master (XK01)
2. Create material master (MM01)
3. Create purchase requisition (ME51N)
4. Workflow triggers approval
5. Create PO after approval (ME21N)
6. Post goods receipt (MIGO)
7. Vendor submits invoice via portal
8. Invoice verification (MIRO)
9. Payment run (F110)
10. Vendor checks payment status in portal
```

### Scenario 3: BTP Integration Testing
```
1. Mobile App: Create 5 sales orders
2. Vendor Portal: Submit 3 invoices
3. Workflow: Approve 2 PRs, reject 1
4. Analytics: View dashboard updates
5. Payment App: Download payment advice
```

---

## 🎓 University Project Submission Checklist

✅ **Documentation:**
- [ ] Main blueprint document (Word)
- [ ] This README file
- [ ] Code files with comments

✅ **Demonstration:**
- [ ] Screenshots of SAP configuration
- [ ] BTP account setup screenshots
- [ ] Workflow execution screenshots
- [ ] Mobile app screenshots
- [ ] Vendor portal screenshots

✅ **Presentation:**
- [ ] Architecture diagram
- [ ] Integration flow diagram
- [ ] Business process flows
- [ ] Demo video (optional)

---

## 💡 Key Concepts Demonstrated

### SAP S/4HANA:
- Enterprise structure configuration
- FI module (Chart of accounts, GL accounts, tax)
- MM module (Procurement, material master, vendor master)
- SD module (Sales orders, pricing, customer master)
- Integration between modules

### SAP BTP:
- Cloud application development (CAP)
- Mobile app development (Build Apps)
- Process automation (Build Process Automation)
- Analytics (SAP Analytics Cloud)
- Integration (Integration Suite)
- UI development (Fiori Elements)

### Best Practices:
- OData service consumption
- RESTful API design
- Authentication and authorization
- Error handling
- Workflow design
- User experience design

---

## 📚 Resources

### Official Documentation:
- SAP S/4HANA: https://help.sap.com/s4hana
- SAP BTP: https://help.sap.com/btp
- SAP CAP: https://cap.cloud.sap/
- SAP Fiori: https://experience.sap.com/fiori/

### Learning Resources:
- openSAP courses (free)
- SAP Learning Hub
- SAP Community
- SAP Blogs

---

## 👨‍💻 Author

**Rupesh Kumar**  
Student ID: 2305561  
Email: 2305561@kiit.ac.in  
Institution: KIIT University

---

## 📝 Notes for Professors

This project demonstrates:
1. **Theoretical Understanding:** Complete knowledge of SAP modules and integration
2. **Practical Implementation:** Working code for BTP extensions
3. **Modern Architecture:** Cloud-native approach with microservices
4. **Business Value:** Real-world scenarios with actual business processes
5. **Technical Depth:** Integration patterns, workflows, and UI development

The project goes beyond basic SAP configuration by incorporating modern cloud technologies, showcasing how traditional ERP systems can be extended with cloud services to create a complete digital enterprise solution.

---

## 🔮 Future Enhancements

Potential areas for expansion:
- Machine learning for demand forecasting
- IoT integration for inventory tracking
- Blockchain for supply chain transparency
- Advanced analytics with predictive models
- Multi-language support
- Additional modules (PP, QM, PM)

---


